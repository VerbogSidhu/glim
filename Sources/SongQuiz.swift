import Foundation

/// The rules for Name That Song, the arcade game where Glim gives clues about one of your songs and you pick it out of three.
/// Every song comes from what he has heard you play himself (Save.heart.songs, with the album he heard it on in heart.albums).
/// Clues: how often you've played it, who it's by, the year, the album, something he knows about the track, a lyric line
/// from LRCLIB, and as a last resort the first letter. Foundation only, so the rule tests can see it.

enum SongQuiz {
    struct Tune: Equatable { var name: String, artist: String, album: String, plays: Int }
    enum Kind: String { case plays, artist, year, album, fact, lyric, letters }
    struct Clue: Equatable { var kind: Kind, text: String }
    /// `pool` is every clue he could give; `clues` are the three he will, in order.
    struct Round { var answer: Tune, choices: [Tune], pool: [Clue], clues: [Clue] }

    static let rounds = 8, choices = 3, width = 25
    /// Songs he needs to have heard before there's a game worth playing.
    static let enough = 4

    // MARK: Songs

    /// The same song under the same artist, however it was spelt.
    static func key(_ t: Tune) -> String { SongTalk.plain(t.name) + "\t" + t.artist.lowercased() }

    /// Every song he's heard you play, one entry each, most played first.
    static func shelf(_ h: Heart) -> [Tune] {
        var out: [String: Tune] = [:]
        for (k, n) in h.songs {
            let p = k.components(separatedBy: "\t"), name = p[0].trimmingCharacters(in: .whitespaces), artist = p.count > 1 ? p[1] : ""
            guard !name.isEmpty, !fold(name).isEmpty else { continue }
            var t = Tune(name: name, artist: artist, album: h.albums[k] ?? "", plays: n)
            if let old = out[key(t)] { t.plays += old.plays; if t.album.isEmpty { t.album = old.album }; if old.plays > n { t.name = old.name } }
            out[key(t)] = t
        }
        return out.values.sorted { $0.plays > $1.plays || $0.plays == $1.plays && $0.name < $1.name }
    }

    /// A song to ask about, and two others to choose from. Favourites come up more, but everything gets a turn.
    /// Songs by the same artist make the best wrong answers, so he reaches for those first.
    static func round<R: RandomNumberGenerator>(_ shelf: [Tune], asked: Set<String>, using g: inout R) -> Round? {
        let left = shelf.filter { !asked.contains(key($0)) }
        guard shelf.count >= choices, !left.isEmpty else { return nil }
        let weights = left.map { 1 + Double($0.plays).squareRoot() }
        var roll = Double.random(in: 0..<weights.reduce(0, +), using: &g), answer = left[left.count - 1]
        for (t, w) in zip(left, weights) { if roll < w { answer = t; break }; roll -= w }
        let others = shelf.filter { SongTalk.plain($0.name) != SongTalk.plain(answer.name) }
        let same = others.filter { $0.artist.lowercased() == answer.artist.lowercased() }.shuffled(using: &g)
        let rest = others.filter { $0.artist.lowercased() != answer.artist.lowercased() }.shuffled(using: &g)
        // Mostly the same artist, but now and then one from someone else, so the artist clue has something to do.
        var order = same + rest
        if !same.isEmpty, !rest.isEmpty, Double.random(in: 0..<1, using: &g) < 0.3 { order = [same[0], rest[0]] + same.dropFirst() + rest.dropFirst() }
        var wrong: [Tune] = []
        for t in order where wrong.count < choices - 1 && !wrong.contains(where: { SongTalk.plain($0.name) == SongTalk.plain(t.name) }) { wrong.append(t) }
        guard wrong.count == choices - 1 else { return nil }
        let all = ([answer] + wrong).shuffled(using: &g), pool = clues(answer, among: all, shelf: shelf)
        return Round(answer: answer, choices: all, pool: pool, clues: plan(pool))
    }

    // MARK: Clues

    /// Albums of the two artists he knows best, and the year each came out.
    static let years: [String: (fan: SongTalk.Fan, year: Int)] = [
        "teen week": (.jane, 2021), "frailty": (.jane, 2021), "census designated": (.jane, 2023), "revengeseekerz": (.jane, 2025), "heart": (.jane, 2025), "heart ep": (.jane, 2025), "♡": (.jane, 2025),
        "punk2": (.brakence, 2020), "hypochondriac": (.brakence, 2022), "marrow": (.brakence, 2026),
    ]
    static func year(_ t: Tune) -> Int? {
        guard let fan = SongTalk.fan(t.artist), let y = years[SongTalk.plain(t.album)], y.fan == fan else { return nil }
        return y.year
    }

