import Foundation

/// Glim's voice. Every line he says comes out as little made-up mews, worked out from the words themselves: the same line
/// always sounds the same, "?" goes up, "!" gets excited, "..." trails off, SHOUTING is louder, and a :3 ends in a happy "mew~".
/// Words like mrrp, nya, boop, hehe and zzz, and actions like *purrs* or *sniff sniff*, come out as the real thing.
/// His size and mood change the voice: a spark squeaks, a gloam is low and soft, grumpy is gruff, bouncy is quick.
/// Synthesised, no recordings. Foundation only, so the rule checks can run it.
enum Babble {
    /// vowel: 0 a, 1 e, 2 i, 3 o, 4 u (each has its own colour).
    enum Kind: Equatable { case vowel(Int), click, breath, purr, growl, trill, rest }
    struct Bit: Equatable { var from, to, len: Double; var kind: Kind; var loud = 1.0, wob = 0.0 }
    static func v(_ a: Double, _ b: Double, _ len: Double, _ x: Int, _ loud: Double = 0.9, wob: Double = 0) -> Bit { Bit(from: a, to: b, len: len, kind: .vowel(x), loud: loud, wob: wob) }
    static func k(_ kind: Kind, _ len: Double, _ loud: Double = 0.6, at hz: Double = 0) -> Bit { Bit(from: hz, to: hz, len: len, kind: kind, loud: loud) }
    static let cap = 2.6

    /// How he sounds right now.
    struct Tone: Equatable {
        var pitch = 760.0, pace = 1.0, wob = 0.0, egg = false
        static func of(_ f: Form, _ feel: Feeling, sleepy: Bool = false) -> Tone {
            let base: Double = switch f { case .egg: 520; case .spark: 920; case .wick: 850; case .flicker: 790; case .beacon: 660; case .ember: 630; case .moonmoth: 730; case .gloam: 580; case .nova: 700 }
            let (lift, pace, wob): (Double, Double, Double) = switch feel { case .calm: (1, 1, 0); case .bouncy: (1.08, 1.18, 0.01); case .cuddly: (1.03, 0.9, 0.025); case .cheeky: (1.05, 1.08, 0); case .dreamy: (0.96, 0.8, 0.02); case .smug: (0.97, 0.95, 0); case .curious: (1.04, 1.05, 0); case .pouty: (0.94, 0.9, 0); case .grumpy: (0.88, 0.92, 0) }
            return Tone(pitch: base * lift * (sleepy ? 0.9 : 1), pace: pace * (sleepy ? 0.75 : 1), wob: wob, egg: f == .egg)
        }
    }

    /// The same text always gives the same voice.
    struct Seeded {
        var s: UInt64
        init(_ key: String) { s = key.utf8.reduce(14695981039346656037) { ($0 ^ UInt64($1)) &* 1099511628211 } }
        mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
        mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
        mutating func range(_ a: Double, _ b: Double) -> Double { a + (b - a) * unit() }
    }

    // MARK: Reading the line

    enum Tok: Equatable { case word(String), act(String), mark(String) }
    /// Words, *actions* and marks. (Asides in brackets) are narration, so they're not said.
    static func tokens(_ s: String) -> [Tok] {
        var out: [Tok] = [], word = "", i = s.startIndex
        func flush() { if !word.isEmpty { out.append(.word(word)); word = "" } }
        while i < s.endIndex {
            let c = s[i], rest = s[i...], after = s.index(after: i)
            if c == "*", let e = s[after...].firstIndex(of: "*") { flush(); out.append(.act(String(s[after..<e]).lowercased())); i = s.index(after: e); continue }
            if c == "(", let e = rest.firstIndex(of: ")") { flush(); i = s.index(after: e); continue }
            if let m = [">:3", ":3", ":<", ":(", "<3", "...", "\u{2026}"].first(where: { rest.hasPrefix($0) }) { flush(); out.append(.mark(m == "\u{2026}" ? "..." : m == ":(" ? ":<" : m)); i = s.index(i, offsetBy: m.count); continue }
            if c.isLetter || c.isNumber || c == "'" || c == "\u{2019}" { word.append(c) } else { flush(); if "?!,.~".contains(c) { out.append(.mark(String(c))) } }
            i = after
        }
        flush(); return out
    }

