import Foundation

/// Finds the beat in a stream of loudness readings, one every hundredth of a second.
/// It doesn't know where the sound comes from, so it can be tried out on made-up music.
final class BeatTracker {
    static let rate = 100.0
    /// How strongly the sound got louder at each reading, for the last eight seconds.
    private var onset: [Double] = []
    private var lastLow = 0.0, lastAll = 0.0, sinceSolve = 0
    /// Readings so far, ever.
    private(set) var frames = 0
    /// Beats a minute, once there's enough to go on.
    private(set) var bpm: Double?
    /// 0 to 1: how sure it is. Under about 0.15 the music has no clear beat.
    private(set) var confidence = 0.0
    /// How loud it is, roughly 0 to 1.
    private(set) var level = 0.0
    private var period = 0.0, anchor = 0.0, anchored = false

    /// One reading: the average power of the bass, and of everything.
    func feed(low: Double, all: Double) {
        frames += 1
        let l = log10(low + 1e-7), a = log10(all + 1e-7)
        onset.append(max(0, l - lastLow) + 0.5 * max(0, a - lastAll)); lastLow = l; lastAll = a
        if onset.count > 800 { onset.removeFirst(onset.count - 800) }
        level = level * 0.97 + min(1, sqrt(all) * 4) * 0.03
        sinceSolve += 1
        if sinceSolve >= 25, onset.count >= 300 { sinceSolve = 0; solve() }
    }
    /// Forgets the old song.
    func reset() { onset = []; bpm = nil; confidence = 0; period = 0; sinceSolve = 0; anchored = false }

    /// Where we are between beats, 0 on the beat, counting `ahead` readings into the future.
    func phase(ahead: Double = 0) -> Double? {
        guard period > 0 else { return nil }
        let q = (Double(frames) + ahead - anchor) / period
        return q - q.rounded(.down)
    }
    /// How many beats since the anchor: goes up by one on every beat.
    func count(ahead: Double = 0) -> Int { period > 0 ? Int(((Double(frames) + ahead - anchor) / period).rounded(.down)) : 0 }

    private func solve() {
        let n = onset.count, mean = onset.reduce(0, +) / Double(n), o = onset.map { $0 - mean }
        func ac(_ lag: Int) -> Double { guard lag < n else { return 0 }; var s = 0.0; for i in lag..<n { s += o[i] * o[i - lag] }; return s / Double(n - lag) }
        let zero = ac(0); guard zero > 1e-9 else { confidence = 0; return }
        // Every tempo from 200 down to 67 a minute, leaning towards the usual ones, and helped by its own double.
        var best = 0, bestScore = -Double.infinity, raw = [Int: Double]()
        for lag in 30...90 { raw[lag] = ac(lag) }
        for lag in 30...90 {
            let tempo = 60 * Self.rate / Double(lag), lean = exp(-0.5 * pow(log2(tempo / 118) / 0.7, 2))
            let score = (raw[lag]! + 0.5 * (lag * 2 <= 180 ? ac(lag * 2) : 0)) * (0.55 + 0.45 * lean)
            if score > bestScore { bestScore = score; best = lag }
        }
        // A finer period from the curve either side.
        var p = Double(best)
        if let a = raw[best - 1], let b = raw[best], let c = raw[best + 1] { let d = a - 2 * b + c; if d < 0 { p += max(-0.5, min(0.5, 0.5 * (a - c) / d)) } }
        let sure = max(0, min(1, raw[best]! / zero))
        if period > 0, abs(p - period) / period < 0.05 { period = period * 0.7 + p * 0.3 } else if sure > confidence * 0.8 || sure > 0.2 { period = p }
        confidence = confidence * 0.5 + sure * 0.5
        bpm = 60 * Self.rate / period
        // Line a comb of beats up with the onsets to find where the beats fall.
        func score(_ off: Double) -> Double {
            var s = 0.0, k = 0.0
            while true { let i = Double(n - 1) - off - k * period; guard i >= 1 else { break }; let j = Int(i.rounded()); s += onset[j] + 0.5 * (onset[j - 1] + (j + 1 < n ? onset[j + 1] : 0)); k += 1 }
            return s
        }
        var bestOff = 0.0, bestSum = -1.0
        for off in 0..<Int(period.rounded(.up)) { let s = score(Double(off)); if s > bestSum { bestSum = s; bestOff = Double(off) } }
        // Stick with the beat it already had, unless the new one is clearly better. Otherwise a song with
        // a kick on every half beat has it flipping between the beat and the off-beat.
        if anchored {
            var old = (Double(frames - 1) - anchor).truncatingRemainder(dividingBy: period); if old < 0 { old += period }
            let drift = abs(old - bestOff), gap = min(drift, period - drift)
            if gap > 0.2 * period, score(old.rounded()) >= bestSum * 0.8 { bestOff = old.rounded() }
        }
        anchor = Double(frames - 1) - bestOff; anchored = true
    }

    /// Made-up music for tests: a kick drum every beat, a hi-hat in between, and some hiss.
    /// Returns (bass power, total power) for reading number `i`.
    static func fakeSong(_ i: Int, bpm: Double, start: Double = 0) -> (Double, Double) {
        let t = Double(i) / rate - start, beat = 60 / bpm, q = t.truncatingRemainder(dividingBy: beat), half = (t + beat / 2).truncatingRemainder(dividingBy: beat)
        let kick = t >= 0 ? exp(-q * 22) : 0, hat = t >= 0 ? exp(-half * 60) * 0.15 : 0, hiss = Double.random(in: 0.002...0.006)
        return (kick * 0.5 + hiss * 0.3, kick * 0.6 + hat + hiss)
    }
}
