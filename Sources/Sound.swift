import AVFoundation
import AppKit
import CoreAudio
import CoreMediaIO

/// Every sound is synthesised at launch. No audio files. His voice is in Babble.swift.
@MainActor final class Sound {
    enum Cue: Hashable { case click, chirp, eat, coin, hurt, jump, wash, sleep, wake, evolve, gift, done, boing, tap, knock, tick, boom, thud, squelch, eek, crack, pop, cluck, funk, parp(Int), tone(Int), purr, mrrp, boop, nya, snore }
    static let shared = Sound()
    var enabled = true
    /// Not a peep while he naps through something full screen.
    var napping = false
    private var cache: [Cue: Data] = [:], sung: [String: Data] = [:], lastKey = ""
    private let speaker = Speaker()
    private(set) var lastAt = -99.0

    /// 0 to 1, from the Sounds menu. 0.7 is how loud Glim always was.
    static var level: Double { get { UserDefaults.standard.object(forKey: "soundLevel") as? Double ?? 0.7 } set { UserDefaults.standard.set(max(0, min(1, newValue)), forKey: "soundLevel") } }
    static var voiceOn: Bool { get { UserDefaults.standard.object(forKey: "soundVoice") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "soundVoice") } }
    static var volume: Float { Float(0.5 * level) }
    /// Nobody is listening while the screen is off, and nobody wants a mrrp in the middle of a call.
    var ready: Bool { enabled && !napping && Self.level > 0 && CGDisplayIsAsleep(CGMainDisplayID()) == 0 && Hush.shared.calm }

    func play(_ cue: Cue) {
        guard ready else { return }
        let now = ProcessInfo.processInfo.systemUptime, pitch = Int(Voice.shared.tone.pitch)
        if let bits = Self.voiced(cue, Double(pitch)) {
            let key = "\(cue)@\(pitch)"; if key == lastKey, now - lastAt < 0.3 { return } // the desk and the lantern both start the same purr
            let wav = sung[key] ?? Wav.pack(Babble.render(bits)); sung[key] = wav; lastKey = key; speaker.play(wav, volume: Self.volume)
        } else { let wav = cache[cue] ?? Wav.pack(render(notes(cue))); cache[cue] = wav; speaker.play(wav, volume: Self.volume) }
        lastAt = now
    }
    /// Sounds made with his own voice, so they're pitched to his size.
    static func voiced(_ c: Cue, _ p: Double) -> [Babble.Bit]? {
        switch c { case .purr: Babble.purr(1.1); case .mrrp: Babble.mrrp(p, up: true); case .boop: Babble.boop(p); case .nya: Babble.nya(p); case .snore: Babble.snore(p); case .eat: Babble.munch(p, 3); default: nil }
    }

    /// Two bars of bass, in semitones above a low A. 99 is a rest.
    private static let funk: [(Double, Double, Double, Int)] = {
        let steps: [Int] = [0, 99, 12, 0, 99, 3, 5, 7, 0, 99, 12, 10, 7, 5, 3, 99]
        return steps.map { n in let hz: Double = n == 99 ? 0 : 110 * pow(2, Double(n) / 12); return (hz, hz, 0.122, n == 99 ? 0 : 1) }
    }()

    /// from Hz, to Hz, seconds, 0 triangle / 1 soft square / 2 noise / 3 rude
    private func notes(_ c: Cue) -> [(Double, Double, Double, Int)] {
        switch c {
        case .click: [(880, 990, 0.035, 0)]
        case .chirp: [(760, 1180, 0.07, 0), (1180, 1560, 0.08, 0)]
        case .eat: [(300, 180, 0.07, 2), (0, 0, 0.08, 0), (340, 200, 0.07, 2), (0, 0, 0.08, 0), (320, 170, 0.08, 2), (660, 990, 0.1, 0)]
        case .coin: [(988, 988, 0.05, 1), (1319, 1319, 0.13, 1)]
        case .hurt: [(330, 130, 0.22, 1)]
        case .jump: [(320, 760, 0.11, 1)]
        case .wash: [(900, 1500, 0.07, 0), (700, 1300, 0.07, 0), (1000, 1700, 0.07, 0), (800, 1500, 0.09, 0)]
        case .sleep: [(660, 640, 0.18, 0), (523, 510, 0.18, 0), (392, 380, 0.3, 0)]
        case .wake: [(392, 400, 0.1, 0), (523, 530, 0.1, 0), (784, 800, 0.18, 0)]
        case .evolve: [(392, 392, 0.12, 1), (494, 494, 0.12, 1), (587, 587, 0.12, 1), (740, 740, 0.12, 1), (784, 784, 0.12, 1), (988, 988, 0.12, 1), (1175, 1190, 0.45, 0)]
        case .gift: [(659, 659, 0.08, 1), (831, 831, 0.08, 1), (988, 988, 0.08, 1), (1319, 1319, 0.22, 0)]
        case .done: [(587, 587, 0.16, 0), (740, 740, 0.16, 0), (880, 880, 0.16, 0), (1175, 1175, 0.4, 0)]
        case .tap: [(210, 150, 0.05, 0)]
        case .knock: [(240, 170, 0.06, 0), (0, 0, 0.09, 0), (240, 170, 0.06, 0), (0, 0, 0.09, 0), (290, 200, 0.07, 0)]
        case .tick: [(1500, 1400, 0.025, 1)]
        case .boom: [(900, 220, 0.09, 2), (240, 34, 0.95, 2)]
        case .thud: [(130, 40, 0.16, 2), (70, 45, 0.12, 0)]
        case .squelch: [(160, 420, 0.07, 3), (300, 120, 0.1, 2)]
        case .eek: [(900, 1900, 0.16, 0), (1900, 1500, 0.12, 0)]
        case .crack: [(1400, 500, 0.03, 2), (0, 0, 0.02, 0), (900, 300, 0.05, 2)]
        case .pop: [(420, 1250, 0.045, 0)]
        case .cluck: [(620, 880, 0.05, 1), (0, 0, 0.03, 0), (620, 880, 0.05, 1), (0, 0, 0.03, 0), (760, 1250, 0.08, 1), (1250, 520, 0.12, 1)]
        case .funk: Self.funk
        case .purr, .mrrp, .boop, .nya, .snore: []
        case .parp(let i): [[(118, 82, 0.3, 3)], [(150, 105, 0.12, 3), (95, 140, 0.16, 3)], [(88, 72, 0.34, 3)], [(170, 120, 0.09, 3), (130, 92, 0.2, 3)], [(140, 60, 0.75, 3)]][i % 5]
        case .boing: [(260, 520, 0.08, 0), (520, 300, 0.1, 0)]
        case .tone(let i): [([392.0, 494, 587, 784][i % 4], [392.0, 494, 587, 784][i % 4], 0.28, 0)]
        }
    }

    private func render(_ ns: [(Double, Double, Double, Int)]) -> [Float] {
        let total = ns.reduce(0) { $0 + $1.2 } + 0.02, n = Int(total * 44100)
        var out = [Float](repeating: 0, count: n)
        var i = 0, phase = 0.0
        for (from, to, len, wave) in ns {
            let m = Int(len * 44100)
            for k in 0..<m where i < n {
                let q = Double(k) / Double(m); phase += (from + (to - from) * q) / 44100
                let f = phase - floor(phase), tri = 4 * abs(f - 0.5) - 1
                let v = wave == 0 ? tri : wave == 1 ? (f < 0.5 ? 0.45 : -0.45) : wave == 3 ? (f < 0.3 ? 0.75 : -0.35) * (0.55 + 0.45 * sin(Double(k) / 44100 * 2 * .pi * 27)) : Double.random(in: -0.6...0.6) * (f < 0.5 ? 1 : 0.3)
                out[i] = from == 0 ? 0 : Float(v * min(1, Double(k) / 120) * pow(1 - q, 0.8)); i += 1
            }
        }
        return out
    }
}

