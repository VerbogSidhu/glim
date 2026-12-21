import Foundation

/// The lantern fortunes: one a day, no repeats until they've all been read, nothing with a :3 in it. Called from tests.swift.
func fortuneTests(_ ok: (Bool, String) -> Void) {
  FortuneBook.keep = false
  var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!
  let morning = utc.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 8))!, evening = utc.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 23))!
  let tomorrow = utc.date(from: DateComponents(year: 2026, month: 12, day: 22, hour: 1))!
  ok(FortuneBook.day(morning, utc) == 20261221 && FortuneBook.date(20261221, utc) == utc.date(from: DateComponents(year: 2026, month: 12, day: 21)), "days are numbers that survive a round trip")
  ok(FortuneBook.pool.count >= 50 && Set(FortuneBook.pool).count == FortuneBook.pool.count, "a big pool, and no line twice: \(FortuneBook.pool.count)")
  ok(FortuneBook.pool.allSatisfy { !$0.contains(":3") && !$0.lowercased().contains("nya") && $0.count <= 200 }, "no :3 or nya, and every fortune fits a bubble")
  ok(FortuneBook.pool.allSatisfy { !$0.lowercased().contains("last.fm") && !$0.lowercased().contains("quest") }, "no Last.fm and no quests")
  ok(FortuneBook.openers.allSatisfy { !$0.contains(":3") }, "the openers have no :3 either")
  // one a day
  var book = FortuneBook()
  let first = book.read(morning, utc)
  ok(first != nil && book.readToday(evening, utc) && book.read(evening, utc) == nil, "one fortune a day: the second ask the same day gets nothing")
  ok(book.log.count == 1 && book.log[0].text == first, "the log has today's fortune")
  let second = book.read(tomorrow, utc)
  ok(second != nil && book.log.count == 2 && book.log[0].day == 20261222 && book.log[1].day == 20261221, "the next day gives another, newest first")
  // anti-repeat: with a small pool, no repeats until it's used up
  let small = ["a", "b", "c", "d"]
  var seen: [String] = []
  for _ in 0..<4 { seen.append(FortuneBook.pick(avoiding: seen, from: small)) }
  ok(Set(seen).count == 4, "a small pool gives every line once before any repeat: \(seen)")
  // once they're all read, the oldest come back, but never the last few
  let back = FortuneBook.pick(avoiding: small, from: small)
  ok(small.contains(back), "after a full round it comes back round")
  let big = (1...30).map { "line \($0)" }
  let lately = Array(big.prefix(FortuneBook.recent)), again = FortuneBook.pick(avoiding: big, from: big, roll: { $0 - 1 })
  ok(!lately.contains(again), "after a full round, none of the last \(FortuneBook.recent) come back: \(again)")
  // the log keeps the newest
  var long = FortuneBook()
  for i in 0..<(FortuneBook.most + 5) { let d = morning.addingTimeInterval(Double(i) * 86400); long.read(d, utc, roll: { _ in 0 }) }
  ok(long.log.count == FortuneBook.most && long.log[0].day == FortuneBook.day(morning.addingTimeInterval(Double(FortuneBook.most + 4) * 86400), utc), "the log keeps the newest \(FortuneBook.most)")
  // saving and loading
  FortuneBook.keep = true
  let ud = UserDefaults(suiteName: "glim.fortune.tests.\(UUID().uuidString)")!
  book.save(ud)
  ok(FortuneBook.load(ud) == book, "the log survives a save and a load")
  ok(FortuneBook.load(UserDefaults(suiteName: "glim.fortune.empty.\(UUID().uuidString)")!).log.isEmpty, "nothing saved means an empty log")
  FortuneBook.keep = false
  Feature.fortunes.on = false; ok(!Feature.fortunes.on && Feature.dreams.on, "the fortunes switch turns off on its own")
  Feature.turnAllOn()
}
