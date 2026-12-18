import Foundation

/// The photo album. Called from tests.swift. (Not photos.swift: on a case-insensitive Mac it would clash with Sources/Photos.swift.)
@MainActor func photoTests(_ ok: (Bool, String) -> Void) {
  let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), p = PetStore(folder: dir); var clock = Date(); p.now = { clock }
  p.s.form = .wick; p.s.coat = .dusk; p.s.worn = [.beret]
  var flashes = 0; Album.flash = { _ in flashes += 1 }
  // old and newer saves
  var old = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(Save())) as! [String: Any]; old["photos"] = nil
  let o = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o != nil && o!.photos.snaps.isEmpty && o!.photos.taken.isEmpty, "a save from before the album loads with an empty one")
  let good: [String: Any] = ["date": 700000000.0, "key": "h.whale", "caption": "hi", "form": "ember", "coat": "fern", "worn": ["crown", "a hat from the future"]]
  old["photos"] = ["snaps": [good, ["date": 1.0, "key": "x", "form": "a form from the future", "coat": "dusk"], ["key": "nodate"]], "taken": ["h.whale"], "album stuff from later": 1]
  let o2 = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o2?.photos.snaps.count == 1 && o2?.photos.snaps[0].worn == [.crown] && o2?.photos.snaps[0].kept == false && o2?.photos.total == 1, "a half-written or newer album keeps every photo it can read")
  // subjects
  let shots: [Shot] = Happening.allCases.filter(Shot.worthIt).map { .happening($0) } + Visitor.allCases.map { .visitor($0) } + Form.allCases.map { .grew($0) } + Hat.allCases.map { .outfit($0) }
    + Find.allCases.map { .trip($0) } + Trick.allCases.map { .trick($0) } + [.hatched, .birthday(1), .birthday(3), .days(100), .cosy, .you]
  ok(shots.allSatisfy { Shot(key: $0.key) == $0 } && Set(shots.map(\.key)).count == shots.count, "every kind of photo has its own key and reads back")
  ok(Shot(key: "h.nope") == nil && Shot(key: "") == nil && Shot(key: "grew") == nil, "unknown photos don't pretend")
  ok(!Shot.worthIt(.count) && !Shot.worthIt(.stare) && Shot.worthIt(.loaf) && Shot.worthIt(.whale), "antics mostly aren't worth a photo, loafing is")
  let printable = shots.flatMap { $0.captions("Glim") }.filter { !$0.uppercased().allSatisfy { PixelFont.glyphs[$0] != nil } }
  ok(printable.isEmpty, "every caption prints in pixel type \(printable.prefix(2))")
  ok(shots.allSatisfy { !$0.title.isEmpty && !$0.captions("Glim").isEmpty }, "every photo has a title and something written on it")
  ok(Shot.happening(.whale).captions("Glim").allSatisfy { !$0.contains("Saw a thing") }, "the whale gets its own words")
  // taking them
  ok(p.snap(.happening(.count)) == nil && p.s.photos.snaps.isEmpty, "counting to ten isn't a photo")
  let w = p.snap(.happening(.whale)); ok(w != nil && w!.form == .wick && w!.coat == .dusk && w!.worn == [.beret] && p.s.unlocked["snap1"] != nil && p.s.unlocked["snapsky"] != nil, "the whale gets a photo of him as he is, and a sticker")
  ok(flashes == 1 && p.s.photos.fresh == [w!.id] && p.s.journal.contains { $0.text.contains("photo") }, "the camera flashes and he means to tell you")
  ok(p.snap(.happening(.kitty)) != nil, "the first kitty is worth a photo")
  clock += 60; ok(p.snap(.happening(.kitty), roll: 0) == nil, "but not another one straight after")
  clock += 3600; ok(p.snap(.happening(.kitty), roll: 0.9) == nil && p.snap(.happening(.kitty), roll: 0.05) != nil, "now and then another, later on")
  ok(p.snap(.happening(.feather)) != nil && p.snap(.happening(.feather), roll: 0) == nil, "finds are a first-time photo")
  clock += 600; ok(p.snap(.happening(.whale)) != nil, "rare things always get one")
  p.emit(.evolved(.flicker)); ok(p.s.photos.snaps.first?.key == "grew.flicker", "growing up gets a photo")
  p.emit(.evolved(.flicker)); ok(p.s.photos.snaps.filter { $0.key == "grew.flicker" }.count == 1, "but only one of the same day")
  p.emit(.knock(.button)); ok(p.s.photos.snaps.first?.key == "v.button", "a visitor at the door gets a photo")
  p.emit(.trick(.spin, nailed: false)); ok(p.s.photos.snaps.first?.key != "trick.spin", "a fumbled trick doesn't")
  p.emit(.trick(.spin, nailed: true)); ok(p.s.photos.snaps.first?.key == "trick.spin", "a nailed one does")
  ok(p.snap(.you) != nil && p.snap(.you) != nil && !p.s.photos.fresh.contains(p.s.photos.snaps[0].id), "you can take as many as you like, and he doesn't need to tell you about those")
  let n = p.s.photos.snaps.count; p.s.dim = true; ok(p.snap(.happening(.aurora)) == nil, "no photos while he's dim"); p.s.dim = false
  let egg = PetStore(folder: dir.appendingPathComponent("e")); ok(egg.snap(.happening(.whale)) == nil, "eggs can't hold a camera")
  ok(p.s.photos.snaps.count == n, "nothing slipped in")
  // telling you
  let news = p.photoNews(0.5); ok(news?.contains("photos") == true && p.s.photos.fresh.isEmpty, "he tells you about new photos all at once: \(news ?? "nil")")
  ok(p.photoNews(0.9) == nil, "and then doesn't go on about it")
  p.s.food = 50; _ = p.snap(.happening(.firefly)); let one = p.photoNews(0); ok(one?.contains("firefly") == true, "one new photo gets named: \(one ?? "nil")")
  ok(p.photoNews(0.01) != nil, "now and then he finds an old one")
  // things he notices
  p.s.worn = [.beret, .scarf]; p.lookAround(0.9); ok(!p.s.photos.taken.contains("hat.scarf"), "a new outfit waits until he's settled in it")
  clock += 200; p.lookAround(0.9); ok(p.s.photos.taken.contains("hat.scarf") || p.s.photos.taken.contains("hat.beret"), "then gets its photo")
  clock += 200; p.lookAround(0.9); clock += 200; p.lookAround(0.9); ok(p.s.photos.taken.contains("hat.scarf") && p.s.photos.taken.contains("hat.beret"), "one photo per new thing he wears")
  let c0 = p.s.photos.snaps.count; clock += 200; p.lookAround(0.9); ok(p.s.photos.snaps.count == c0, "and none for the same old outfit")
  p.s.born = Calendar.current.date(byAdding: .year, value: -2, to: clock)!; p.lookAround(0.9); ok(p.s.photos.snaps.first?.key == "bday.2", "his birthday gets a photo")
  p.lookAround(0.9); ok(p.s.photos.snaps.filter { $0.key == "bday.2" }.count == 1, "just the one")
  p.s.born = Calendar.current.date(byAdding: .day, value: -100, to: clock)!; p.lookAround(0.9); ok(p.s.photos.snaps.first?.key == "days.100", "so does day 100")
  // keeping and making room
  for _ in 0..<5 { _ = p.snap(.you) }; for s in p.s.photos.snaps.suffix(5) { p.keep(s.id) }; ok(p.s.unlocked["snapkeep"] != nil, "five favourites earn a sticker")
  let kept = Set(p.s.photos.snaps.filter(\.kept).map(\.id)); for _ in 0..<(Album.room + 10) { _ = p.snap(.you) }
  ok(p.s.photos.snaps.count == Album.room && kept.isSubset(of: Set(p.s.photos.snaps.map(\.id))) && p.s.unlocked["snap40"] != nil, "a full album makes room, but never by losing a favourite")
  p.keep(p.s.photos.snaps.last!.id); ok(!p.s.photos.snaps.last!.kept, "a star can come off again")
  p.exported(); ok(p.s.unlocked["snapsave"] != nil && p.s.photos.saved == 1, "saving one earns a sticker")
  ok(p.fileName(p.s.photos.snaps[0]).hasSuffix(".png") && !p.fileName(p.s.photos.snaps[0]).contains("/"), "photos get a tidy file name")
  // keeps through the save and a new generation
  p.save(); let q = PetStore(folder: dir); ok(q.s.photos.snaps.count == Album.room && q.s.photos.snaps.map(\.id) == p.s.photos.snaps.map(\.id) && q.s.photos.taken == p.s.photos.taken, "album round trip")
  q.s.form = .beacon; q.newGeneration(); ok(q.s.photos.snaps.count == Album.room, "photos stay when a new egg arrives")
  // developing
  let s = p.s.photos.snaps[0], pic = PhotoArt.picture(s), pol = PhotoArt.polaroid(s), print = PhotoArt.polaroid(s, caption: true)
  ok(pic.w == PhotoArt.w && pic.h == PhotoArt.h && pol.w == PhotoArt.w + 10 && print.h > pol.h, "photos develop at the right size")
  ok(pic.px.allSatisfy { $0 >> 24 == 255 }, "a photo has no holes")
  ok(pic.px.contains { $0 & 0xFFFFFF == Coat.dusk.ramp.mid } || pic.px.contains { $0 & 0xFFFFFF == Coat.dusk.ramp.hi }, "he's in it, in his own colours")
  let all = shots.map { Snap(date: clock, key: $0.key, caption: $0.captions("Glim")[0], form: .ember, coat: .dusk, worn: [.crown], seed: 7) }
  ok(all.allSatisfy { PhotoArt.picture($0).w == PhotoArt.w }, "every kind of photo develops")
  ok(Set(all.prefix(20).map { PhotoArt.picture($0).px }).count > 15, "and they don't all look the same")
  ok(PhotoArt.wrap("THE QUICK BROWN FOX JUMPED OVER ABSOLUTELYENORMOUSLY LAZY DOGS", 16).allSatisfy { $0.count <= 16 }, "his writing fits the polaroid")
  ok(Set(Achievement.all.map(\.id)).count == Achievement.all.count && Achievement.photographing.allSatisfy { a in Achievement.all.contains { $0.id == a.id } }, "album stickers join the rest")
}