/// Test runs never make a sound, whatever the save or the switches say. Every speaker checks this last of all.
enum Mute { nonisolated(unsafe) static var on = ["GLIM_TRACE", "GLIM_MUTE"].contains { ProcessInfo.processInfo.environment[$0] != nil } || CommandLine.arguments.dropFirst().contains { ["--shots", "--desk", "--chat", "--icon"].contains($0) } }

/// Plays short sounds away from the main thread.
/// AVAudioPlayer reports failure when the Mac's audio is off. AVAudioPlayerNode throws
/// an exception instead, which once killed the frame timer while the Mac was asleep.
final class Speaker: @unchecked Sendable {
    private let queue = DispatchQueue(label: "glim.speaker", qos: .userInteractive)
    private var live: [AVAudioPlayer] = []
    private let room: Int
    init(room: Int = 5) { self.room = room }

    func play(_ wav: Data, volume: Float, after: Double = 0) {
        guard !Mute.on else { return }
        queue.asyncAfter(deadline: .now() + after) { [self] in
            live.removeAll { !$0.isPlaying }
            if live.count >= room { live.removeFirst().stop() }
            guard let p = try? AVAudioPlayer(data: wav) else { return }
            p.volume = volume
            if p.play() { live.append(p) }
        }
    }
}

enum Wav {
    /// 16-bit mono at 44.1 kHz.
    static func pack(_ samples: [Float]) -> Data {
        var d = Data(capacity: 44 + samples.count * 2)
        func put<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        let bytes = UInt32(samples.count * 2)
        d.append(contentsOf: "RIFF".utf8); put(36 + bytes); d.append(contentsOf: "WAVEfmt ".utf8)
        put(UInt32(16)); put(UInt16(1)); put(UInt16(1)); put(UInt32(44100)); put(UInt32(88200)); put(UInt16(2)); put(UInt16(16))
        d.append(contentsOf: "data".utf8); put(bytes)
        let pcm = samples.map { Int16(max(-1, min(1, $0)) * 32767).littleEndian }
        pcm.withUnsafeBytes { d.append(contentsOf: $0) }
        return d
    }
}

