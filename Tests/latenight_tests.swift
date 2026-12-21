import Foundation

/// Glim's late-night thoughts. Called from tests.swift.
func lateNightTests(_ ok: (Bool, String) -> Void) {
  LateNight.keep = false
  let utc = Calendar.current // the line picker reads the hour in the Mac's own time zone
  func at(_ h: Int) -> Date { utc.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: h))! }
  let all = LateNight.thoughts + LateNight.listening + LateNight.nudges + LateNight.close
  ok(LateNight.isLate(23) && LateNight.isLate(0) && LateNight.isLate(3) && !LateNight.isLate(4) && !LateNight.isLate(22), "late night runs from 11 PM to just before 4 AM")
  ok(all.count >= 100, "a big pool of late-night lines: \(all.count)")
  ok(all.allSatisfy { !$0.contains(":3") && !$0.lowercased().contains("nya") }, "no :3 or nya in the late-night lines")
  ok(Set(all).count == all.count, "no line is written out twice")
  ok(LateNight.line(at: utc.date(from: DateComponents(year: 2026, month: 12, day: 21, hour: 12))!, song: nil, roll: 0) == nil, "no late-night thoughts at noon")
  ok(LateNight.line(at: at(1), song: nil, roll: 0.5) == nil, "and none on most rolls, even late at night")
  // nudges: at most one a night, and only from the nudge pool
  let first = LateNight.line(at: at(1), song: nil, roll: 0.001)
  let second = LateNight.line(at: at(2), song: nil, roll: 0.001)
  ok(first.map { LateNight.nudges.contains($0) } == true, "the first nudge of the night is a gentle one")
  ok(second.map { LateNight.nudges.contains($0) } != true, "no second nudge the same night")
  // music: the song name goes in, and nothing with {song} shows up without a song
  let withSong = (0..<80).compactMap { _ in LateNight.line(at: at(0), song: "Flash Fiction", roll: 0.04) }
  ok(!withSong.isEmpty && withSong.allSatisfy { !$0.contains("{song}") }, "song lines get the song's name filled in")
  ok(withSong.contains { $0.contains("Flash Fiction") }, "some late-night lines mention the song playing")
  let noSong = (0..<80).compactMap { _ in LateNight.line(at: at(0), song: nil, roll: 0.04) }
  ok(noSong.allSatisfy { !$0.contains("{song}") }, "without music, no song lines and no gaps")
  // anti-repeat over a long run of thoughts
  let run = (0..<60).compactMap { _ in LateNight.line(at: at(3), song: nil, roll: 0.1) }
  ok(run.count >= 40 && Set(run).count >= run.count - 2, "he barely repeats himself in a night: \(Set(run).count) different in \(run.count)")
}