    /// Runs of the same letter squashed: "mrrrrp" is "mrp", "WAAAH" is "wah".
    static func squeeze(_ w: String) -> String { var o = ""; for c in w where c != o.last { o.append(c) }; return o }

    static func plan(_ text: String, _ t: Tone = Tone()) -> [Bit] {
        let p = t.pitch
        if t.egg { return [v(p * 0.8, p, 0.09, 4, 0.45), k(.rest, 0.05), v(p, p * 0.85, 0.08, 4, 0.35)] } // a muffled mm-mm through the shell
        var r = Seeded(text + "\(Int(p))"), out: [Bit] = [], start = 0, lift = 1.0, spoken = 0.0
        func lastVoiced() -> Int? { out.lastIndex { if case .vowel = $0.kind { return true }; return false } }
        func pause(_ s: Double) { if let l = out.last, l.kind != .rest { out.append(k(.rest, s / t.pace)) } }
        for tok in tokens(text) {
            switch tok {
            case .act(let a): out += act(a, p); start = out.count
            case .word(let w):
                if let sp = special(w, p * lift) { out += sp; continue }
                guard spoken < cap * 0.7 else { continue } // long lines: say the start, then wrap up
                let loud = w.count > 1 && w == w.uppercased() && w.contains(where: \.isLetter)
                lift = max(0.86, min(1.2, lift * r.range(0.93, 1.08)))
                let bits = syllables(w, p * lift * (loud ? 1.12 : 1), t, &r).map { var b = $0; if loud { b.loud *= 1.25 }; return b }
                out += bits; spoken += bits.reduce(0) { $0 + $1.len }
            case .mark(let m):
                switch m {
                case "?": if let i = lastVoiced() { out[i].to = out[i].from * 1.45; out[i].len *= 1.3 }; pause(0.11); start = out.count
                case "!": for i in start..<out.count { out[i].loud *= 1.12; out[i].from *= 1.06; out[i].to *= 1.06 }; if let i = lastVoiced() { out[i].to = out[i].from * 0.9 }; pause(0.1); start = out.count
                case "...": if let i = lastVoiced() { out[i].len *= 1.7; out[i].to *= 0.8; out[i].loud *= 0.7 }; pause(0.18); start = out.count
                case ".": if let i = lastVoiced() { out[i].to = out[i].from * 0.88 }; pause(0.1); start = out.count
                case ",": pause(0.07)
                case "~": if let i = lastVoiced() { out[i].wob = 0.04; out[i].len *= 1.5 }
                case ":3": out += mew(p)
                case ">:3": out += growl(0.16) + mew(p * 0.95)
                case ":<": out += [v(p * 1.1, p * 0.78, 0.24, 1, 0.75, wob: 0.025)]
                case "<3": out += [v(p * 1.2, p * 1.2, 0.07, 4, 0.7), k(.rest, 0.04), v(p * 1.35, p * 1.3, 0.11, 4, 0.75)]
                default: break
                }
            }
        }
        while let l = out.last, l.kind == .rest { out.removeLast() }
        if t.wob > 0 { for i in out.indices where out[i].wob == 0 { out[i].wob = t.wob } }
        var total = 0.0; return out.filter { total += $0.len; return total <= cap + 0.8 }
    }