    /// Every clue he could give about this song, weakest first. The lyric line comes later, once LRCLIB answers.
    static func clues(_ t: Tune, among all: [Tune], shelf: [Tune]) -> [Clue] {
        var out: [Clue] = []
        let top = shelf.first.map { key($0) == key(t) && $0.plays >= 3 } ?? false
        out.append(Clue(kind: .plays, text: top ? "Your most played song." : t.plays <= 1 ? "Played once. Just once." : t.plays < 5 ? "Played \(t.plays) times. Not many." : "Played \(t.plays) times with me."))
        if Set(all.map { $0.artist.lowercased() }).count > 1, !t.artist.isEmpty { out.append(Clue(kind: .artist, text: "By \(t.artist).")) }
        out += albumClues(t, among: all)
        if let f = fact(t, among: all) { out.append(Clue(kind: .fact, text: f)) }
        let words = clean(t.name).split(separator: " ").count, first = fold(t.name).first.map(String.init) ?? "?"
        out.append(Clue(kind: .letters, text: "Starts with \(first). \(words == 1 ? "One word" : "\(words) words")."))
        return out
    }

    /// The year and the album, when he knows the album and it isn't just the song's own name (or another song on offer).
    static func albumClues(_ t: Tune, among all: [Tune] = []) -> [Clue] {
        var out: [Clue] = []
        if let y = year(t) { out.append(Clue(kind: .year, text: "Came out in \(y).")) }
        let album = SongTalk.plain(t.album), title = SongTalk.plain(t.name)
        if !album.isEmpty, !album.contains(title), !title.contains(album), !album.hasSuffix("single"), !all.contains(where: { SongTalk.plain($0.name) == album }) { out.append(Clue(kind: .album, text: "On \(clean(t.album)).")) }
        return out
    }

    private static func rank(_ k: Kind) -> Int { switch k { case .plays: 0; case .artist: 1; case .year: 2; case .album: 3; case .fact: 4; case .lyric: 5; case .letters: 6 } }

    /// The three he'll give, in order: the weakest, then the two strongest. The first letter only if there's little else.
    static func plan(_ all: [Clue]) -> [Clue] {
        var s = all.sorted { rank($0.kind) < rank($1.kind) }
        if s.filter({ $0.kind != .letters }).count >= choices { s.removeAll { $0.kind == .letters } }
        return s.count <= choices ? s : [s[0], s[s.count - 2], s[s.count - 1]]
    }

    /// New clues turned up after `shown` were already out (a lyric line, or the album, once LRCLIB answers).
    /// The ones shown stay; the rest are planned again with the new ones in.
    static func adding(_ new: [Clue], to round: Round, shown: Int) -> (pool: [Clue], clues: [Clue]) {
        let pool = round.pool.filter { c in !new.contains { $0.kind == c.kind } } + new, keep = Array(round.clues.prefix(shown))
        guard keep.count < choices else { return (pool, round.clues) }
        var rest: [Clue] = []; for c in plan(pool) where !keep.contains(c) && !rest.contains(c) { rest.append(c) }
        return (pool, keep + rest.suffix(choices - keep.count))
    }

    /// Something he knows about this track (from his song lines), with the title taken out. Nil if it would give the game away.
    static func fact(_ t: Tune, among all: [Tune]) -> String? {
        let pool: [String: [String]]
        switch SongTalk.fan(t.artist) { case .jane: pool = SongTalk.janeSongs; case .brakence: pool = SongTalk.brakenceSongs; case nil: return nil }
        let lines = (pool[SongTalk.plain(t.name)] ?? []).compactMap { redact($0, all.map(\.name)) }.filter { wrap($0).count <= 3 }
        return lines.randomElement()
    }

    /// The line without its opening "Title." or "Title!", if what's left doesn't name any of the songs on offer.
    static func redact(_ line: String, _ titles: [String]) -> String? {
        var s = line.trimmingCharacters(in: .whitespaces)
        for title in titles {
            let low = s.lowercased().replacingOccurrences(of: "\u{2019}", with: "'"), p = SongTalk.plain(title)
            if low.hasPrefix(p), let end = s.firstIndex(where: { ".!?".contains($0) }), s.distance(from: s.startIndex, to: end) <= p.count + 1 {
                s = String(s[s.index(after: end)...]).trimmingCharacters(in: .whitespaces)
            }
        }
        let low = " " + s.lowercased().replacingOccurrences(of: "\u{2019}", with: "'") + " "
        guard s.count >= 8, !titles.contains(where: { named(SongTalk.plain($0), in: low) }) else { return nil }
        return s
    }

    /// Whether a title shows up at the start of a word ("flings" counts for Fling, "conflict" doesn't).
    private static func named(_ title: String, in text: String) -> Bool {
        guard !title.isEmpty else { return false }
        var from = text.startIndex
        while let r = text.range(of: title, range: from..<text.endIndex) {
            if !(text[..<r.lowerBound].last?.isLetter ?? false) { return true }
            from = text.index(after: r.lowerBound)
        }
        return false
    }

