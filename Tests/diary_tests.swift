import Foundation

/// Glim's diary (Diary.swift). Called from tests.swift.
func diaryTests(_ ok: (Bool, String) -> Void) {
  Diary.keep = false; ListenLog.keep = false; Feature.keep = false
  var utc = Calendar(identifier: .gregorian); utc.timeZone = TimeZone(identifier: "UTC")!
  let noon = utc.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 12))!

  var d = Diary()
  d.write("I ate toast.", at: noon, utc); d.write("I ate toast.", at: noon, utc)
  ok(d.days.count == 1 && d.days[0].lines == ["I ate toast."], "the same thing twice in a row is only written down once")
  d.write("Had a nap.", at: noon.addingTimeInterval(3600), utc)
  ok(d.day("2026-12-21")?.lines == ["I ate toast.", "Had a nap."], "things are kept in the order they happen")
  ok(Diary.stamp(utc.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 23))!, utc) == "2026-12-31", "a day is the calendar day it happened on")
  ok(Diary.date("2026-12-21", utc).map { Diary.stamp($0, utc) } == "2026-12-21", "a day name turns back into the same day")

  // sixty days, then the oldest fall off
  var long = Diary()
  for i in 0..<70 { long.write("Day \(i).", at: noon.addingTimeInterval(Double(i) * 86400), utc) }
  ok(long.days.count == Diary.keepDays && long.days.last?.lines == ["Day 69."] && long.days.first?.lines == ["Day 10."], "sixty days are kept and the oldest go")

  // a busy day keeps its latest things
  var busy = Diary()
  for i in 0..<(Diary.perDay + 5) { busy.write("Thing \(i).", at: noon, utc) }
  ok(busy.days[0].lines.count == Diary.perDay && busy.days[0].lines.last == "Thing \(Diary.perDay + 4).", "a busy day keeps its latest things")

  // songs come from his own listening log, on the right day
  var log = ListenLog()
  log.add("Flash Fiction", "Jane Remover", heard: 180, length: 200, at: noon)
  log.add("Old Song", "", heard: 180, length: 200, at: noon.addingTimeInterval(-2 * 86400))
  log.add("Flash Fiction", "Jane Remover", heard: 180, length: 200, at: noon.addingTimeInterval(600))
  let songs = Diary.songs(on: "2026-12-21", in: log, utc)
  ok(songs == ["Flash Fiction by Jane Remover", "Flash Fiction by Jane Remover"], "songs are read from his listening log for that day only")
  ok(Diary.songs(on: "2026-12-19", in: log, utc) == ["Old Song"], "a song with no artist is just its name")

  // entries: same day, same words; no :3 anywhere; a quiet day still gets a line
  let day = d.day("2026-12-21")!
  let e = Diary.entry(day, songs: songs)
  ok(e == Diary.entry(day, songs: songs), "the same day always reads the same")
  ok(e.contains("I ate toast.") && e.contains("Had a nap.") && e.contains("Flash Fiction"), "an entry has the things that happened and the songs")
  ok(!Diary.entry(Diary.Day(day: "2026-12-22"), songs: []).isEmpty, "a quiet day still gets an entry")
  let all = [Diary.entry(day, songs: songs), Diary.entry(long.days[0], songs: []), Diary.entry(busy.days[0], songs: ["A", "A", "B"]), Diary.entry(Diary.Day(day: "2026-12-23"), songs: ["Only one"])]
  ok(all.allSatisfy { !$0.contains(":3") && !$0.contains("nya") }, "diary entries never use the :3 face")
  ok(Diary.entry(busy.days[0], songs: []).components(separatedBy: "Thing").count - 1 <= 9, "a busy day shows eight things at most")

  // the switch: nothing is written while he isn't keeping a diary
  Feature.diary.on = false
  let before = Diary.load()
  Diary.add("Should not be written.")
  ok(Diary.load() == before, "turning the diary switch off stops it writing")
  Feature.diary.on = true
}
