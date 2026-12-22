import Foundation

/// "Help Me Decide": a coin, a die, yes or no, and picking from your own list. The result is always a fair roll made
/// first; the rare surprises (a coin on its edge, the snail wanting a vote) are only theatre around it. He counts every
/// decision, and notices when you ask the same thing twice in a day. Foundation only, so the rule checks can run it.
enum Decide {
    enum Kind: Equatable { case coin, die, yesNo, pick([String]) }

    struct Decision: Equatable {
        /// What he says while he's at it, one pool per beat.
        var beats: [[String]]
        /// Plain and clear, on its own.
        var answer: String
        /// Something dry to add after it; one is chosen.
        var remarks: [String]
    }

    static let edgeOdds = 40, snailOdds = 40, most = 50

    /// The options in what you typed: split on commas and new lines, trimmed, blanks and repeats dropped.
    static func options(_ text: String) -> [String] {
        var seen = Set<String>(), out: [String] = []
        for part in text.components(separatedBy: CharacterSet(charactersIn: ",\n\r")) {
            let t = part.trimmingCharacters(in: .whitespaces)
            if !t.isEmpty, seen.insert(t.lowercased()).inserted { out.append(t) }
        }
        return Array(out.prefix(most))
    }

    /// The same question, however it was typed.
    static func key(_ k: Kind) -> String {
        switch k {
        case .coin: "coin"
        case .die: "die"
        case .yesNo: "yesNo"
        case .pick(let o): "pick:" + o.map { $0.lowercased() }.sorted().joined(separator: "|")
        }
    }

    /// Long options are cut so they fit in a bubble.
    static func short(_ s: String) -> String { s.count <= 40 ? s : s.prefix(38).trimmingCharacters(in: .whitespaces) + "…" }

    static func make<G: RandomNumberGenerator>(_ kind: Kind, book: inout DecideBook, now: Date = Date(), using g: inout G) -> Decision {
        var beats: [[String]], answer: String, remarks: [String], other = ""
        switch kind {
        case .coin:
            let heads = Bool.random(using: &g)
            beats = [["*flips a coin*", "*finds a coin. flips it*", "Coin. Up it goes.", "*tosses the coin very high*", "Stand back. Coin.", "*flips it off one paw*"]]
            answer = heads ? "Heads." : "Tails."; other = heads ? "tails" : "heads"
            remarks = heads ? headsLines : tailsLines
            if Int.random(in: 0..<edgeOdds, using: &g) == 0 { beats += [["It landed on its EDGE.", "...It's standing on its EDGE.", "ON ITS EDGE. Nobody move."], ["*blows on it* There. It fell.", "*pokes it* Now it counts.", "*flicks it over* Decided."]] }
        case .die:
            let n = Int.random(in: 1...6, using: &g)
            beats = [["*rolls a die*", "*shakes the die far too long*", "Rolling. Watch.", "*blows on the die*", "Die. Table. Go.", "*rattles it by one ear*"]]
            answer = "\(n)."; other = "\(n % 6 + 1)"
            remarks = dieLines[n - 1] + ["I counted the dots. Twice. \(n)."]
        case .yesNo:
            let yes = Bool.random(using: &g)
            beats = [["*thinks*", "*consults the tail light*", "Hmm.", "*stares into the middle distance*", "*closes eyes. thinks hard*", "Let me ask the lantern."]]
            answer = yes ? "Yes." : "No."; other = yes ? "no" : "yes"
            remarks = yes ? yesLines : noLines
        case .pick(let options):
            let o = options.isEmpty ? ["nothing"] : options, i = Int.random(in: 0..<o.count, using: &g)
            beats = o.count < 2 ? [["*looks at the list*"]] : [["*reads the list*", "*reads it. reads it again*", "\(o.count) options. I counted.", "*squints at your handwriting*", "*walks along the options*", "Serious business. Hold still."]]
            answer = short(o[i]) + "."; other = short(o[(i + 1) % o.count])
            remarks = o.count < 2 ? ["One option. I picked it. Exhausting.", "You only gave me one. Bold test.", "I chose carefully. From one."] : pickLines
        }
        if Int.random(in: 0..<snailOdds, using: &g) == 0, !other.isEmpty, !kind.lone {
            beats.append(["The snail wants a vote. He says \(other).", "The snail voted \(other). He is very sure."])
            remarks = ["The snail has been overruled.", "The snail's vote doesn't count. He knows why.", "Sorry, snail. Rules are rules.", "The snail is appealing. Slowly."]
        }
        let (times, total) = book.count(key(kind), now: now)
        if times > 1 { remarks = again(kind, times) }
        else if total % 10 == 0 { remarks = ["That's decision number \(total). I've been counting.", "\(total) decisions. You're welcome.", "Number \(total). I should get a hat for this."] }
        return Decision(beats: beats, answer: answer, remarks: remarks)
    }

