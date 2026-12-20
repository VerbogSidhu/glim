import Foundation

/// His weekly music recap, from songs he heard himself. Called from tests.swift.
func recapTests(_ ok: (Bool, String) -> Void) {
  ListenLog.keep = false
  var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!; let cal = ListenLog.calendar(utc)
  let monday = utc.date(from: DateComponents(year: 2026, month: 12, day: 14, hour: 12))! // a Monday
  let sunday = utc.date(from: DateComponents(year: 2026, month: 12, day: 13))!
  ok(ListenLog.weekStart(monday.addingTimeInterval(5 * 86400), cal) == sunday && ListenLog.weekStart(sunday.addingTimeInterval(60), cal) == sunday && ListenLog.weekStart(sunday.addingTimeInterval(-60), cal) == sunday.addingTimeInterval(-7 * 86400), "weeks start on Sunday: Saturday is the last day")
  ok(ListenLog.weekStart(utc.date(from: DateComponents(year: 2027, month: 1, day: 1, hour: 9))!, cal) == utc.date(from: DateComponents(year: 2026, month: 12, day: 27))!, "a week across New Year still starts on Sunday")
  // what counts as a listen
  ok(ListenLog.counts(30, of: 200) && !ListenLog.counts(12, of: 200) && ListenLog.counts(25, of: 40) && !ListenLog.counts(4, of: 6), "half a minute counts, a skip doesn't, half a short song does")
  var log = ListenLog()
  ok(!log.add("Skipped", "Someone", heard: 5, length: 200, at: monday) && !log.add("", "Nobody", heard: 300, at: monday) && log.plays.isEmpty, "skips and nameless songs aren't written down")
  func play(_ n: String, _ a: String, _ d: Date, _ times: Int = 1, gap: Double = 600) { for i in 0..<times { log.add(n, a, heard: 180, length: 200, at: d.addingTimeInterval(Double(i) * gap)) } }
  // last week: a few songs, to compare against and to know who's new
  let lastMon = monday.addingTimeInterval(-7 * 86400)
  play("Old Song", "Jane Remover", lastMon, 4); play("Older Song", "brakence", lastMon.addingTimeInterval(86400), 4)
  // this week
  play("Flash Fiction", "Jane Remover", monday, 9); play("flash fiction", "jane remover", monday.addingTimeInterval(86400), 3) // same song, different spelling
  play("Venturing", "Jane Remover", monday.addingTimeInterval(2 * 86400), 2); play("Rose Water", "brakence", monday.addingTimeInterval(2 * 86400 + 3600), 5)
  play("New Thing", "Someone New", monday.addingTimeInterval(3 * 86400), 1)
  let night = utc.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 2))!; play("Late One", "brakence", night, 6, gap: 300)
  let r = log.week(of: monday.addingTimeInterval(4 * 86400), cal)
  ok(r.plays == 26 && r.lastWeek == 8, "counts this week and last week separately: \(r.plays), \(r.lastWeek)")
  ok(r.minutes == 26 * 3, "adds up minutes heard: \(r.minutes)")
  ok(r.topArtist?.name == "Jane Remover" && r.topArtist?.plays == 14 && r.kinds == 3, "top artist, whatever the capitals: \(String(describing: r.topArtist))")
  ok(r.topTrack?.name == "Flash Fiction" && r.topTrack?.plays == 12 && r.topTrack?.by == "Jane Remover", "top song, spelled as first heard")
  ok(r.newArtists == ["Someone New"], "only artists he'd never heard are new: \(r.newArtists)")
  ok(r.lateNight == 6 && r.busiest?.day == "Monday" && r.busiest?.plays == 9, "late nights and the busiest day: \(r.lateNight), \(String(describing: r.busiest))")
  let said = r.remarks("Glim")
  ok(said.count >= 5 && said.contains { $0.contains("Jane Remover") } && said.contains { $0.contains("Flash Fiction") } && said.contains { $0.contains("Someone New") }, "remarks on the top artist, song and the new one")
  ok(said == log.week(of: monday.addingTimeInterval(5 * 86400), cal).remarks("Glim"), "same week, same remarks")
  ok(said.contains { $0.contains("more than last week") }, "notices it was a bigger week")
  ok(r.spoken() == "This week: 26 songs, mostly Jane Remover. \"Flash Fiction\" 12 times.", "the short version: \(r.spoken())")
  // an empty week, and the voice
  let empty = log.week(of: monday.addingTimeInterval(21 * 86400), cal)
  ok(empty.plays == 0 && empty.remarks().count == 1 && empty.spoken() == empty.remarks()[0], "nothing to say but nothing")
  var every: [String] = []
  for w in 0..<40 { let d = monday.addingTimeInterval(Double(w) * 7 * 86400); var l = log; l.plays = l.plays.map { var p = $0; p.at += Double(w) * 7 * 86400; return p }; every += l.week(of: d, cal).remarks() + [l.week(of: d, cal).lastWeekAloud()] }
  ok(!every.contains { $0.contains(":3") || $0.lowercased().contains("nya") || $0.contains("!!") }, "his old voice: no :3 anywhere in the recap")
  // telling you about last week, once
  let nextMon = monday.addingTimeInterval(7 * 86400 + 3600)
  ok(log.due(monday, cal)?.start == ListenLog.weekStart(lastMon, cal), "a new week: last week is due")
  if let d = log.due(nextMon, cal) { ok(d.plays == 26 && d.lastWeekAloud().hasPrefix("Last week: 26 songs, mostly Jane Remover."), "tells you about the week that just ended"); log.told = d.start.timeIntervalSince1970 }
  else { ok(false, "tells you about the week that just ended") }
  ok(log.due(nextMon, cal) == nil, "only once")
  var thin = ListenLog(); for i in 0..<3 { thin.add("A", "B", heard: 60, at: lastMon.addingTimeInterval(Double(i) * 100)) }
  ok(thin.due(monday, cal) == nil, "a near-empty week isn't worth bringing up")
  // old weeks fall off, and it round trips
  var old = ListenLog(); old.add("Ancient", "X", heard: 60, at: monday.addingTimeInterval(-40 * 86400)); old.add("Now", "Y", heard: 60, at: monday)
  ok(old.plays.map(\.name) == ["Now"], "forgets anything over five weeks old")
  let back = try? JSONDecoder().decode(ListenLog.self, from: JSONEncoder().encode(log)); ok(back == log, "save round trip")
  ok(Feature.weeklyRecap.group == .talking && Feature.weeklyRecap.key == "featureWeeklyRecap" && Feature.weeklyRecap.on, "has a switch under Things Glim Does, on by default")
}
