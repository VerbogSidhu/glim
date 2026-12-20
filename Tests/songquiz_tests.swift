import Foundation

/// Name That Song's rules: which songs, which wrong answers, which clues, and that no clue gives the answer away. Called from tests.swift.
@MainActor func songQuizTests(_ ok: (Bool, String) -> Void) {
  typealias Q = SongQuiz
  struct Seeded: RandomNumberGenerator { var x: UInt64; mutating func next() -> UInt64 { x &+= 0x9E3779B97F4A7C15; var z = x; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }
  var g = Seeded(x: 7)

  // His song memory: one entry per song, however it was spelt, with the album he heard it on.
  var h = Heart()
  for (k, n, album) in [("Fling\tJane Remover", 9, "Revengeseekerz"), ("fling\tJane Remover", 2, ""), ("JRJRJR\tJane Remover", 14, "Revengeseekerz"), ("Lips\tJane Remover", 3, "Census Designated"),
                        ("Census Designated\tJane Remover", 4, "Census Designated"), ("5g\tbrakence", 6, "hypochondriac"), ("caffeine\tbrakence", 1, ""), ("Venus Flytrap\tThe Lanterns", 2, "Venus Flytrap - Single"),
                        ("Dream Sequence\tJane Remover", 5, ""), ("teeth\tbrakence", 7, "hypochondriac")] {
    h.songs[k] = n; if !album.isEmpty { h.albums[k] = album }
  }
  let shelf = Q.shelf(h)
  ok(shelf.count == 9 && shelf.first?.name == "JRJRJR", "one entry per song, most played first (\(shelf.count))")
  ok(shelf.first { $0.name.lowercased() == "fling" }.map { $0.plays == 11 && $0.album == "Revengeseekerz" && $0.name == "Fling" } == true, "two spellings of one song add up and keep the album")
  ok(Q.round(Array(shelf.prefix(2)), asked: [], using: &g) == nil && Q.enough >= Q.choices, "no game with fewer songs than choices")

  // Eight rounds: never the same song twice, always three different titles, the answer always among them.
  var asked: Set<String> = [], fine = true, sameArtist = 0, rounds = 0
  for _ in 0..<Q.rounds {
    guard let r = Q.round(shelf, asked: asked, using: &g) else { fine = false; break }
    fine = fine && !asked.contains(Q.key(r.answer)) && r.choices.contains(r.answer) && Set(r.choices.map { SongTalk.plain($0.name) }).count == Q.choices
    asked.insert(Q.key(r.answer))
  }
  ok(fine && asked.count == Q.rounds, "eight rounds, no repeats, three different choices each time")
  for _ in 0..<300 { if let r = Q.round(shelf, asked: [], using: &g) { rounds += 1; if r.choices.filter({ $0.artist == r.answer.artist }).count == Q.choices { sameArtist += 1 } } }
  ok(rounds == 300 && sameArtist > 120 && sameArtist < 290, "wrong answers are usually by the same artist, not always (\(sameArtist)/300)")
  var picked: [String: Int] = [:]; for _ in 0..<600 { if let r = Q.round(shelf, asked: [], using: &g) { picked[r.answer.name, default: 0] += 1 } }
  ok((picked["JRJRJR"] ?? 0) > (picked["caffeine"] ?? 0) && (picked["caffeine"] ?? 0) > 0, "favourites come up more, but everything gets a turn")

  // Clues.
  let fling = shelf.first { $0.name == "Fling" }!, lips = shelf.first { $0.name == "Lips" }!, five = shelf.first { $0.name == "5g" }!, venus = shelf.first { $0.name == "Venus Flytrap" }!
  ok(Q.year(fling) == 2025 && Q.year(lips) == 2023 && Q.year(five) == 2022 && Q.year(Q.Tune(name: "x", artist: "Someone Else", album: "Frailty", plays: 1)) == nil, "knows the year for his favourite artists' albums, not someone else's")
  ok(Q.albumClues(venus).isEmpty && Q.albumClues(Q.Tune(name: "Census Designated", artist: "Jane Remover", album: "Census Designated", plays: 1)).allSatisfy { $0.kind != .album }, "no album clue when the album is just the song's own name")
  ok(Q.redact("Fling. Starts as static, then goes soft.", ["Fling"]) == "Starts as static, then goes soft." && Q.redact("Lips! The noisy one. Lips again.", ["Lips"]) == nil, "takes the title off the front of a fact, and drops facts that still say it")
  ok(Q.redact("Whoever, whatever.", ["Lips"]) == "Whoever, whatever." && Q.redact("Short.", []) == nil, "leaves unrelated facts alone")
  ok(Q.redact("Big riffs. Stuttering noise. *flings self gently*", ["Fling"]) == nil, "a fact that says the title with a bit on the end still gives it away")
  var leaks: [String] = [], planned = true
  for _ in 0..<200 {
    guard let r = Q.round(shelf, asked: [], using: &g) else { continue }
    for c in r.pool where c.kind != .letters {
      let low = " " + c.text.lowercased() + " "
      for t in r.choices { let p = SongTalk.plain(t.name); if let rg = low.range(of: p), !(low[..<rg.lowerBound].last?.isLetter ?? false), !(low[rg.upperBound...].first?.isLetter ?? false) { leaks.append(c.text) } }
    }
    planned = planned && r.clues.count == Q.choices
  }
  ok(planned, "three clues planned every round")
  ok(leaks.isEmpty, "no clue names any of the songs on offer: \(leaks.prefix(3))")
  let pool = Q.clues(fling, among: [fling, lips, five], shelf: shelf)
  ok(pool.contains { $0.kind == .artist } && pool.contains { $0.kind == .year } && pool.contains { $0.kind == .album } && pool.contains { $0.kind == .fact }, "Fling gets artist, year, album and a track fact")
  let plan = Q.plan(pool)
  ok(plan.count == 3 && plan[0].kind == .plays && plan[2].kind == .fact && !plan.contains { $0.kind == .letters }, "weakest clue first, strongest last, no first-letter clue when there's plenty")
  let bare = Q.Tune(name: "Venus Flytrap", artist: "The Lanterns", album: "", plays: 2)
  ok(Q.plan(Q.clues(bare, among: [bare, fling, lips], shelf: shelf)).last?.kind == .letters, "the first letter only when there's little else to go on")

  // A lyric line turning up from LRCLIB.
  let lines = ["fling fling fling", "I'm a little paper lantern now", "short", "Jane Remover in the house tonight", "the wall of sound is falling down on me", "lips and lips and lips", "I'm a little paper lantern now"]
  let line = Q.lyric(lines, fling, among: [fling, lips, five], using: &g)
  ok(line.map { $0.kind == .lyric && !$0.text.lowercased().contains("fling") && !$0.text.lowercased().contains("lips") && !$0.text.lowercased().contains("jane remover") } == true, "quotes a lyric that doesn't say the title, another choice or the artist: \(line?.text ?? "none")")
  ok(Q.lyric(["fling", "fling fling"], fling, among: [fling], using: &g) == nil, "no lyric clue if every line gives it away")
  if let r = Q.round(shelf, asked: [], using: &g), let l = Q.lyric(lines, r.answer, among: r.choices, using: &g) {
    let one = Q.adding([l], to: r, shown: 1).clues, three = Q.adding([l], to: r, shown: 3).clues
    ok(one.first == r.clues.first && one.contains(l) && one.count == 3, "a late lyric joins the clues still to come, the shown one stays")
    ok(three == r.clues, "too late once all three are out")
  }
  let found = Q.adding(Q.albumClues(Q.Tune(name: "caffeine", artist: "brakence", album: "hypochondriac", plays: 1)), to: Q.Round(answer: Q.Tune(name: "caffeine", artist: "brakence", album: "", plays: 1), choices: [], pool: [Q.Clue(kind: .plays, text: "p"), Q.Clue(kind: .letters, text: "l")], clues: [Q.Clue(kind: .plays, text: "p"), Q.Clue(kind: .letters, text: "l")]), shown: 1)
  ok(found.clues.count == 3 && found.clues.contains { $0.kind == .year } && found.pool.contains { $0.kind == .album }, "an album found on LRCLIB adds the album and year clues")

  // Scoring, text and voice.
  ok(Q.points(shown: 1) == 3 && Q.points(shown: 2) == 2 && Q.points(shown: 3) == 1 && Q.best == 24, "three points on the first clue, one on the last")
  ok(GameKind.nameThatSong.arcadePay(0) == 0 && GameKind.nameThatSong.arcadePay(24) == 48 && GameKind.nameThatSong.arcadeGoal?.score ?? 99 <= Q.best, "pays like the other games, goal is reachable")
  ok(Q.fold("Café & Ghostholding ♡ “Hi”") == "CAFE + GHOSTHOLDING <3 'HI'" && Q.fold("ñ…") == "N...", "folds text to what the pixel font can draw")
  let w = Q.wrap("Starts as static, then goes soft. Like an old telly warming up, slowly, very slowly indeed.", lines: 3)
  ok(w.count == 3 && w.allSatisfy { $0.count <= Q.width } && w[2].hasSuffix(".."), "wraps clues to the card and marks a cut")
  ok(Q.trim("woodside gardens 16 december 2012", 18).count == 18 && Q.trim("Lips", 18) == "LIPS", "long titles are cut to fit their button")
  let said = Q.hello + Q.quick + Q.right + Q.wrong + Q.late + Q.hint + (0...Q.best).flatMap { s in (0...Q.rounds).map { Q.verdict(s, right: $0) } }
  ok(said.allSatisfy { Q.fold($0).count <= 27 }, "every line fits his game bubble: \(said.filter { Q.fold($0).count > 27 }.prefix(2))")
  ok(!said.contains { $0.contains(":3") } && Q.empty.allSatisfy { Q.fold($0).count <= Q.width }, "his own voice, no :3")

  // Albums ride along in the save; older saves without them still load.
  let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), p = PetStore(folder: dir); p.s.form = .wick
  _ = p.heard("Lips", "Jane Remover", album: "Census Designated"); _ = p.heard("Lips", "Jane Remover")
  ok(p.s.heart.songs["Lips\tJane Remover"] == 2 && p.s.heart.albums["Lips\tJane Remover"] == "Census Designated", "remembers the album a song was on")
  let back = Save.read(try! JSONEncoder().encode(p.s)); var old = PetStore.freshEgg(); old.heart.songs = ["a\tb": 1]
  ok(back?.heart.albums["Lips\tJane Remover"] == "Census Designated" && Save.read(try! JSONEncoder().encode(old))?.heart.albums.isEmpty == true, "albums save and load, and saves without any are fine")
}