    /// He noticed. `n` is how many times today, this one included.
    static func again(_ k: Kind, _ n: Int) -> [String] {
        let nth = n == 2 ? "Twice" : "\(n) times"
        var l = ["\(nth) today. I noticed.", "You asked this already. I counted: \(n).", "Didn't like the last one?", "Asking until it says what you want. I see you.", "\(nth). The answer doesn't owe you anything."]
        switch k {
        case .coin: l += ["The coin is getting dizzy. That's \(n).", "Same coin. Same me. \(nth)."]
        case .die: l += ["The die has been through enough today.", "\(n) rolls. Are we playing something? Am I winning?"]
        case .yesNo: l += ["Is it the same question? It feels like the same question.", "\(n) yes-or-nos. Big day."]
        case .pick: l += ["Same list. I remember lists.", "These again. They're nervous now."]
        }
        return l
    }

    static let headsLines = ["Obviously.", "I called it. Quietly. Afterwards.", "A strong head side.", "The coin has spoken.", "Good coin.", "That's final. Unless you flip again. Don't.", "Heads. Like mine. Better ears on mine.", "No further questions.", "I watched the whole way down.", "Firm landing.", "WOW. Heads. Never gets old.", "Do the heads thing, then."]
    static let tailsLines = ["I have a tail. Coincidence.", "Tails. My favourite end.", "The coin has spoken. Backwards.", "That's that.", "I didn't touch it. Much.", "Very tail of it.", "Go on then. Tails things.", "WOW. Tails. Incredible coin.", "It spun nine times. I counted.", "No arguing with a coin.", "Lands like it meant it.", "Right. Settled."]
    static let dieLines: [[String]] = [
        ["One. A small number. Brave.", "One dot. Easiest to count.", "Lonely dot.", "Only one. I checked."],
        ["Two. A pair. Cosy.", "Two dots, looking at each other.", "Modest.", "Two. That's both my ears."],
        ["Three. Respectable.", "Three dots in a slope. Nice.", "Three is a good number. I have opinions.", "Middling. Proudly."],
        ["Four. Very square.", "Four corners. Sturdy.", "A number you can sit on.", "Four. One per paw."],
        ["Five. Nearly the big one.", "Five dots. Busy.", "Strong five.", "Ooh. FIVE."],
        ["SIX. I'm so proud of us.", "SIX. The most dots they make.", "SIX. Do not roll again. Ruin nothing.", "A SIX. In this house."],
    ]
    static let yesLines = ["Go on.", "I'm sure. Fairly sure. Sure.", "The lantern flickered. That's a yes.", "Do it. I'll watch.", "Confidently.", "I'd have said yes anyway.", "No notes.", "Yes is a nice one.", "I nodded and everything.", "Approved. Stamped. Paw print.", "Off you go.", "Good news, probably."]
    static let noLines = ["Sorry.", "Firm no. Soft voice.", "The lantern dimmed. That's a no.", "Not today.", "I shook my whole head.", "Don't look at me. I'm only the messenger.", "No. You can have a sit instead.", "Denied. Politely.", "It's for the best. Probably.", "I checked twice.", "Nope. Snack instead.", "A small, clear no."]
    static let pickLines = ["Trust me.", "I didn't even hesitate. I hesitated a bit.", "The others took it well.", "Final answer.", "I'd have picked that. I did.", "Excellent choice. Mine.", "Don't ask the others how they feel.", "Picked fairly. No snacks changed hands.", "Congratulations to the winner.", "That one had a nice shape.", "Done. Go and do it.", "Chosen. No take-backs."]
}

extension Decide.Kind {
    /// A list with only one thing in it: nothing for the snail to vote for.
    var lone: Bool { if case .pick(let o) = self { return o.count < 2 }; return false }
}

/// How many decisions he's made, and what's been asked today.
struct DecideBook: Codable, Equatable {
    var total = 0, day = "", today: [String: Int] = [:]

    static let key = "decideBook"
    /// Tests set this to false so nothing is read from or written to real preferences.
    nonisolated(unsafe) static var keep = true
    static func load() -> DecideBook { keep ? UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(DecideBook.self, from: $0) } ?? DecideBook() : DecideBook() }
    func save() { if Self.keep, let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: Self.key) } }

    static func stamp(_ d: Date, _ c: Calendar = .current) -> String { let x = c.dateComponents([.year, .month, .day], from: d); return "\(x.year ?? 0)-\(x.month ?? 0)-\(x.day ?? 0)" }
    /// Notes one decision. Returns how often this one's been asked today, and how many decisions ever.
    mutating func count(_ what: String, now: Date = Date()) -> (times: Int, total: Int) {
        let d = Self.stamp(now); if d != day { day = d; today = [:] }
        if today.count >= 100, today[what] == nil { today = [:] }
        total += 1; today[what, default: 0] += 1
        return (today[what] ?? 1, total)
    }
}
