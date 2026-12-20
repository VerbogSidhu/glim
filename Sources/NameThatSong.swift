import Foundation

/// Name That Song: Glim reads out clues about one of the songs he's heard you play, and you pick it from three.
/// A new clue every few seconds; the sooner you get it, the more it's worth. The rules live in SongQuiz.swift.
final class NameThatSong: MiniGame {
    private enum Phase { case hello, ask, reveal, empty }
    private let shelf: [SongQuiz.Tune]
    private var phase = Phase.hello, clock = 2.2, number = 0, shown = 0, right = 0, asked: Set<String> = [], q: SongQuiz.Round?, chosen: Int?, chalk = 0.0
    private var words = Pops(), chat = GameChatter(), g = SystemRandomNumberGenerator()
    /// Seconds between clues, and how long he waits after the last one.
    private let gap = 6.0, last = 10.0
    /// Asks LRCLIB for the song's lines and album, and calls back on the main thread. World sets it; screenshots and tests leave it out.
    var lookup: ((SongQuiz.Tune, @escaping (_ lines: [String], _ album: String) -> Void) -> Void)?

    override init(_ k: GameKind, _ s: Save, _ c: PixelCanvas?) {
        shelf = SongQuiz.shelf(s.heart); super.init(k, s, c)
        if shelf.count < SongQuiz.enough { phase = .empty; clock = 6 } else { chat.say(SongQuiz.hello, 2.2) }
    }

    private var rounds: Int { min(SongQuiz.rounds, shelf.count) }

    override func update(_ dt: Double) {
        super.update(dt); words.tick(dt); chat.tick(dt); clock -= dt; chalk = max(0, chalk - dt)
        switch phase {
        case .empty: if clock <= 0 { over = true }
        case .hello: if clock <= 0 { next() }
        case .ask:
            if clock <= 0 {
                if shown < (q?.clues.count ?? 0) { reveal() } else { pick(nil) }
            }
        case .reveal: if clock <= 0 { if number >= rounds { over = true } else { next() } }
        }
    }

    private func next() {
        guard let r = SongQuiz.round(shelf, asked: asked, using: &g) else { over = true; return }
        number += 1; asked.insert(SongQuiz.key(r.answer)); q = r; shown = 0; chosen = nil; phase = .ask; reveal()
        let n = number
        lookup?(r.answer) { [weak self] lines, album in
            guard let self, self.number == n, self.phase == .ask, var r = self.q else { return }
            var new: [SongQuiz.Clue] = []
            if r.answer.album.isEmpty, !album.isEmpty { r.answer.album = album; new += SongQuiz.albumClues(r.answer, among: r.choices) }
            if let l = SongQuiz.lyric(lines, r.answer, among: r.choices, using: &self.g) { new.append(l) }
            guard !new.isEmpty else { return }
            let got = SongQuiz.adding(new, to: r, shown: self.shown); r.pool = got.pool; r.clues = got.clues; self.q = r
        }
    }

    private func reveal() {
        guard let r = q, shown < r.clues.count else { return }
        shown += 1; chalk = 0.35; clock = shown < r.clues.count ? gap : last; sound(.tick)
    }

    private func pick(_ i: Int?) {
        guard phase == .ask, !over, let r = q else { return }
        chosen = i; phase = .reveal; clock = 2.4
        if let i, r.choices[i] == r.answer {
            let p = SongQuiz.points(shown: shown); score += p; right += 1; sound(.coin)
            words.add("+\(p)", 132, 84 + Double(i) * 14); chat.say(shown == 1 ? SongQuiz.quick : SongQuiz.right, 2)
        } else { sound(.eek); chat.say(i == nil ? SongQuiz.late : SongQuiz.wrong, 2) }
        if number >= rounds { clock = 3.6; chat.say([SongQuiz.verdict(score, right: right)], 3.6) }
    }

    override func press(_ k: GameKey) {
        switch k {
        case .n1: pick(0); case .n2: pick(1); case .n3: pick(2)
        case .action: if phase == .ask, let r = q, shown < r.clues.count { reveal(); chat.say(SongQuiz.hint, 1.4) } else if phase == .empty { over = true }
        default: break
        }
    }
    override func click(_ x: Double, _ y: Double) {
        if phase == .empty { over = true; return }
        if y >= 82, x >= 46 { pick(max(0, min(2, Int((y - 82) / 14)))) } else if y < 78 { press(.action) }
    }

    // MARK: Drawing

