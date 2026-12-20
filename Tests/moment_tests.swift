import Foundation

/// Big moments inside songs: notes, memory, bracing, words coming back, hearing cuts and beat switches. Called from tests.swift.
@MainActor func momentTests(_ ok: (Bool, String) -> Void) {
  typealias M = Moments
  Chatter.keep = false; M.forget(); SongTalk.forget()

  // Moves
  ok(M.move(.drop) == .headbang && M.move(.wall) == .headbang && M.move(.scream) == .flinch && M.move(.cut) == .freeze && M.move(.switchUp) == .nod && M.move(.back) == .nod, "each moment has a move")

  // Notes only explain moments he actually heard, in the right part of the song
  ok(M.hint("Jane Remover", "Video", heard: .drop, at: 362, length: 522)?.kind == .scream, "Video's scream, heard about six minutes in")
  ok(M.hint("Jane Remover", "Video", heard: .drop, at: 60, length: 522) == nil, "but not a minute in")
  ok(M.hint("Jane Remover", "Video", heard: .switchUp, at: 362, length: 522) == nil, "a beat switch isn't a scream")
  ok(M.hint("brakence", "Venus Fly Trap", heard: .switchUp, at: 200, length: 295) != nil && M.hint("brakence", "Venus Fly Trap", heard: .switchUp, at: 40, length: 295) == nil, "Venus Fly Trap's beat switch is in the latter half")
  ok(M.hint("brakence", "Preparation Exercise No. 7 (Trembling)", heard: .cut, at: 150, length: 222) != nil, "matches tidied titles")
  ok(M.hint("Jane Remover", "Psychoboost (feat. Danny Brown)", heard: .drop, at: 200, length: 244)?.kind == .wall, "matches titles with features")
  ok(M.hint("The Lanterns", "Video", heard: .drop, at: 362, length: 522) == nil, "other artists' songs with the same name don't count")
  ok(M.hint("Jane Remover", "Video", heard: .drop, at: 362, length: 0) == nil, "no length, no guessing")
  ok(M.fits(.drop, .scream) && M.fits(.drop, .wall) && !M.fits(.cut, .drop) && M.fits(.switchUp, .switchUp), "screams and noise walls are heard as drops")
  let all = M.jane.merging(M.brakence) { a, _ in a }
  ok(all.values.joined().allSatisfy { $0.from >= 0 && $0.to <= 1 && $0.from < $0.to && !$0.lines.isEmpty }, "every note has a sensible place and lines")
  ok(all.values.joined().allSatisfy { $0.kind != .back }, "notes never claim the words coming back")
  ok(all.keys.allSatisfy { SongTalk.plain($0) == $0 }, "note titles are already tidied")
  ok(all.count >= 25, "notes for \(all.count) tracks")

  // Heads-up only for the rough time, once, before it
  ok(M.headsUp("Jane Remover", "Video", at: 344) != nil && M.headsUp("Jane Remover", "Video", at: 300) == nil && M.headsUp("Jane Remover", "Video", at: 355) == nil, "a heads-up shortly before about six minutes")
  ok(M.headsUp("brakence", "Stung", at: 100) == nil, "no heads-up without a rough time")

  // Lines: his own voice
  let lines = M.Kind.allCases.flatMap { k in [nil, SongTalk.Fan.jane, .brakence].flatMap { M.lines(k, fan: $0) } } + M.bracing + M.warning + all.values.joined().flatMap(\.lines)
  ok(!lines.contains { $0.contains(":3") || $0.lowercased().contains("nya") }, "no :3 in moment lines")
  ok(M.Kind.allCases.allSatisfy { M.lines($0, fan: nil).count >= 4 }, "every kind has lines")
  ok(M.lines(.drop, fan: nil).contains("Shaabang!"), "Shaabang!")
  ok(!M.lines(.back, fan: .jane).contains("Jane Remover does NOT do things by halves."), "words coming back isn't a big loud moment")

  // Memory: same moment heard again, different moments kept apart
  let k = M.key("Jane Remover", "Turn Up or Die")
  ok(k == M.key("jane remover", "turn up or die") && k != M.key("Jane Remover", "Fadeoutz"), "one key per song")
  M.learn(k, .drop, at: 80)
  ok(M.marks(k) == [M.Mark(kind: .drop, at: 80, seen: 1)], "remembers a drop")
  M.learn(k, .drop, at: 82)
  ok(M.marks(k).count == 1 && M.marks(k)[0].seen == 2 && abs(M.marks(k)[0].at - 81) < 0.01, "the same drop again moves to the average")
  M.learn(k, .cut, at: 81); M.learn(k, .drop, at: 150)
  ok(M.marks(k).count == 3 && M.marks(k).map(\.at) == M.marks(k).map(\.at).sorted(), "a cut nearby and a later drop are new moments, in order")
  for t in stride(from: 200.0, to: 300, by: 10) { M.learn(k, .switchUp, at: t) }
  ok(M.marks(k).count == 6 && M.marks(k).contains { $0.seen == 2 }, "keeps six a song, and the one heard most")
  M.forget(); for i in 0..<305 { M.learn("song \(i)", .drop, at: 30) }
  ok(M.marks("song 0").isEmpty && M.marks("song 4").isEmpty && !M.marks("song 5").isEmpty && !M.marks("song 304").isEmpty, "forgets the songs played longest ago after 300")

  // Bracing: just before, not after
  M.forget(); M.learn(k, .drop, at: 80)
  ok(M.upcoming(k, at: 79)?.at == 80 && M.upcoming(k, at: 77) == nil && M.upcoming(k, at: 80.5) == nil, "braces in the second and a half before")
  ok(M.upcoming(M.key("Jane Remover", "Fadeoutz"), at: 79) == nil, "nothing to brace for in a song he's never heard")

  // Words coming back after a long stretch
  let lrc = [Lyrics.Line(at: 10, text: "one"), Lyrics.Line(at: 15, text: "two"), Lyrics.Line(at: 20, text: ""), Lyrics.Line(at: 40, text: "three"), Lyrics.Line(at: 44, text: "four"), Lyrics.Line(at: 120, text: "five")]
  ok(M.returns(lrc) == [40, 120], "finds the words coming back after a gap")
  ok(M.returns([Lyrics.Line(at: 2, text: "a"), Lyrics.Line(at: 20, text: "b")]) == [], "not right at the start")
  ok(M.returns([]) == [] && M.returns([Lyrics.Line(at: 50, text: "a")]) == [], "nothing to come back from")

  // Hearing a cut
  ok(M.cut(quick: 0.01, slow: 0.2) && !M.cut(quick: 0.1, slow: 0.2) && !M.cut(quick: 0.001, slow: 0.03), "a cut is a sudden drop out of something properly loud")

  // Hearing a beat switch
  var w = M.SwitchWatch(); var heard = 0
  func run(_ bpm: Double, _ secs: Double, sure: Double = 0.6, from t0: Double) -> Double { var t = t0; while t < t0 + secs { if w.feed(bpm: bpm, sure: sure, dt: 0.1, since: t) { heard += 1 }; t += 0.1 }; return t }
  var t = run(140, 30, from: 0)
  ok(heard == 0 && abs((w.settled ?? 0) - 140) < 1, "settles on a steady tempo")
  t = run(70, 3, from: t); ok(heard == 0, "not after three seconds")
  t = run(70, 2, from: t); ok(heard == 1 && abs((w.settled ?? 0) - 70) < 1, "half time for four seconds is a switch")
  t = run(73, 20, from: t); ok(heard == 1, "small wobbles aren't switches")
  t = run(150, 2, from: t); t = run(72, 2, from: t); t = run(150, 2, from: t); t = run(72, 2, from: t); ok(heard == 1, "flickering guesses aren't switches")
  t = run(150, 10, sure: 0.1, from: t); ok(heard == 1, "nothing while the beat's unclear")
  w.reset(); heard = 0; _ = run(100, 5, from: 0); _ = run(140, 8, from: 5); ok(heard == 0, "nothing in the first twelve seconds of a song")

  // Pace
  var p = M.Pace()
  ok(p.may(at: 10) && !p.may(at: 15) && p.may(at: 22) && p.may(at: 40) && p.may(at: 60) && !p.may(at: 100), "at most four a song, twelve seconds apart")
  ok(M.talkChance(today: 1) > M.talkChance(today: 5) && M.talkChance(today: 5) > M.talkChance(today: 20), "talks less the more of an artist you've had today")

  // Switch
  ok(Feature.songMoments.key == "featureSongMoments" && Feature.songMoments.group == .talking && Feature.songMoments.on, "has its own switch, on to start")
  M.forget(); SongTalk.forget()
}