/// Glim's mouth. One line at a time: a new line cuts off the last, and he waits a beat after a sound effect so they don't
/// talk over each other. Every bubble he says is spoken, in a voice that suits his size and mood.
@MainActor final class Voice {
    static let shared = Voice()
    private(set) var tone = Babble.Tone()
    private let mouth = Speaker(room: 1)
    private var cache: [String: Data] = [:]

    func say(_ text: String, _ s: Save) {
        tone = .of(s.form, s.heart.feeling, sleepy: s.asleep)
        let snd = Sound.shared; guard Sound.voiceOn, !text.hasPrefix("\u{266A}"), snd.ready else { return } // he doesn't babble over your music when he sings along
        let key = "\(tone.pitch)|\(tone.pace)|\(tone.wob)|\(text)", wav = cache[key] ?? Wav.pack(Babble.render(Babble.plan(text, tone)))
        if cache.count > 80 { cache.removeAll() }; cache[key] = wav
        guard wav.count > 44 + 4410 else { return } // nothing to say out loud, like *stares*
        mouth.play(wav, volume: Sound.volume * 0.85, after: max(0, snd.lastAt + 0.15 - ProcessInfo.processInfo.systemUptime))
    }
}

/// Keeps Glim quiet while you're on a call or in a meeting (another app is using the microphone or a camera) and, where
/// macOS lets him see it, while you've turned on a Focus. He only asks whether they're in use. Nothing is heard, seen or kept.
@MainActor final class Hush {
    static let shared = Hush()
    static var on: Bool { get { UserDefaults.standard.object(forKey: "soundHush") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "soundHush") } }
    private var lookedAt = -99.0
    private(set) var why: String?

    /// True when it's fine to make noise. Looks again at most every few seconds.
    var calm: Bool {
        guard Self.on else { return true }
        let now = ProcessInfo.processInfo.systemUptime
        if now - lookedAt > 4 { lookedAt = now; why = Self.micBusy() ? "you're using the microphone" : Self.cameraBusy() ? "your camera is on" : Self.focused() ? "a Focus is on" : nil }
        return why == nil
    }
    func forget() { lookedAt = -99; why = nil }

    private static func number(_ obj: AudioObjectID, _ sel: AudioObjectPropertySelector) -> Int32? {
        var a = AudioObjectPropertyAddress(mSelector: sel, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain), v = Int32(0), size = UInt32(MemoryLayout<Int32>.size)
        return AudioObjectGetPropertyData(obj, &a, 0, nil, &size, &v) == noErr ? v : nil
    }
    private static func bundle(_ obj: AudioObjectID) -> String {
        var a = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyBundleID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var id: Unmanaged<CFString>?, size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        return AudioObjectGetPropertyData(obj, &a, 0, nil, &size, &id) == noErr ? (id?.takeRetainedValue() as String?) ?? "" : ""
    }
    /// Another app recording from any microphone. Siri's listener and Glim's own beat-tap don't count.
    static func micBusy() -> Bool {
        let system = AudioObjectID(kAudioObjectSystemObject), me = getpid()
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyProcessObjectList, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain), size = UInt32(0)
        guard AudioObjectGetPropertyDataSize(system, &addr, 0, nil, &size) == noErr, size > 0 else { return false }
        var list = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &addr, 0, nil, &size, &list) == noErr else { return false }
        return list.contains { obj in
            guard number(obj, kAudioProcessPropertyIsRunningInput) == 1, number(obj, kAudioProcessPropertyPID) != me else { return false }
            let b = bundle(obj).lowercased(); return !["corespeech", "siri", "assistant", "voicecontrol"].contains { b.contains($0) }
        }
    }
    /// Any camera that some app has switched on.
    static func cameraBusy() -> Bool {
        let system = CMIOObjectID(kCMIOObjectSystemObject), glob = CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal), main = CMIOObjectPropertyElement(0)
        var addr = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices), mScope: glob, mElement: main), size = UInt32(0), used = UInt32(0)
        guard CMIOObjectGetPropertyDataSize(system, &addr, 0, nil, &size) == noErr, size > 0 else { return false }
        var list = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        guard CMIOObjectGetPropertyData(system, &addr, 0, nil, size, &used, &list) == noErr else { return false }
        return list.contains { dev in
            var a = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere), mScope: glob, mElement: main), on = UInt32(0), got = UInt32(0)
            return CMIOObjectGetPropertyData(dev, &a, 0, nil, UInt32(MemoryLayout<UInt32>.size), &got, &on) == noErr && on != 0
        }
    }
    /// macOS writes down a Focus you turn on yourself here. Some Macs don't let other apps read it; then Glim just can't tell.
    /// (A Focus that comes on by schedule isn't written here, so it isn't seen.)
    static func focused() -> Bool {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/DoNotDisturb/DB/Assertions.json")
        guard let d = try? Data(contentsOf: url), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let data = j["data"] as? [[String: Any]] else { return false }
        return data.contains { !(($0["storeAssertionRecords"] as? [Any]) ?? []).isEmpty }
    }
}

