import AVFoundation

/// Five original loops, composed and synthesised on the spot from a fixed seed.
enum Reel: String, CaseIterable, Identifiable {
    case waltz, rain, hearth, drift, parade
    var id: String { rawValue }
    var title: String { switch self { case .waltz: "Lantern Waltz"; case .rain: "Rain on Tin"; case .hearth: "Hearth Hum"; case .drift: "Moon Drift"; case .parade: "Snail Parade" } }
    var blurb: String { switch self { case .waltz: "Slow, round and sleepy"; case .rain: "Steady rain, a few notes"; case .hearth: "Crackling and low humming"; case .drift: "Long notes from far away"; case .parade: "Very small, very proud" } }
}

@MainActor final class MusicBox: ObservableObject {
    static let shared = MusicBox()
    @Published private(set) var playing: Reel?
    @Published var volume = 2 { didSet { player?.volume = loudness } }
    private var player: AVAudioPlayer?
    private var loudness: Float { [0.18, 0.4, 0.8][volume - 1] }

    func toggle(_ r: Reel) { playing == r ? stop() : play(r) }
    func stop() { playing = nil; player?.stop(); player = nil }
    private func play(_ r: Reel) {
        player?.stop(); player = nil; playing = r
        Task {
            let wav = await Task.detached(priority: .userInitiated) { Wav.pack(Composer.render(r)) }.value
            guard playing == r, player == nil, !Mute.on else { return }
            guard let p = try? AVAudioPlayer(data: wav) else { playing = nil; return }
            p.numberOfLoops = -1; p.volume = loudness
            if p.play() { player = p } else { playing = nil }
        }
    }
}

enum Composer {
    static func render(_ r: Reel) -> [Float] {
        var seed = UInt64(Reel.allCases.firstIndex(of: r)! + 11) &* 0x9E37_79B9_7F4A_7C15
        func rnd() -> Double { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return Double(seed % 100_000) / 100_000 }
        // step seconds, steps per bar, scale, root, chance of a note, ring time, bass roots by bar
        let (step, bar, scale, root, chance, ring, roots): (Double, Int, [Int], Double, Double, Double, [Int]) = switch r {
        case .waltz: (0.34, 6, [0, 2, 4, 7, 9], 523.25, 0.62, 1.5, [0, -3, 5, 7, 0, -3, 5, -5])
        case .rain: (0.5, 8, [0, 3, 5, 7, 10], 440, 0.24, 2.6, [0, 0, -4, 3])
        case .hearth: (0.6, 8, [0, 2, 3, 7, 9], 293.66, 0.2, 2.4, [0, -5, -2, 0])
        case .drift: (0.9, 8, [0, 2, 4, 6, 9], 392, 0.34, 4.5, [0, 2, -3, 0])
        case .parade: (0.19, 8, [0, 2, 4, 5, 7, 9], 587.33, 0.7, 0.4, [0, 5, 7, 0, -3, 5, 7, 0, 0, 5, 7, 4])
        }
        let sr = 44100.0, n = Int(Double(roots.count * bar) * step * sr)
        var out = [Float](repeating: 0, count: n)
        func note(_ at: Double, _ hz: Double, _ len: Double, _ amp: Double, soft: Bool = false) {
            let start = Int(at * sr), m = Int(len * 2 * sr)
            for k in 0..<m {
                let t = Double(k) / sr, env = min(1, t / (soft ? 0.25 : 0.004)) * exp(-t / len * 2.6), w = 2 * .pi * hz * t
                let v = soft ? sin(w) + 0.3 * sin(w * 2.002) : sin(w) + 0.35 * sin(w * 3.01) * exp(-t * 9) + 0.12 * sin(w * 5.4) * exp(-t * 22)
                out[(start + k) % n] += Float(v * env * amp) // tails wrap round, so the loop has no seam
            }
        }
        var deg = 2
        for (b, base) in roots.enumerated() {
            let at = Double(b * bar) * step
            if r == .waltz || r == .parade {
                note(at, root / 4 * pow(2, Double(base) / 12), 0.9, 0.2)
                for k in stride(from: 2, to: bar, by: 2) { for i in [4, 7] { note(at + Double(k) * step, root / 2 * pow(2, Double(base + i) / 12), 0.4, 0.06) } }
            } else { note(at, root / 4 * pow(2, Double(base) / 12), Double(bar) * step * 0.7, r == .hearth ? 0.2 : 0.13, soft: true); note(at, root / 2 * pow(2, Double(base + 7) / 12), Double(bar) * step * 0.6, 0.06, soft: true) }
            for k in 0..<bar where rnd() < (k == 0 ? min(1, chance + 0.3) : chance) {
                deg = max(-2, min(scale.count + 3, deg + Int(rnd() * 5) - 2))
                let oct = Int(floor(Double(deg) / Double(scale.count))), s = scale[deg - oct * scale.count]
                note(at + Double(k) * step, root * pow(2, Double(s + oct * 12) / 12), ring, 0.15, soft: r == .drift)
            }
        }
        if r == .rain {
            var low = 0.0, lower = 0.0
            for i in 0..<n { let x = rnd() * 2 - 1; low += (x - low) * 0.22; lower += (low - lower) * 0.02; out[i] += Float((low - lower) * 0.1) }
            for _ in 0..<(n / 5200) { let at = Int(rnd() * Double(n)), hz = 900 + rnd() * 1900, a = 0.02 + rnd() * 0.05; for k in 0..<1300 { let t = Double(k) / sr; out[(at + k) % n] += Float(sin(2 * .pi * hz * t) * exp(-t * 190) * a) } }
        }
        if r == .hearth {
            var low = 0.0; for i in 0..<n { low += ((rnd() * 2 - 1) - low) * 0.03; out[i] += Float(low * 0.22) }
            for _ in 0..<(n / 9000) { let at = Int(rnd() * Double(n)), a = 0.05 + rnd() * 0.2; for k in 0..<420 { out[(at + k) % n] += Float((rnd() * 2 - 1) * exp(-Double(k) / 70) * a) } }
        }
        let peak = out.map(abs).max() ?? 1; return peak > 0 ? out.map { $0 / peak * 0.7 } : out
    }
}
