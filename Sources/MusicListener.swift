import AppKit
import CoreAudio
import AudioToolbox

/// Notices when the Music app or Cider is playing, and listens to its sound (and only its sound) to find the beat.
/// Music announces each play, pause and new song to the whole Mac, which needs no permission.
/// Cider is asked once a second through its local API (see Cider.swift), which never leaves the Mac.
/// Hearing the sound needs macOS's "audio from other apps" permission, asked the first time a song plays.
/// Without it he still dances, just to a steady groove instead of the real beat.
@MainActor final class MusicListener {
    struct Song: Equatable { var name: String, artist: String, album = "", genre = "", length = 0.0 }
    /// Which app to listen to. Automatic follows whichever one is playing, and Music wins if both are.
    enum Source: String, CaseIterable { case auto, music, cider; var title: String { switch self { case .auto: "Automatic"; case .music: "Music"; case .cider: "Cider" } } }
    enum Player: Equatable { case music, cider; var title: String { self == .music ? "Music" : "Cider" } }
    enum Control { case playPause, next, previous, love, library }
    private(set) var playing = false, song: Song?
    /// Where the current song is coming from.
    private(set) var from: Player = .music
    var source = Source(rawValue: UserDefaults.standard.string(forKey: "musicSource") ?? "") ?? .auto { didSet { UserDefaults.standard.set(source.rawValue, forKey: "musicSource"); if source == .music, from == .cider { stopped(.cider) }; if source == .cider, from == .music { stopped(.music) } } }
    /// Whether Cider wants an app token (or a different one) before it'll talk.
    private(set) var ciderLocked = false, ciderSeen = false
    /// What Last.fm says about this song and about you, once it's answered. See LastFM.swift.
    private(set) var facts: LastFM.Song?, profile: LastFM.Profile?
    /// Goes up by one each time you pass a big round number of scrobbles, with the number.
    private(set) var milestone: (Int, Int) = (0, 0)
    /// A genre to go on: the app's own, else Last.fm's top tag.
    var genre: String { song.map { $0.genre.isEmpty ? facts?.tags.first ?? "" : $0.genre } ?? "" }
    let beats = BeatTracker()
    /// Seconds since the last song change or play.
    private(set) var since = 0.0
    /// How far into the song we are, as best we can tell: counted from when it started, paused when it's paused.
    /// Unknown (nil) for a song that was already playing when we first heard of it.
    private(set) var position: Double?
    /// The song before this one, and how long it played for. Goes up by one with every new song.
    private(set) var previous: (Song, Double)?, changes = 0
    /// Synced lyrics for this song, once they've arrived. Empty if there are none.
    private(set) var lyrics: [Lyrics.Line]?, instrumental = false
    /// Loudness, quick and slow, for noticing drops and quiet bits. Goes up by one with every drop.
    private(set) var quick = 0.0, slow = 0.0, long = 0.0, drops = 0, quietFor = 0.0
    private var lastDrop = -99.0
    var on = UserDefaults.standard.object(forKey: "danceToMusic") as? Bool ?? true { didSet { UserDefaults.standard.set(on, forKey: "danceToMusic"); refresh() } }
    /// Looks up words to sing along to.
    var sings = UserDefaults.standard.object(forKey: "singAlong") as? Bool ?? true { didSet { UserDefaults.standard.set(sings, forKey: "singAlong"); if sings { lookUp() } } }
    private let tap = AppTap(), live = !DesktopPet.trace // test runs never ask Cider or Last.fm anything
    private static let scripts = DispatchQueue(label: "glim.music.scripts")
    private(set) var fake: Double?
    private var fakeDrop = false, asked: Song?, askedFacts: Song?, polling = false, pollIn = 0.0, profileIn = 3.0, tapTried = -99.0

