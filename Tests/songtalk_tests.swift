import Foundation

/// What Glim says when a song comes on. Called from tests.swift.
@MainActor func songTalkTests(_ ok: (Bool, String) -> Void) {
  typealias S = SongTalk
  Chatter.keep = false; S.forget()
  ok(S.fan("Jane Remover") == .jane && S.fan("dltzk") == .jane && S.fan("brakence") == .brakence && S.fan("Brakence, Somebody") == .brakence && S.fan("The Lanterns") == nil, "knows who his favourite artists are")
  ok(S.plain("Psychoboost (feat. Danny Brown)") == "psychoboost" && S.plain("Preparation Exercise No. 7 (Trembling)") == "preparation exercise no. 7" && S.plain("death rolL") == "death roll", "tidies song titles before matching")

  // A whole evening of one artist: no line repeats until he's used them all.
  for (fan, song, album) in [(S.Fan.jane, "JRJRJR", "Revengeseekerz"), (.brakence, "5g", "hypochondriac")] {
    S.forget(); var got: [String] = []
    let first = S.announce(fan, song: song, album: album, today: 1, ever: 1, hour: 15)
    ok(first.lines.count >= 30, "\(fan) has \(first.lines.count) everyday lines")
    ok(!first.special.isEmpty, "\(fan) has lines for \(song) and \(album)")
    ok(S.pick(first.lines, first: first.special).map { first.special.contains($0) } == true, "a line about this exact song or album comes first")
    for n in 1...40 { let a = S.announce(fan, song: "Some Song", album: "", today: n, ever: n, hour: 15); if let l = S.pick(a.lines, first: a.special) { got.append(l) } }
    ok(Set(got).count == got.count, "\(fan): 40 songs in a row without repeating a line")
  }
  // Once everything's been said, he goes back to the line he said longest ago.
  S.forget(); for l in ["a", "b", "c"] { _ = S.pick([l]) }; ok(S.pick(["a", "b", "c"]) == "a" && S.pick(["a", "b", "c"]) == "b", "oldest line first once all are used")

  ok(S.chance(today: 1) > 0.9 && S.chance(today: 5) < S.chance(today: 2) && S.chance(today: 20) <= 0.25, "comments less the more of one artist you've had today")
  ok(S.rainChance(today: 1) == 0.4 && S.rainChance(today: 10) < 0.2 && S.rainChance(today: 100) >= 0.08, "the rain cloud gets rarer, but never vanishes")

  var all = S.janeLines + S.brakenceLines + S.general + S.rain + S.skipped + S.finished + S.drops + S.again
  for d in [S.janeSongs, S.janeAlbums, S.brakenceSongs, S.brakenceAlbums] { all += d.values.flatMap { $0 } }
  all += S.idle(.jane, song: "Lips") + S.idle(.brakence, song: "Argyle") + S.announce(.jane, song: "", album: "", today: 9, ever: 60, hour: 1).lines + S.announce(.brakence, song: "", album: "", today: 9, ever: 60, hour: 1).lines
  ok(all.allSatisfy { !$0.isEmpty && $0.count <= 92 }, "every line fits a speech bubble: \(all.filter { $0.count > 92 }.prefix(2))")
  ok(!all.contains { $0.contains(":3") }, "song lines are in his own voice, no :3")
  ok(S.janeSongs.keys.allSatisfy { S.plain($0) == $0 } && S.brakenceSongs.keys.allSatisfy { S.plain($0) == $0 }, "every song key can actually match")
  var s = Save(); s.form = .flicker
  ok(Chatter.music("Lips", "Jane Remover", "Alternative", s).contains { S.idle(.jane, song: "Lips").contains($0) }, "his everyday chatter knows Jane Remover too")
  S.forget()
}
