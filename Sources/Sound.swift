import AVFoundation

/// Every sound is synthesised at launch. No audio files.
@MainActor final class Sound {
    enum Cue: Hashable { case click, chirp, eat, coin, hurt, jump, wash, sleep, wake, evolve, gift, done, boing, tap, knock, tick, boom, thud, squelch, eek, crack, pop, cluck, funk, parp(Int), tone(Int) }
    static let shared = Sound()
    var enabled = true
    private var cache: [Cue: Data] = [:]
    private let speaker = Speaker()

    func play(_ cue: Cue) {
        // Nobody is listening while the screen is off.
        guard enabled, CGDisplayIsAsleep(CGMainDisplayID()) == 0 else { return }
        let wav = cache[cue] ?? Wav.pack(render(notes(cue))); cache[cue] = wav
        speaker.play(wav, volume: 0.35)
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

/// Plays short sounds away from the main thread.
/// AVAudioPlayer reports failure when the Mac's audio is off. AVAudioPlayerNode throws
/// an exception instead, which once killed the frame timer while the Mac was asleep.
final class Speaker: @unchecked Sendable {
    private let queue = DispatchQueue(label: "glim.speaker", qos: .userInteractive)
    private var live: [AVAudioPlayer] = []

    func play(_ wav: Data, volume: Float) {
        queue.async { [self] in
            live.removeAll { !$0.isPlaying }
            if live.count >= 5 { live.removeFirst().stop() }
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
