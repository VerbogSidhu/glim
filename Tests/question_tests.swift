import Foundation

/// Ask Me Something: enough good questions, none repeated until all are used, and answers remembered. Called from tests.swift.
func questionTests(_ ok: (Bool, String) -> Void) {
    AskBook.keep = false
    let all = Questions.all
    ok(all.count >= 100 && Set(all.map(\.text)).count == all.count, "at least 100 different questions: \(all.count)")
    ok(all.allSatisfy { !$0.a.isEmpty && !$0.b.isEmpty && $0.a != $0.b && !$0.ra.isEmpty && !$0.rb.isEmpty && (-1...1).contains($0.mine) && $0.text.contains("?") }, "every question has two answers and a reaction to each")
    ok(Set(all.flatMap { [$0.ra, $0.rb] }).count == all.count * 2, "no reaction is used twice")
    ok(all.filter { $0.mine >= 0 }.count * 10 >= all.count * 9, "he usually has a preference")
    ok(!all.contains { q in [q.text, q.a, q.b, q.ra, q.rb].contains { $0.contains(":3") || $0.lowercased().contains("nya") } }, "no :3 or nya")
    var g = SeededGenerator(state: 3), book = AskBook()
    let round = (0..<all.count).map { _ in book.next(using: &g).text }
    ok(Set(round).count == all.count, "no question repeats until all are used")
    let again = book.next(using: &g).text
    ok(again != round.last && book.used == [again], "then a new round starts, not with the one just asked")
    let now = Date(timeIntervalSince1970: 1_700_000_000), q = all[0]
    var told = AskBook()
    ok(told.answer(q, 0, now: now) == q.ra && told.recent() == ["Toast or cereal?  Toast"], "keeps your answer")
    ok(told.answer(q, 1, now: now) == "Last time you said toast. I wrote it down. " + q.rb && told.answers.count == 1, "notices a changed mind, keeps the latest")
    ok(told.answer(q, 1, now: now).hasPrefix("Same answer as last time."), "and a steady one")
    ok(told.recall(now + 60).isEmpty, "doesn't bring it up straight away")
    let later = told.recall(now + 3600)
    ok(later.count == 1 && later[0].lowercased().contains("cereal"), "brings it back later: \(later)")
    ok((0..<12).map { told.recall(now + Double($0) * 86400 + 3600)[0] }.contains("You said cereal. I've been thinking about that."), "including in passing")
    ok((0..<8).allSatisfy { d in told.recall(now + Double(d + 1) * 86400)[0] == told.recall(now + Double(d + 1) * 86400 + 5)[0] }, "one line per answer per day")
    var lots = AskBook(); for (i, q) in all.enumerated() { _ = lots.answer(q, i % 2, now: now + Double(i)) }
    ok(lots.recall(now + 10000).count == 6 && lots.recent().count == 12 && lots.recent()[0].hasPrefix(all.last!.text), "only a few come back at once, newest first in the menu")
    for i in 0..<(AskBook.most + 10) { _ = lots.answer(Question("Q\(i)?", "a", "b", "x", "y"), 0, now: now) }
    ok(lots.answers.count == AskBook.most, "keeps a bounded number of answers")
    told.save(); ok(AskBook.load() == AskBook(), "tests don't touch saved answers")
    AskBook.keep = true
}
