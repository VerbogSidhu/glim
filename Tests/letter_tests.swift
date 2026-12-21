import Foundation

/// His weekly letters, from the recap. Called from tests.swift.
func letterTests(_ ok: (Bool, String) -> Void) {
  ListenLog.keep = false; Letters.keep = false
  var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!; let cal = ListenLog.calendar(utc)
  let monday = utc.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 12))!
  let sunday = utc.date(from: DateComponents(year: 2026, month: 12, day: 13))!
  // last week is the Sunday before this one, so its songs sit a week back from the Monday we test on
  let lastSunday = sunday.addingTimeInterval(-7 * 86400)
  var log = ListenLog()
  func play(_ n: String, _ a: String, _ d: Date, _ times: Int) { for i in 0..<times { log.add(n, a, heard: 180, length: 200, at: d.addingTimeInterval(Double(i) * 600)) } }
  play("Flash Fiction", "Jane Remover", lastSunday.addingTimeInterval(86400), 9); play("Rose Water", "brakence", lastSunday.addingTimeInterval(3 * 86400), 3)
  // Monday of the next week: last week is due, once.
  var lts = Letters()
  let d1 = Letters.due(log, lts, monday, cal)
  ok(d1?.start == lastSunday && d1?.plays == 12, "last week is due on Monday: \(String(describing: d1?.plays))")
  let l1 = Letters.write(d1!, name: "Glim")
  lts.add(l1)
  ok(Letters.due(log, lts, monday, cal) == nil, "a week gets one letter, not two")
  ok(Letters.write(d1!, name: "Glim") == l1, "same week, same letter")
  ok(l1.text.contains("12 songs") && l1.text.contains("Jane Remover"), "the letter is about what he heard")
  ok(!l1.text.contains(":3") && !l1.text.lowercased().contains("nya") && !l1.text.contains("Last.fm"), "no :3 and no Last.fm in his letters")
  ok(l1.text.hasSuffix("Yours, Glim"), "signed off")
  // A week with no songs gets no letter, and an older week with songs that never got one is caught up on.
  let later = utc.date(from: DateComponents(year: 2027, month: 1, day: 4, hour: 12))!
  ok(Letters.due(log, lts, later, cal) == nil, "two quiet weeks on: nothing is due")
  let twoWeeks = utc.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 12))!
  ok(Letters.due(log, Letters(), twoWeeks, cal)?.start == lastSunday, "a letter missed the week after is still due")
  // the list keeps newest first and a year deep
  var many = Letters()
  for w in 0..<60 { many.add(Letter(weekStart: sunday.timeIntervalSince1970 - Double(w) * 7 * 86400, text: "w\(w)")) }
  ok(many.all.count == Letters.most && many.newest.first?.text == "w0" && many.newest.last?.text == "w\(Letters.most - 1)", "newest first, the oldest fall off")
  // a quiet week and a one-song week still read fine
  ok(Letters.write(Recap(start: sunday, these: [ListenLog.Play(name: "One", artist: "Someone", at: sunday.timeIntervalSince1970, secs: 180)], cal: cal), name: "Glim").text.contains("1 song"), "one song is one song")
  ok(["Dear you,", "Hello, you.", "To you, from the desk:"].contains { l1.text.hasPrefix($0) }, "opens with a greeting")
}