    init() {
        if DesktopPet.trace { // test runs never touch the real Music app, its sound, or the internet
            let env = ProcessInfo.processInfo.environment
            if let m = env["GLIM_MUSIC"] {
                let bits = m.split(separator: ","); fake = Double(bits[0]); fakeDrop = bits.contains("drop")
                let tag = (env["GLIM_SONG"] ?? "Test Song|Nobody|Test Album|Pop").split(separator: "|", omittingEmptySubsequences: false).map(String.init) + ["", "", "", ""]
                heard(["Player State": "Playing", "Name": tag[0], "Artist": tag[1], "Album": tag[2], "Genre": tag[3], "Total Time": 200_000])
                if env["GLIM_LYRICS"] != nil { lyrics = Lyrics.parse(Lyrics.sample) }
            }
            return
        }
        DistributedNotificationCenter.default().addObserver(forName: NSNotification.Name("com.apple.Music.playerInfo"), object: nil, queue: .main) { [weak self] n in
            let info = (n.userInfo ?? [:]).reduce(into: [String: Any]()) { if let k = $1.key as? String { $0[k] = $1.value } }
            MainActor.assumeIsolated { self?.fromMusic(info) }
        }
    }
    /// Music.app said something. In Automatic, pressing play in Music takes over from Cider.
    private func fromMusic(_ info: [String: Any]) {
        let now = info["Player State"] as? String == "Playing"
        switch source {
        case .cider: return
        case .auto where from == .cider && !now: return
        default: heard(info, from: .music)
        }
    }
    /// Cider answered. In Automatic, it only takes over when Music isn't playing.
    private func fromCider(_ r: Cider.Reply) {
        ciderLocked = r == .locked
        guard case .song(let got) = r else { if from == .cider { stopped(.cider) }; return }
        ciderSeen = true
        guard let got else { if from == .cider { stopped(.cider) }; return }
        if source == .auto, from == .music, playing || !got.playing { return }
        heard(got.asPlayerInfo, from: .cider)
    }
    private func stopped(_ p: Player) { if from == p, playing { playing = false; refresh() } }
    func heard(_ info: [String: Any], from p: Player = .music) {
        let now = info["Player State"] as? String == "Playing"
        let ms = (info["Total Time"] as? NSNumber)?.doubleValue ?? 0
        let s = (info["Name"] as? String).map { Song(name: $0, artist: info["Artist"] as? String ?? "", album: info["Album"] as? String ?? "", genre: info["Genre"] as? String ?? "", length: ms / 1000) }
        let player = p != from
        if player, tap.running { tap.stop() } // a different app's sound
        from = p
        var fresh = false
        if let s, s != song {
            if let old = song { previous = (old, position ?? since) }
            changes += 1; song = s; lyrics = nil; instrumental = false; facts = nil; fresh = true
            position = now ? 0 : nil // a new song announced as it starts
        }
        // Cider tells us exactly where it is every time. Music only sometimes.
        if let p = (info["Player Position"] as? NSNumber)?.doubleValue { position = p }
        if now, !playing || fresh && since > 0 { since = 0; beats.reset(); quick = 0; slow = 0; long = 0 }
        playing = now
        refresh(); lookUp()
    }
    private func refresh() {
        let want = on && playing && fake == nil
        if want, !tap.running, since - tapTried > 8 || tapTried > since {
            tapTried = since
            switch from {
            case .music: if let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Music").first { tap.start(AppTap.processes(pid: app.processIdentifier)) }
            case .cider: tap.start(AppTap.processes { Self.isCider(name: $0, bundle: $1) }) // Cider's sound comes from a helper process, so every one of its processes
            }
        }
        if !want, tap.running { tap.stop() }
    }
    /// Cider's bundle id isn't documented, so this goes by name: the app, and its helpers.
    nonisolated static func isCider(name: String, bundle: String) -> Bool {
        let n = name.lowercased(), b = bundle.lowercased()
        return n == "cider" || n.hasPrefix("cider ") || b.contains("cider")
    }
    var ciderOpen: Bool { NSWorkspace.shared.runningApplications.contains { Self.isCider(name: $0.localizedName ?? "", bundle: $0.bundleIdentifier ?? "") } }
    /// Asks Cider what's on, about once a second, while it's open and wanted.
    private func poll(_ dt: Double) {
        guard live, on, source != .music, !polling else { return }
        pollIn -= dt; guard pollIn <= 0 else { return }
        pollIn = from == .cider && playing ? 1 : 2.5 // each ask is two requests, so take it easy while Cider's paused or Music has the floor
        if source == .auto, !ciderOpen { if from == .cider { stopped(.cider) }; pollIn = 5; return }
        polling = true
        Task { [weak self] in let r = await Cider.nowPlaying(); guard let self else { return }; self.polling = false; self.fromCider(r) }
    }
    /// Play, pause, skip and love, in whichever app is playing. Music needs a one-time Automation permission for this.
    func control(_ c: Control) {
        let p = playing || source == .auto ? from : source == .cider ? .cider : .music
        if c == .love, facts != nil { facts!.loved = true }
        if p == .cider {
            let cmd: Cider.Command = switch c { case .playPause: .playpause; case .next: .next; case .previous: .previous; case .love: .love; case .library: .library }
            Task { [weak self] in if await Cider.send(cmd) { self?.pollIn = 0.2 } }
            return
        }
        let script = switch c {
        case .playPause: "tell application \"Music\" to playpause"
        case .next: "tell application \"Music\" to next track"
        case .previous: "tell application \"Music\" to previous track"
        case .love: "tell application \"Music\"\ntry\nset favorited of current track to true\non error\nset loved of current track to true\nend try\nend tell"
        case .library: "" // Cider only
        }
        guard !script.isEmpty else { return }
        Self.scripts.async { var e: NSDictionary?; NSAppleScript(source: script)?.executeAndReturnError(&e); if let e { NSLog("Glim: Music said no: \(e)") } }
    }
    private func lookUp() {
        guard sings, on, fake == nil, let s = song, s != asked else { return }
        asked = s
        Task { [weak self] in
            let found = await Lyrics.fetch(name: s.name, artist: s.artist, album: s.album, length: s.length)
            guard let self, self.song == s else { return }
            self.lyrics = found?.lines ?? []; self.instrumental = found?.instrumental ?? false
        }
    }
    /// Asks Last.fm about this song once it's been on a few seconds, so skipping through doesn't send a flurry.
    private func lookUpFacts() {
        guard live, lastfmOn, playing, since > 4, let s = song, s != askedFacts, !s.artist.isEmpty else { return }
        askedFacts = s
        Task { [weak self] in
            let f = await LastFM.song(name: s.name, artist: s.artist)
            guard let self, self.song == s else { return }
            self.facts = f
        }
    }
    /// Last.fm, on or off. On by default when there's a username to go on.
    var lastfmOn: Bool { get { UserDefaults.standard.object(forKey: "lastfmOn") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "lastfmOn"); if newValue { askedFacts = nil; profileIn = 0 } else { facts = nil; profile = nil } } }
    /// Your Last.fm numbers, refreshed every ten minutes or so. Notices round-number scrobble counts as they pass.
    private func lookUpProfile(_ dt: Double) {
        guard live, lastfmOn, !LastFM.username.isEmpty else { return }
        profileIn -= dt; guard profileIn <= 0 else { return }
        profileIn = 600
        Task { [weak self] in
            guard let p = await LastFM.profile(), let self else { return }
            let seen = UserDefaults.standard.integer(forKey: "lastfmSeen")
            if let m = LastFM.milestone(from: seen, to: p.scrobbles) { self.milestone = (self.milestone.0 + 1, m) }
            UserDefaults.standard.set(p.scrobbles, forKey: "lastfmSeen")
            self.profile = p
        }
    }
    /// Forget what Last.fm said, after the username changes.
    func lastfmChanged() { facts = nil; askedFacts = nil; profile = nil; profileIn = 0; UserDefaults.standard.removeObject(forKey: "lastfmSeen") }
    /// Call every frame: passes on whatever was heard since last time.
    func update(_ dt: Double) {
        since += dt
        poll(dt); lookUpProfile(dt)
        guard on, playing else { return }
        lookUpFacts()
        if position != nil { position! += dt }
        if let bpm = fake { // made-up music for test runs, in step with the clock
            let target = Int(since * BeatTracker.rate)
            while beats.frames < target { var (l, a) = BeatTracker.fakeSong(beats.frames, bpm: bpm); if fakeDrop, since < 14 { l *= 0.02; a *= 0.02 }; beats.feed(low: l, all: a) }
        } else { for (l, a) in tap.drain() { beats.feed(low: l, all: a) } }
        // A drop: loud again after a properly quiet stretch.
        let lv = beats.level
        quick += (lv - quick) * min(1, dt * 6)
        if since < 4 { slow = quick; long = max(long, quick) } else { slow += (quick - slow) * min(1, dt / 4); long += (quick - long) * min(1, dt / 12) }
        // Suddenly far louder than the last few seconds.
        if since > 4, quick > slow * 2.2, quick > 0.05, since - lastDrop > 25 { drops += 1; lastDrop = since }
        quietFor = since > 6 && quick < long * 0.45 ? quietFor + dt : 0
    }
    /// Whether he can hear the real beat, rather than guessing.
    var hearsBeat: Bool { (beats.bpm != nil && beats.confidence > 0.12 && beats.level > 0.01) }
}