    override func draw(_ c: PixelCanvas) {
        // A little radio studio after dark.
        c.rect(0, 0, c.w, c.h, 0x2A2440); for i in 0..<8 { c.rect(i * 22, 0, 11, c.h, 0x302A4A) }
        c.rect(0, 116, c.w, 10, 0x4A3550); c.rect(0, 116, c.w, 1, 0x6A4C70)
        drawHost(c)
        card(c)
        buttons(c)
        words.draw(c); chat.draw(c, 24, 70)
        let dots = (1...max(1, rounds)).map { $0 < number || $0 == number && phase == .reveal ? "*" : $0 == number ? "+" : "." }.joined()
        let secs = phase == .ask ? " \(max(0, Int(clock.rounded(.up))))S" : ""
        hud(c, phase == .empty ? "" : dots + secs)
    }

    private func drawHost(_ c: PixelCanvas) {
        var p = Pose(t: t); p.lookY = 0.3; p.lookX = 0.7
        let ok = chosen.flatMap { i in q.map { $0.choices[i] == $0.answer } } ?? false
        switch phase {
        case .empty: p.eyes = .sad; p.mouth = .small; p.lookX = 0
        case .hello: p.eyes = .happy; p.paws = .wave; p.mouth = .grin
        case .ask: p.eyes = chalk > 0 ? .wide : shown >= 3 ? .squint : .open; p.mouth = chalk > 0 ? .small : .smile; p.lookX = 0.8; p.lookY = -0.2
        case .reveal:
            if ok { p.eyes = shown == 1 ? .sparkle : .happy; p.mouth = .grin; p.paws = .cheer; p.blush = shown == 1; p.mark = shown == 1 ? .shine : nil }
            else { p.eyes = .dots; p.mouth = .flat; p.mark = chosen == nil ? .sweat : .what }
        }
        drawGlim(c, p, 24, 122)
        // His little desk microphone.
        c.rect(36, 104, 2, 12, Ink.dark); c.ellipse(37, 101, 4, 5, Ink.dark); c.ellipse(37, 101, 3, 4, 0x9C9FB6); c.rect(35, 99, 4, 1, 0x6E7190); c.rect(35, 102, 4, 1, 0x6E7190); c.rect(32, 115, 11, 2, Ink.dark)
    }

    /// The clue card: one clue per line, the newest one bright.
    private func card(_ c: PixelCanvas) {
        let x = 2, y = 13, w = c.w - 4, h = 68
        c.rect(x, y, w, h, Ink.dark); c.rect(x + 1, y + 1, w - 2, h - 2, Ink.paper); c.rect(x + 1, y + h - 2, w - 2, 1, Ink.paperLo)
        if phase == .empty {
            for (i, l) in SongQuiz.empty.enumerated() { c.text(SongQuiz.fold(l), x + 6, y + 14 + i * 11, Ink.dark) }
            return
        }
        guard let r = q, phase != .hello else {
            c.text("NAME THAT SONG", x + 6, y + 6, Ink.red); c.text("CLUES COME ONE BY ONE.", x + 6, y + 22, Ink.dark)
            c.text("SOONER IS MORE POINTS.", x + 6, y + 32, Ink.dark); c.text("SPACE FOR THE NEXT CLUE.", x + 6, y + 42, Ink.soft)
            return
        }
        var ty = y + 4
        for (i, clue) in r.clues.prefix(shown).enumerated() {
            let fresh = i == shown - 1 && phase == .ask, col: RGB = fresh ? (chalk > 0 ? Ink.ember : Ink.dark) : Ink.soft
            let rows = SongQuiz.wrap(clue.text, width: SongQuiz.width, lines: clue.kind == .fact ? 3 : 2)
            c.text("\(i + 1)", x + 2, ty, Ink.red)
            for row in rows { c.text(row, x + 10, ty, col); ty += 8 }
            ty += 2
        }
    }

    /// Three answers, numbered. After a pick, the right one goes green and a wrong pick goes red.
    private func buttons(_ c: PixelCanvas) {
        guard let r = q, phase == .ask || phase == .reveal else { return }
        for (i, t) in r.choices.enumerated() {
            let x = 46, y = 82 + i * 14, w = c.w - x - 2
            var fill: RGB = 0x4B4170, ink: RGB = Ink.cream
            if phase == .reveal { if t == r.answer { fill = 0x3E8E5E } else if chosen == i { fill = 0xA4413A } else { ink = 0x9A93B8 } }
            c.rect(x, y, w, 12, Ink.dark); c.rect(x + 1, y + 1, w - 2, 10, fill); c.rect(x + 1, y + 1, w - 2, 1, mix(fill, 0xFFFFFF, 0.25))
            c.rect(x + 2, y + 2, 9, 8, Ink.dark); c.text("\(i + 1)", x + 4, y + 3, Ink.brassHi)
            c.text(SongQuiz.trim(t.name, (w - 16) / 6), x + 14, y + 3, ink)
        }
    }
}
