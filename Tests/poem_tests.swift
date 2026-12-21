import Foundation

/// The song poems: shape, voice, which pool they come from, and how often they turn up. Called from tests.swift.
func poemTests(_ ok: (Bool, String) -> Void) {
  PoemBook.keep = false
  let all = Poems.everything
  ok(all.allSatisfy { $0.split(separator: "\n", omittingEmptySubsequences: false).count == 3 && !$0.contains("\n\n") }, "every poem is three lines, none empty")
  ok(!all.contains { $0.contains(":3") || $0.lowercased().contains("nya") }, "no :3 or nya in any poem")
  ok(Poems.generic.count >= 30 && Poems.jane.count >= 10 && Poems.brakence.count >= 8 && Poems.tracks.count >= 20, "enough poems in each pool: \(Poems.generic.count), \(Poems.jane.count), \(Poems.brakence.count), \(Poems.tracks.count) tracks")
  ok(Set(all).count == all.count, "no poem is written twice")
  ok(Poems.tracks.allSatisfy { !$0.key.isEmpty && $0.key == $0.key.lowercased() && !$0.poems.isEmpty }, "track keys are lower case, one pool each")
  // which pool
  ok(Poems.choose(name: "Flash in the Pan", artist: "Jane Remover").hasPrefix("A flash in the pan"), "a track of its own gets its own poem")
  ok(Poems.choose(name: "Marrow", artist: "brakence").hasPrefix("Marrow, the deep bit"), "brakence's Marrow gets its poem")
  ok(Poems.choose(name: "Nothing Like This", artist: "Someone Else").isEmpty == false && Poems.generic.contains(Poems.choose(name: "Nothing Like This", artist: "Someone Else")), "other artists get the general pool")
  let janeish = Set(Poems.jane + Poems.tracks.filter { ["revengeseekerz", "crystallized"].contains($0.key) }.flatMap(\.poems))
  ok((0..<60).allSatisfy { _ in janeish.contains(Poems.choose(name: "Untitled Glitch", artist: "Jane Remover")) || Poems.generic.contains(Poems.choose(name: "Untitled Glitch", artist: "Jane Remover")) }, "Jane Remover gets Jane's pool or the general one")
  // no repeats while there are others to choose from
  let only = Poems.generic[7]
  ok(Poems.choose(name: "Anything", artist: "Someone", avoid: Set(Poems.generic.filter { $0 != only })) == only, "skips poems he's already written, while others are left")
  ok(Poems.choose(name: "Anything", artist: "Someone", avoid: Set(Poems.generic)) != "", "still writes one when every poem was used")
  // the chance, and the gap between poems
  var book = PoemBook()
  ok(book.maybe(name: "", artist: "Nobody", now: 1_000_000, roll: { 0 }) == nil, "no poem for a song with no name")
  ok(book.maybe(name: "Song", artist: "Artist", now: 1_000_000, roll: { 0.99 }) == nil && book.poems.isEmpty, "most songs get no poem")
  let first = book.maybe(name: "Song", artist: "Artist", now: 1_000_000, roll: { 0 })
  ok(first != nil && book.poems.count == 1 && first?.song == "Song", "a lucky roll writes one and keeps it")
  ok(book.maybe(name: "Song", artist: "Artist", now: 1_000_000 + 60, roll: { 0 }) == nil, "no second poem straight after")
  ok(book.maybe(name: "Song", artist: "Artist", now: 1_000_000 + PoemBook.gap + 1, roll: { 0 }) != nil, "a poem again once the gap has passed")
  // the book keeps the last few and is kept in a save
  for i in 0..<(PoemBook.most + 5) { _ = book.write(name: "Song \(i)", artist: "Artist", now: Double(i)) }
  ok(book.poems.count == PoemBook.most && book.poems.last?.song == "Song \(PoemBook.most + 4)", "keeps the last \(PoemBook.most) poems")
  book.save(); ok(PoemBook.load() == PoemBook(), "tests don't touch the saved book")
  ok(Poems.title("First line here\nsecond\nthird") == "First line here", "menu titles are the first line")
  Feature.poems.on = false; ok(!Feature.poems.on && Feature.poems.group == .talking && Feature.poems.key == "featurePoems", "poem switch is in Talking")
  Feature.turnAllOn()
  PoemBook.keep = true
}