/// The Sounds submenu: on or off, how loud, his voice, and keeping quiet on calls.
@MainActor final class SoundMenu: NSObject {
    private static let shared = SoundMenu()
    static let levels: [(String, Double)] = [("Whisper", 0.2), ("Soft", 0.45), ("Normal", 0.7), ("Loud", 1)]
    private var store: PetStore?, say: (String) -> Void = { _ in }

    static func item(_ store: PetStore, say: @escaping (String) -> Void) -> NSMenuItem {
        shared.store = store; shared.say = say
        let top = NSMenuItem(title: "Sounds", action: nil, keyEquivalent: ""), m = NSMenu()
        func add(_ t: String, _ a: Selector?, tag: Int = 0, on: Bool = false) { let i = NSMenuItem(title: t, action: a, keyEquivalent: ""); i.target = a == nil ? nil : shared; i.tag = tag; i.state = on ? .on : .off; m.addItem(i) }
        if store.s.sound, !Hush.shared.calm, let why = Hush.shared.why { add("Shh, \(why)", nil); m.addItem(.separator()) }
        add("Sounds On", #selector(toggle), on: store.s.sound)
        add("\(store.s.name)'s Voice", #selector(voice), on: Sound.voiceOn)
        add("Quiet During Calls and Focus", #selector(hush), on: Hush.on)
        m.addItem(.separator())
        for (n, l) in levels.enumerated() { add(l.0, #selector(level(_:)), tag: n, on: abs(Sound.level - l.1) < 0.05) }
        m.addItem(.separator()); add("Say Hi", #selector(hi))
        top.submenu = m; return top
    }
    @objc private func toggle() { guard let s = store else { return }; s.s.sound.toggle(); Sound.shared.enabled = s.s.sound }
    @objc private func voice() { Sound.voiceOn.toggle(); if Sound.voiceOn { say("I can talk again!") } }
    @objc private func hush() { Hush.on.toggle(); Hush.shared.forget() }
    @objc private func level(_ i: NSMenuItem) { Sound.level = Self.levels[i.tag].1; Sound.shared.play(.mrrp) }
    @objc private func hi() { say(["mrrp.", "Hi hi hi!", "Volume check: perfect.", "Can you hear me?", "*purrs*", "Hehe. That's my voice!", "Hello! It's me. Glim."].randomElement()!) }
}
