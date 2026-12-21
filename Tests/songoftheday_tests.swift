import Foundation

/// Glim's song of the day, from songs he's heard. Called from tests.swift.
func songOfDayTests(_ ok: (Bool, String) -> Void) {
  SongOfTheDay.keep = false
  var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!
  let base = utc.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 12))!
  var log = ListenLog()
  func play(_ n: String, _ a: String, _ d: Date, _ times: Int) { for i in 0..<times { log.add(n, a, heard: 180, length: 200, at: d.addingTimeInterval(Double(i) * 600)) } }
  func morning(_ day: Int, hour: Int = 9) -> Date { utc.date(from: DateComponents(year: 2026, month: 12, day: 19 + day, hour: hour))! }
  play("Twice Removed", "Jane Remover", base, 2)
  play("One Off", "Someone", base, 1)           // heard once: not a pick
  play("Rose Water", "brakence", base, 3)
  // nothing before morning, and only one pick a day
  var s = SongOfTheDay()
  ok(!s.pickIfNeeded(log, now: morning(0, hour: 4), utc) && s.history.isEmpty, "no pick before six in the morning")
  ok(s.pickIfNeeded(log, now: morning(0), utc) && s.history.count == 1, "a pick once it's morning")
  ok(!s.pickIfNeeded(log, now: morning(0, hour: 15), utc) && s.history.count == 1, "only one pick a day")
  let p = s.today(morning(0), utc)
  ok(p != nil && p!.day == "2026-12-19" && p!.name != "One Off", "today's pick is a song he's heard properly: \(String(describing: p?.name))")
  ok(p.map { !$0.reason.isEmpty && !$0.reason.contains(":3") } ?? false, "the reason is there, with no :3")
  // a Jane Remover track he's had before gets a line about that track
  var jane = SongOfTheDay(), only = ListenLog()
  only.add("Twice Removed", "Jane Remover", heard: 180, length: 200, at: base); only.add("Twice Removed", "Jane Remover", heard: 180, length: 200, at: base.addingTimeInterval(600))
  let j = jane.pickIfNeeded(only, now: morning(0), utc) ? jane.today(morning(0), utc) : nil
  ok(j.map { SongTalk.janeSongs["twice removed"]?.contains($0.reason) ?? false } ?? false, "a Jane Remover track gets its own line: \(j?.reason ?? "none")")
  // a song picked lately waits, and a single play never gets picked
  var week = SongOfTheDay(), picks: [String] = []
  for d in 0..<6 { if week.pickIfNeeded(log, now: morning(d), utc), let t = week.today(morning(d), utc) { picks.append(t.name) } }
  ok(picks.count == 6 && picks[0] != picks[1] && !picks.contains("One Off"), "six mornings in a row: never a single play, and the first two days differ (with only two songs eligible, repeats after that are expected): \(picks)")
  // pick again from the menu replaces today's, and keeps one entry for the day
  let again = week.pickNow(log, now: morning(5), utc)
  ok(again != nil && week.history.filter { $0.day == "2026-12-24" }.count == 1, "pick another replaces today's entry")
  ok(SongOfTheDay.dayKey(morning(0), utc) == "2026-12-19", "day keys are plain dates")
}