    /// An ordinary word as one to three syllables. The letters pick the vowel and how each syllable starts.
    static func syllables(_ w: String, _ p: Double, _ t: Tone, _ r: inout Seeded) -> [Bit] {
        let l = Array(w.lowercased()); var syl: [(Character?, Character)] = [], onset: Character?, inV = false
        for c in l {
            if "aeiouy".contains(c) { if !inV { syl.append((onset, c)); onset = nil }; inV = true }
            else if c.isNumber { syl.append((nil, "o")); inV = false } else { onset = c; inV = false }
        }
        if syl.count > 1, l.count > 3, l.last == "e", syl.last?.1 == "e", syl.last?.0 != nil { syl.removeLast() } // a quiet e
        if syl.isEmpty { syl = [(l.first, "u")] }
        var out: [Bit] = []
        for (n, (on, vw)) in syl.prefix(3).enumerated() {
            let q = p * r.range(0.9, 1.12) * (n == 0 ? 1 : r.range(0.94, 1.04)), x = ["a": 0, "e": 1, "i": 2, "y": 2, "o": 3, "u": 4][vw] ?? 0
            var from = q * 0.96
            if let c = on {
                if "pbtdkgcq".contains(c) { out.append(k(.click, 0.012, 0.5)) }
                else if "mn".contains(c) { from = q * 0.8 }
                else if "sfhxzj".contains(c) { out.append(k(.breath, 0.022, 0.3)) }
                else if "lrw".contains(c) { from = q * 0.9 }
            }
            out.append(v(from, q * r.range(0.96, 1.06), r.range(0.055, 0.085) / t.pace, x, r.range(0.75, 0.95)))
        }
        out.append(k(.rest, 0.018 / t.pace)); return out
    }

    // MARK: The real sounds

    static func special(_ w: String, _ p: Double) -> [Bit]? {
        let l = w.lowercased(), s = squeeze(l), long = l.count - s.count >= 2, laugh = s.replacingOccurrences(of: "he", with: "").replacingOccurrences(of: "ha", with: "").replacingOccurrences(of: "hi", with: "")
        if s.count >= 4, laugh.isEmpty || laugh == "h" { return giggle(p, min(5, s.count / 2)) }
        switch s {
        case "mrp", "mrup", "prp", "brp": return mrrp(p, up: true)
        case "mrow", "mraw", "mrw", "mreow": return mrrp(p, up: false)
        case "pr", "mr", "prt": return purr(0.6)
        case "nya", "nyah", "nyan", "mew", "meow", "mow", "nyu": return nya(p)
        case "bop", "bops": return boop(p)
        case "z", "zz": return snore(p)
        case "mlem", "blep", "blop": return blep(p)
        case "gr", "grah": return growl(0.3)
        case "hmph", "hmf", "hm", "mhm", "m", "hrm": return [v(p * 0.9, p * 0.85, 0.12, 4, 0.55), v(p * 0.85, p * 0.74, 0.1, 4, 0.42)]
        case "pep", "pip", "squeak", "eep": return [v(p * 1.5, p * 1.8, 0.065, 2, 0.8)]
        case "pop": return pop(p)
        case "achoo", "achu", "choo", "atchoo": return sneeze(p)
        case "nom", "noms", "munch", "chomp", "nomnom": return munch(p, 2)
        case "boing", "sproing": return [v(p * 0.6, p * 1.4, 0.08, 3), v(p * 1.4, p * 0.9, 0.13, 4, 0.8, wob: 0.06)]
        case "sh": return [k(.breath, 0.3, 0.3)]
        default:
            guard long, let x = l.first(where: { "aeiou".contains($0) }) else { return nil }
            return [v(p * 1.25, p * 0.95, 0.42, ["a": 0, "e": 1, "i": 2, "o": 3, "u": 4][x]!, 1, wob: 0.045)] // WAAAH, nooo, eeee
        }
    }

