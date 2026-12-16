import AppKit
import CoreAudio
import AudioToolbox

/// Notices when the Music app is playing, and listens to its sound (and only its sound) to find the beat.
/// Music announces each play, pause and new song to the whole Mac, which needs no permission.
/// Hearing the sound needs macOS's "audio from other apps" permission, asked the first time a song plays.
/// Without it he still dances, just to a steady groove instead of the real beat.
@MainActor final class MusicListener {
    struct Song: Equatable { var name: String, artist: String, album = "", genre = "", length = 0.0 }
    private(set) var playing = false, song: Song?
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
    private let tap = AppTap()
    private(set) var fake: Double?
    private var fakeDrop = false, asked: Song?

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
            MainActor.assumeIsolated { self?.heard(info) }
        }
    }
    func heard(_ info: [String: Any]) {
        let now = info["Player State"] as? String == "Playing"
        let ms = (info["Total Time"] as? NSNumber)?.doubleValue ?? 0
        let s = (info["Name"] as? String).map { Song(name: $0, artist: info["Artist"] as? String ?? "", album: info["Album"] as? String ?? "", genre: info["Genre"] as? String ?? "", length: ms / 1000) }
        if let s, s != song {
            if let old = song { previous = (old, position ?? since) }
            changes += 1; song = s; lyrics = nil; instrumental = false
            position = now ? 0 : nil // a new song announced as it starts
        }
        if let p = (info["Player Position"] as? NSNumber)?.doubleValue { position = p }
        if now, !playing || since > 0 && changes > 0 && position == 0 { since = 0; beats.reset(); quick = 0; slow = 0; long = 0 }
        playing = now
        refresh(); lookUp()
    }
    private func refresh() {
        let want = on && playing && fake == nil
        if want, !tap.running, let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Music").first { tap.start(pid: app.processIdentifier) }
        if !want, tap.running { tap.stop() }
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
    /// Call every frame: passes on whatever was heard since last time.
    func update(_ dt: Double) {
        since += dt
        guard on, playing else { return }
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

    func start(pid: pid_t) {
        stop()
        var proc = AudioObjectID(kAudioObjectUnknown), p = pid, size = UInt32(MemoryLayout<AudioObjectID>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, UInt32(MemoryLayout<pid_t>.size), &p, &size, &proc) == noErr, proc != kAudioObjectUnknown else { return }
        let desc = CATapDescription(stereoMixdownOfProcesses: [proc])
        desc.uuid = UUID(); desc.isPrivate = true; desc.muteBehavior = .unmuted
        var tap = AudioObjectID(kAudioObjectUnknown)
        guard AudioHardwareCreateProcessTap(desc, &tap) == noErr else { return }
        tapID = tap
        // How the tap's sound arrives.
        var fmt = AudioStreamBasicDescription(); size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size)
        addr.mSelector = kAudioTapPropertyFormat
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
