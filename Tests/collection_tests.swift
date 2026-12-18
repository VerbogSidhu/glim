import Foundation

/// The book, stickers and decor. Called from tests.swift. (Not collection.swift: on a case-insensitive Mac it would clash with Sources/Collection.swift.)
@MainActor func collectionTests(_ ok: (Bool, String) -> Void) {
  let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), p = PetStore(folder: dir); let clock = Date(); p.now = { clock }
  p.s.form = .wick
  // old and newer saves
  var old = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(Save())) as! [String: Any]; old["book"] = nil
  let o = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o != nil && o!.book.seen.isEmpty && o!.book.decor.isEmpty, "a save from before the book loads with an empty one")
  old["book"] = ["decor": ["box", "a lamp from the future"], "placed": ["box"], "stickers from later": 3]
  let o2 = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o2?.book.decor.count == 2 && o2?.book.out == [.box] && o2?.book.spent == 0, "a half-written or newer book keeps what it can read")
  // the book
  ok(Set(Entry.all.map(\.key)).count == Entry.all.count, "every book entry has its own key")
  ok(Entry.all.allSatisfy { !$0.note.isEmpty && !$0.title.isEmpty }, "every entry has a name and a note")
  ok(Entry.on(.pals).contains(.happening(.kitty)) && Entry.on(.sky).contains(.happening(.whale)) && Entry.on(.finds).contains(.souvenir(.acorn)) && !Entry.all.contains(.happening(.loaf)), "pals, finds and sky are sorted, and antics stay out")
  ok(Entry.all.allSatisfy { BookArt.icon($0).w > 4 && BookArt.icon($0).w <= 60 }, "every entry has a picture that fits a cell")
  ok(p.collect(.kitty) && !p.collect(.kitty) && p.count(.happening(.kitty)) == 2, "the first kitty goes in the book, the second just counts")
  ok(!p.collect(.loaf) && p.s.book.seen["h.loaf"] == nil, "loafing isn't collectible")
  ok(p.s.unlocked["pal1"] != nil && p.s.journal.contains { $0.text.contains("kitty") }, "the first pal earns a sticker and a diary line")
  p.emit(.knock(.dot)); ok(p.has(.visitor(.dot)), "a visitor at the door goes in the book")
  p.s.life.finds["acorn"] = 1; ok(p.has(.souvenir(.acorn)) && p.filled(.finds).got == 1, "trip souvenirs count as finds")
  p.collect(.whale); ok(p.s.unlocked["whale"] != nil && p.s.unlocked["sky1"] != nil, "the whale is a big deal")
  let q = PetStore(folder: dir.appendingPathComponent("q")); q.s.form = .wick
  for e in Entry.all { switch e { case .happening(let h): q.collect(h); case .visitor(let v): q.emit(.knock(v)); case .souvenir(let f): q.s.life.finds[f.rawValue] = 1; q.checkBook() } }
  ok(q.filled().got == q.filled().of && q.s.unlocked["book"] != nil && q.s.unlocked["pals"] != nil && q.s.unlocked["book50"] != nil, "a full book earns every book sticker")
  // stickers
  ok(Set(Achievement.all.map(\.id)).count == Achievement.all.count, "no two stars or stickers share an id")
  ok(Achievement.all.allSatisfy { StickerArt.sticker($0.id, got: true).px.contains { $0 >> 24 > 0 } }, "every sticker draws")
  ok(Set(Achievement.collecting.map { StickerArt.seed($0.id) % 28 }).count > 6, "stickers come in different looks")
  // decor
  ok(Decor.Spot.allCases.allSatisfy { s in Decor.allCases.filter { $0.spot == s }.count == 3 }, "three things for each spot")
  ok(Decor.allCases.allSatisfy { !$0.hello.isEmpty && !$0.pokes.isEmpty && !$0.muse.isEmpty && DecorArt.icon($0).w > 4 }, "every piece has lines and a picture")
  p.s.coins = 10; ok(p.pick(.beanbag) == nil && !p.owns(.beanbag), "can't buy what you can't afford")
  p.s.coins = 2000; let hi = p.pick(.beanbag); ok(hi == Decor.beanbag.hello && p.isOut(.beanbag) && p.s.book.spent == 180 && p.s.coins == 2000 - 180 + 15 && p.s.unlocked["decor1"] != nil, "buying puts it out, and he says hello to it")
  ok(p.clash(.box) == .beanbag && p.pick(.box) != nil && p.isOut(.box) && !p.isOut(.beanbag) && p.owns(.beanbag), "one thing per spot: the box swaps the beanbag out")
  ok(p.pick(.box) != nil && !p.isOut(.box) && p.owns(.box), "owned decor can be put away")
  ok(p.locked(.jellylamp) != nil && p.pick(.jellylamp) == nil && p.locked(.whaleplush) == nil && p.locked(.catclock) == nil, "some decor waits for its sighting in the book")
  for d in [Decor.fairylights, .portrait, .recordplayer, .whaleplush, .starrug] { _ = p.pick(d) }
  ok(p.s.unlocked["cosy"] != nil && p.s.book.out.count == 5 && p.s.unlocked["spend500"] != nil, "every spot decorated is maximum cosy")
  for _ in 0..<25 { _ = p.poke(.portrait) }; ok(p.s.unlocked["poke25"] != nil, "poking things earns show and tell")
  ok(p.decorMusing(0.1) != nil && p.decorMusing(0.9) == nil, "now and then he talks about his room")
  ok(DecorArt.hit(p.s.book.out, 10, 45) == .portrait && DecorArt.hit(p.s.book.out, 84, 110) == nil, "poking the wall finds the portrait, the rug isn't pokeable")
  let c = PixelCanvas(SceneArt.w, SceneArt.h); DecorArt.room(c, Decor.allCases, t: 2, music: true); ok(c.px.contains { $0 >> 24 > 0 }, "the room draws with everything out")
  // a new egg keeps the collection
  p.s.form = .beacon; p.newGeneration(); ok(p.s.book.decor.count >= 6 && p.has(.happening(.kitty)), "a new egg keeps the book and the decor")
  let back = Save.read(try! JSONEncoder().encode(p.s)); ok(back?.book.seen.count == p.s.book.seen.count && back?.book.out == p.s.book.out, "the book is saved")
}