/// A Core Audio tap on one app's sound, turned into ten-millisecond loudness readings.
/// The sound itself is never kept, recorded or sent anywhere: only how loud each slice was.
final class AppTap: @unchecked Sendable {
    private var tapID = AudioObjectID(kAudioObjectUnknown), deviceID = AudioObjectID(kAudioObjectUnknown), proc: AudioDeviceIOProcID?
    private let lock = NSLock(), queue = DispatchQueue(label: "glim.listen", qos: .userInitiated)
    private var readings: [(Double, Double)] = []
    // Kept by the audio thread only.
    private var low = 0.0, sumLow = 0.0, sumAll = 0.0, count = 0, hop = 441 * 2
    private(set) var running = false

    /// Core Audio's name for one app's process, if it has one yet.
    static func processes(pid: pid_t) -> [AudioObjectID] {
        var proc = AudioObjectID(kAudioObjectUnknown), p = pid, size = UInt32(MemoryLayout<AudioObjectID>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, UInt32(MemoryLayout<pid_t>.size), &p, &size, &proc) == noErr, proc != kAudioObjectUnknown else { return [] }
        return [proc]
    }
    /// Every process Core Audio knows about whose app name or bundle id passes the test. Helpers count as their app,
    /// because their bundle ids start with the app's. A process only shows up here once it has made some sound.
    static func processes(matching test: (String, String) -> Bool) -> [AudioObjectID] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyProcessObjectList, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain), size = UInt32(0)
        guard AudioObjectGetPropertyDataSize(system, &addr, 0, nil, &size) == noErr, size > 0 else { return [] }
        var list = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &addr, 0, nil, &size, &list) == noErr else { return [] }
        return list.filter { obj in
            var a = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyBundleID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            var id: Unmanaged<CFString>?, s = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
            let bundle = AudioObjectGetPropertyData(obj, &a, 0, nil, &s, &id) == noErr ? (id?.takeRetainedValue() as String?) ?? "" : ""
            var pid = pid_t(0); s = UInt32(MemoryLayout<pid_t>.size); a.mSelector = kAudioProcessPropertyPID
            let name = AudioObjectGetPropertyData(obj, &a, 0, nil, &s, &pid) == noErr ? NSRunningApplication(processIdentifier: pid)?.localizedName ?? "" : ""
            return test(name, bundle)
        }
    }
    func start(_ procs: [AudioObjectID]) {
        stop()
        guard !procs.isEmpty else { return }
        let desc = CATapDescription(stereoMixdownOfProcesses: procs)
        desc.uuid = UUID(); desc.isPrivate = true; desc.muteBehavior = .unmuted
        var tap = AudioObjectID(kAudioObjectUnknown), size = UInt32(0)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioTapPropertyFormat, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        guard AudioHardwareCreateProcessTap(desc, &tap) == noErr else { return }
        tapID = tap
        // How the tap's sound arrives.
        var fmt = AudioStreamBasicDescription(); size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        if AudioObjectGetPropertyData(tap, &addr, 0, nil, &size, &fmt) == noErr, fmt.mSampleRate > 0 { hop = max(1, Int(fmt.mSampleRate / 100) * Int(max(1, fmt.mChannelsPerFrame))) }
        // A private device made of the speakers plus the tap, which is how a tap gets heard.
        guard let out = Self.outputUID() else { stop(); return }
        let spec: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Glim listening", kAudioAggregateDeviceUIDKey: "local.glim.listen." + UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: out, kAudioAggregateDeviceIsPrivateKey: true, kAudioAggregateDeviceIsStackedKey: false,
            kAudioAggregateDeviceTapAutoStartKey: true, kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: out]],
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapDriftCompensationKey: true, kAudioSubTapUIDKey: desc.uuid.uuidString]],
        ]
        var dev = AudioObjectID(kAudioObjectUnknown)
        guard AudioHardwareCreateAggregateDevice(spec as CFDictionary, &dev) == noErr else { stop(); return }
        deviceID = dev
        var io: AudioDeviceIOProcID?
        let ok = AudioDeviceCreateIOProcIDWithBlock(&io, dev, queue) { [weak self] _, input, _, _, _ in self?.take(input) }
        guard ok == noErr, let io else { stop(); return }
        self.proc = io
        guard AudioDeviceStart(dev, io) == noErr else { stop(); return }
        running = true
    }
    func stop() {
        if deviceID != kAudioObjectUnknown { if let proc { AudioDeviceStop(deviceID, proc); AudioDeviceDestroyIOProcID(deviceID, proc) }; AudioHardwareDestroyAggregateDevice(deviceID) }
        if tapID != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(tapID) }
        deviceID = AudioObjectID(kAudioObjectUnknown); tapID = AudioObjectID(kAudioObjectUnknown); proc = nil; running = false
        lock.lock(); readings = []; lock.unlock()
    }
    /// Everything heard since the last call.
    func drain() -> [(Double, Double)] { lock.lock(); defer { lock.unlock() }; let r = readings; readings = []; return r }

    /// On the audio thread: squares and sums, nothing more.
    private func take(_ input: UnsafePointer<AudioBufferList>) {
        for b in UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input)) {
            guard let data = b.mData else { continue }
            let n = Int(b.mDataByteSize) / MemoryLayout<Float32>.size, s = data.assumingMemoryBound(to: Float32.self)
            for i in 0..<n {
                let v = Double(s[i]); low += (v - low) * 0.02 // about 150 Hz and below
                sumLow += low * low; sumAll += v * v; count += 1
                if count >= hop { let r = (sumLow / Double(count), sumAll / Double(count)); sumLow = 0; sumAll = 0; count = 0; lock.lock(); readings.append(r); if readings.count > 400 { readings.removeFirst(100) }; lock.unlock() }
            }
        }
    }
    private static func outputUID() -> String? {
        var dev = AudioObjectID(kAudioObjectUnknown), size = UInt32(MemoryLayout<AudioObjectID>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultSystemOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &dev) == noErr else { return nil }
        var uid: Unmanaged<CFString>?; size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size); addr.mSelector = kAudioDevicePropertyDeviceUID
        guard AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &uid) == noErr, let u = uid?.takeRetainedValue() else { return nil }
        return u as String
    }
}
