import Foundation

/// Help Me Decide: fair answers, clear words, counting and noticing repeats. Called from tests.swift.
struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 { state &+= 0x9E3779B97F4A7C15; var z = state; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
}

func decideTests(_ ok: (Bool, String) -> Void) {
    DecideBook.keep = false
    ok(Decide.options(" pizza, soup\nPizza ,,\n\n noodles ") == ["pizza", "soup", "noodles"], "options split on commas and lines, blanks and repeats dropped")
    ok(Decide.options(" , \n ").isEmpty && Decide.options((0..<80).map { "o\($0)" }.joined(separator: ",")).count == Decide.most, "nothing gives nothing, and a huge list is cut")
    ok(Decide.key(.pick(["b", "A"])) == Decide.key(.pick(["a", "B"])) && Decide.key(.coin) != Decide.key(.die), "the same list is the same question")
    var g = SeededGenerator(state: 7), tally: [String: Int] = [:], edges = 0, snails = 0
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    for kind in [Decide.Kind.coin, .die, .yesNo, .pick(["a", "b", "c"])] {
        for _ in 0..<3000 {
            var book = DecideBook(); let d = Decide.make(kind, book: &book, now: now, using: &g)
            tally[d.answer, default: 0] += 1
            if d.beats.count > 1 { if d.beats.joined().contains(where: { $0.contains("EDGE") }) { edges += 1 }; if d.beats.joined().contains(where: { $0.contains("snail") }) { snails += 1 } }
        }
    }
    ok(Set(tally.keys) == ["Heads.", "Tails.", "1.", "2.", "3.", "4.", "5.", "6.", "Yes.", "No.", "a.", "b.", "c."], "every answer is plain, and all of them turn up")
    ok(["Heads.", "Tails.", "Yes.", "No."].allSatisfy { (1380...1620).contains(tally[$0]!) } && ["1.", "6."].allSatisfy { (420...580).contains(tally[$0]!) } && ["a.", "b.", "c."].allSatisfy { (900...1100).contains(tally[$0]!) }, "answers are fair, surprises or not: \(tally)")
    ok(edges > 30 && edges < 150 && snails > 150 && snails < 450, "the edge and the snail are rare: \(edges), \(snails)")
    var book = DecideBook()
    let first = Decide.make(.coin, book: &book, now: now, using: &g), second = Decide.make(.coin, book: &book, now: now + 60, using: &g)
    ok(!first.remarks.contains { $0.contains("Twice today") } && second.remarks.contains("Twice today. I noticed."), "asking the same thing again today is noticed")
    let next = Decide.make(.coin, book: &book, now: now + 3 * 86400, using: &g)
    ok(!next.remarks.contains { $0.contains("today. I noticed") } && book.total == 3 && book.today["coin"] == 1, "a new day forgets the repeats, not the count")
    while book.total < 9 { _ = book.count("x\(book.total)", now: now) }
    ok(Decide.make(.die, book: &book, now: now, using: &g).remarks.contains("10 decisions. You're welcome."), "every tenth decision gets counted out loud")
    var one = DecideBook(); let single = Decide.make(.pick(["soup"]), book: &one, now: now, using: &g)
    ok(single.answer == "soup." && single.beats.count == 1, "one option is picked without a fuss")
    ok(Decide.short(String(repeating: "a", count: 90)).count <= 40, "long options are cut to fit")
    let words = Decide.headsLines + Decide.tailsLines + Decide.yesLines + Decide.noLines + Decide.pickLines + Decide.dieLines.flatMap { $0 }
    ok(!words.contains { $0.contains(":3") || $0.lowercased().contains("nya") } && Decide.dieLines.count == 6, "no :3 or nya, and a line for every face")
    book.save(); ok(DecideBook.load() == DecideBook(), "tests don't touch the saved decisions")
    DecideBook.keep = true
}