    /// A line of the song to quote, that doesn't say the title or any other choice. Prefers lines from the middle.
    static func lyric<R: RandomNumberGenerator>(_ lines: [String], _ t: Tune, among all: [Tune], using g: inout R) -> Clue? {
        let titles = all.map { SongTalk.plain($0.name) }
        let ok = lines.enumerated().filter { _, l in
            let low = " " + l.lowercased().replacingOccurrences(of: "\u{2019}", with: "'") + " ", n = fold(l).count
            return n >= 12 && n <= width * 2 - 4 && !titles.contains { named($0, in: low) } && !named(t.artist.lowercased(), in: low)
        }
        guard !ok.isEmpty else { return nil }
        let mid = ok.filter { $0.offset >= lines.count / 5 && $0.offset <= lines.count * 4 / 5 }
        return (mid.isEmpty ? ok : mid).randomElement(using: &g).map { Clue(kind: .lyric, text: "'" + $0.element.trimmingCharacters(in: .whitespaces) + "'") }
    }

    // MARK: Scoring

    /// Three points on the first clue, two on the second, one on the last.
    static func points(shown: Int) -> Int { max(1, choices + 1 - shown) }
    static let best = rounds * choices

    // MARK: Text for the little screen

    /// Folded to what the pixel font can draw: capitals, digits and a little punctuation.
    static func fold(_ s: String) -> String {
        var out = ""
        for ch in s.replacingOccurrences(of: "♡", with: "<3").folding(options: .diacriticInsensitive, locale: nil).uppercased() {
            switch ch {
            case "A"..."Z", "0"..."9", " ", ".", ",", "!", "?", ":", "-", "+", "/", "'", "(", ")", "%", "*", "<", ">": out.append(ch)
            case "\u{2019}", "\u{2018}", "\"", "\u{201C}", "\u{201D}", "`": out.append("'")
            case "&": out.append("+")
            case "\u{2013}", "\u{2014}", "_", "~": out.append("-")
            case ";": out.append(",")
            case "\u{2026}": out += "..."
            default: if ch.isWhitespace { out.append(" ") }
            }
        }
        return out.split(separator: " ", omittingEmptySubsequences: true).joined(separator: " ")
    }
    /// Plain text with curly quotes straightened, for clues.
    static func clean(_ s: String) -> String { s.replacingOccurrences(of: "\u{2019}", with: "'").trimmingCharacters(in: .whitespaces) }

    /// Word-wrapped for the screen, at most `lines` rows. Anything cut ends in "..".
    static func wrap(_ s: String, width w: Int = width, lines: Int = 9) -> [String] {
        var rows: [String] = [], cur = ""
        for word in fold(s).split(separator: " ").map(String.init) {
            var word = word
            while word.count > w { if !cur.isEmpty { rows.append(cur); cur = "" }; rows.append(String(word.prefix(w))); word = String(word.dropFirst(w)) }
            if cur.isEmpty { cur = word } else if cur.count + 1 + word.count <= w { cur += " " + word } else { rows.append(cur); cur = word }
        }
        if !cur.isEmpty { rows.append(cur) }
        if rows.count > lines { rows = Array(rows.prefix(lines)); rows[lines - 1] = String(rows[lines - 1].prefix(w - 2)) + ".." }
        return rows
    }
    /// One row, cut with ".." if it's too long.
    static func trim(_ s: String, _ w: Int) -> String { let f = fold(s); return f.count <= w ? f : String(f.prefix(w - 2)).trimmingCharacters(in: .whitespaces) + ".." }

    // MARK: What he says

    static let hello = ["Name that song. I do clues.", "I listen. Do you, though?", "Eight songs. All yours.", "*shuffles clue cards*", "I know your songs. Mostly."]
    static let quick = ["ONE clue. Show-off.", "First clue! Unbelievable.", "Didn't even need the rest.", "Straight away. Noted.", "Fast. Very fast. Hm."]
    static let right = ["Yes. That one.", "Correct. *taps paper*", "Got it.", "That's the one.", "Right. Obviously.", "Mm-hm. Correct.", "You do listen."]
    static let wrong = ["No.", "Not that one.", "Close. Not really.", "*hums the right one*", "I'll pretend I missed that.", "Hm. No.", "Wrong. Sorry. Not sorry."]
    static let late = ["Time. Too slow.", "Out of time.", "*taps the clock*", "I waited. Ages."]
    static let hint = ["Another clue? Fine.", "Here. A crumb.", "*slides a clue over*", "Helping. Just this once."]
    static let empty = ["I don't know enough", "of your songs yet.", "Play me a few more."]

    /// The last thing he says, by how it went. Short enough for his game bubble.
    static func verdict(_ score: Int, right: Int) -> String {
        if score >= best { return "Every point. Show-off." }
        if right == rounds { return "All \(rounds). Not bad at all." }
        if right >= rounds - 2 { return "\(right) right. You listen." }
        if right >= rounds / 2 { return "\(right) right. A win. Ish." }
        if right > 0 { return "\(right) right. Play me more." }
        return "None. Same songs, right?"
    }
}