    static func act(_ a: String, _ p: Double) -> [Bit] {
        let words = a.split(whereSeparator: { !$0.isLetter }); func has(_ w: String...) -> Bool { words.contains { x in w.contains { x.hasPrefix($0) } } }
        if has("purr", "prr") { return purr(1.1) }
        if has("pop") { return pop(p) + [k(.rest, 0.12)] + pop(p * 1.1) + [k(.rest, 0.12)] + pop(p * 0.95) }
        if has("boop") { return boop(p) }
        if has("blep", "mlem", "lick") { return blep(p) }
        if has("yawn", "sleepy", "stretch") { return yawn(p) }
        if has("sniff") { return (0..<3).flatMap { _ in [k(.breath, 0.05, 0.45), k(.rest, 0.05)] } }
        if has("headbutt", "nuzzle", "bonk", "nudge") { return [k(.click, 0.012, 0.7), v(p * 0.6, p * 0.5, 0.05, 3, 0.5), k(.rest, 0.08)] + mrrp(p, up: true) }
        if has("giggle", "hehe", "snicker", "titter") { return giggle(p, 4) }
        if has("pant") { return (0..<4).flatMap { _ in [k(.breath, 0.06, 0.4), k(.rest, 0.04)] } }
        if has("grumble", "growl", "grr") { return growl(0.4) }
        if has("sigh", "huff", "hmph") { return [k(.breath, 0.38, 0.35)] }
        if has("munch", "nom", "chomp", "crunch", "eat") { return munch(p, 3) }
        if has("sneeze", "achoo") { return sneeze(p) }
        if has("vibrat", "wiggle", "wobble") { return [Bit(from: p, to: p * 1.05, len: 0.38, kind: .trill, loud: 0.7)] }
        if has("hum", "sing", "la") { return [v(p, p, 0.13, 4, 0.6), v(p * 1.12, p * 1.12, 0.13, 4, 0.6), v(p * 1.26, p * 1.2, 0.2, 4, 0.6, wob: 0.03)] }
        if has("mrrp", "mew", "meow", "chirp", "trill") { return mrrp(p, up: true) }
        if has("gasp") { return [v(p * 1.1, p * 1.5, 0.08, 0, 0.6), k(.breath, 0.06, 0.3)] }
        if has("blink") { return [v(p * 0.95, p, 0.08, 4, 0.35)] }
        if has("boop", "squish", "squeak") { return [v(p * 1.5, p * 1.8, 0.065, 2, 0.8)] }
        return [] // *stares*, *sits nicely*: just things he does
    }

    /// The :3 sound. A little "m-mew~" that tips up at the end.
    static func mew(_ p: Double) -> [Bit] { [v(p * 0.85, p * 0.95, 0.035, 4, 0.5), v(p * 1.1, p * 1.35, 0.07, 1, 0.85), v(p * 1.35, p * 1.22, 0.1, 3, 0.75, wob: 0.03)] }
    static func mrrp(_ p: Double, up: Bool) -> [Bit] { [v(p * 0.7, p * 0.85, 0.05, 4, 0.55), Bit(from: p * 0.85, to: p * 0.95, len: 0.09, kind: .trill, loud: 0.8), up ? v(p * 0.95, p * 1.3, 0.07, 1) : v(p * 1.1, p * 0.8, 0.13, 3)] }
    static func nya(_ p: Double) -> [Bit] { [v(p * 0.85, p, 0.04, 4, 0.55), v(p * 1.15, p * 1.3, 0.05, 2), v(p * 1.3, p * 1.1, 0.12, 0, 1, wob: 0.03)] }
    static func boop(_ p: Double) -> [Bit] { [k(.click, 0.01, 0.5), v(p * 0.7, p * 1.25, 0.07, 4), v(p * 1.25, p * 1.15, 0.04, 3, 0.6)] }
    static func blep(_ p: Double) -> [Bit] { [k(.click, 0.01, 0.6), v(p * 1.2, p * 1.3, 0.035, 1, 0.7)] }
    static func pop(_ p: Double) -> [Bit] { [k(.click, 0.008, 0.8), v(p * 0.8, p * 1.6, 0.03, 3, 0.7)] }
    static func giggle(_ p: Double, _ n: Int) -> [Bit] { (0..<max(2, n)).flatMap { j in let d = 1.0 - 0.04 * Double(j); return [k(.breath, 0.015, 0.3), v(p * 1.2 * d, p * 1.1 * d, 0.05, 1, 0.85), k(.rest, 0.035)] } }
    static func purr(_ len: Double) -> [Bit] { [k(.purr, len * 0.45, 0.7, at: 120), k(.rest, 0.05), k(.purr, len * 0.55, 0.85, at: 104)] }
    static func growl(_ len: Double) -> [Bit] { [Bit(from: 190, to: 160, len: len, kind: .growl, loud: 0.6)] } // a small grr. Not scary. Tries to be.
    static func munch(_ p: Double, _ n: Int) -> [Bit] { (0..<n).flatMap { j in [k(.click, 0.008, 0.6), v(p * (0.75 + 0.03 * Double(j % 2)), p * 0.65, 0.05, 3, 0.55), k(.rest, 0.06)] } + [v(p, p * 1.25, 0.09, 1, 0.8)] }
    static func snore(_ p: Double) -> [Bit] { [k(.breath, 0.5, 0.35), Bit(from: 70, to: 60, len: 0.4, kind: .growl, loud: 0.3), k(.rest, 0.1), v(p * 1.1, p * 0.9, 0.2, 2, 0.22)] } // in, out, and a tiny whistle
    static func sneeze(_ p: Double) -> [Bit] { [v(p, p * 1.15, 0.1, 0, 0.5), v(p * 1.15, p * 1.3, 0.08, 1, 0.6), k(.rest, 0.06), k(.click, 0.01, 1), k(.breath, 0.12, 0.9), v(p * 1.3, p, 0.06, 4, 0.7)] }
    static func yawn(_ p: Double) -> [Bit] { [v(p * 0.8, p * 1.1, 0.18, 0, 0.5), v(p * 1.1, p * 0.7, 0.32, 3, 0.45, wob: 0.02), k(.breath, 0.12, 0.25), v(p * 0.9, p, 0.05, 4, 0.35)] }

    // MARK: Sound

    static let rate = 44100.0
    /// How loud each harmonic is, per vowel. Brighter for e and i, rounder for o and u.
    static let colour: [(Double, Double, Double, Double)] = [(1, 0.55, 0.3, 0.12), (1, 0.25, 0.45, 0.2), (1, 0.1, 0.5, 0.25), (1, 0.6, 0.12, 0.04), (1, 0.18, 0.04, 0)]

    static func render(_ bits: [Bit]) -> [Float] {
        let n = Int((bits.reduce(0) { $0 + $1.len } + 0.03) * rate)
        var out = [Float](repeating: 0, count: n), i = 0, ph = 0.0, lp = 0.0, r = Seeded("breath")
        for b in bits {
            let m = max(1, Int(b.len * rate))
            for j in 0..<m where i < n {
                let q = Double(j) / Double(m), t = Double(j) / rate, noise = r.unit() * 2 - 1
                let env = b.kind == .click ? exp(-t / 0.004) : min(1, t / 0.006) * (q > 0.6 ? 0.5 + 0.5 * cos((q - 0.6) / 0.4 * .pi) : 1)
                let f = (b.from + (b.to - b.from) * q) * (1 + b.wob * sin(2 * .pi * 6.5 * t)) * (q < 0.15 ? 0.97 + 0.2 * q : 1) // every syllable scoops up a touch
                ph += f / rate; let w = 2 * Double.pi * ph
                var s = 0.0
                switch b.kind {
                case .rest: s = 0
                case .vowel(let x): let h = colour[min(4, max(0, x))]; s = (sin(w) * h.0 + sin(2 * w) * h.1 + sin(3 * w) * h.2 + sin(4 * w) * h.3) / (h.0 + h.1 + h.2 + h.3) * 1.3
                case .click: lp += (noise - lp) * 0.6; s = noise - lp
                case .breath: lp += (noise - lp) * 0.22; s = lp * 1.7
                case .purr: lp += (noise - lp) * 0.07; s = (sin(w) * 0.6 + sin(2 * w) * 0.3 + lp * 1.4) * pow(0.5 + 0.5 * sin(2 * .pi * 24 * t), 2)
                case .growl: lp += (noise - lp) * 0.1; let saw = 2 * (ph - floor(ph)) - 1; s = (saw * 0.55 + lp) * (0.4 + 0.6 * abs(sin(.pi * 36 * t)))
                case .trill: s = (sin(w) + sin(2 * w) * 0.2) * (0.35 + 0.65 * abs(sin(.pi * 28 * t)))
                }
                out[i] = Float(max(-0.7, min(0.7, s * env * b.loud * 0.5))); i += 1
            }
        }
        return out
    }
}
