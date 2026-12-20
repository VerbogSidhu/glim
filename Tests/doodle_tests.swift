import Foundation

/// The doodle stack. Called from tests.swift. (Not doodles.swift: on a case-insensitive Mac it would clash with Sources/Doodles.swift.)
@MainActor func doodleTests(_ ok: (Bool, String) -> Void) {
  let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), p = PetStore(folder: dir); var clock = Date(); p.now = { clock }
  p.s.form = .wick; p.s.coat = .dusk; p.s.asleep = false
  // old and newer saves
  var old = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(Save())) as! [String: Any]; old["doodles"] = nil
  let o = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o != nil && o!.doodles.pages.isEmpty && o!.doodles.total == 0, "a save from before doodles loads with an empty stack")
  old["doodles"] = ["pages": [["date": 700000000.0, "key": "snail", "caption": "hi", "coat": "fern"], ["date": 1.0, "key": "a doodle from the future", "coat": "dusk"], ["key": "nodate"], ["date": 2.0, "key": "sun", "coat": "a coat from the future"]], "drawn": ["snail"], "crayons from later": 12]
  let o2 = Save.read(try! JSONSerialization.data(withJSONObject: old))
  ok(o2?.doodles.pages.count == 2 && o2?.doodles.pages[0].coat == .fern && o2?.doodles.pages[1].coat == .dusk && o2?.doodles.total == 2, "a half-written or newer stack keeps every doodle it can read")
  // what he draws, and why
  var n = DoodleNow(hour: 15, weekday: 4, season: .summer)
  ok(Doodles.ideas(n).allSatisfy { $0.1 > 0 } && Set(Doodles.ideas(n).map(\.0)).count == Doodles.ideas(n).count, "ideas have weights and no repeats")
  ok(!Doodles.ideas(n).contains { $0.0 == .song } && !Doodles.ideas(n).contains { $0.0 == .moon }, "no song when nothing's on, no moon in the afternoon")
  n.song = "Census Designated"; n.artist = "Jane Remover"; ok(Doodles.ideas(n).first { $0.0 == .song }!.1 >= 4, "a song that's on is a strong idea")
  func mostly(_ n: DoodleNow, _ s: Sketch) -> Bool { let picks = (0..<200).map { Doodles.pick(n, recent: [], roll: Double($0) / 200) }; return picks.filter { $0 == s }.count > 0 }
  ok(mostly(n, .song), "and gets drawn")
  var wet = DoodleNow(hour: 10, sky: .rain); ok(mostly(wet, .rain) && mostly(wet, .morning), "rain and the morning get drawn on a rainy morning")
  wet.sky = .snow; ok(mostly(wet, .snow) && !Doodles.ideas(wet).contains { $0.0 == .rain }, "snow, not rain, when it snows")
  let night = DoodleNow(hour: 23, sky: .clear); ok(mostly(night, .moon) && !Doodles.ideas(night).contains { $0.0 == .sun }, "the moon at night, never the sun")
  ok(Doodles.ideas(DoodleNow(day: .christmas)).max { $0.1 < $1.1 }?.0 == .tree && Doodles.ideas(DoodleNow(day: .halloween)).max { $0.1 < $1.1 }?.0 == .pumpkin, "Christmas gets a tree, Halloween a pumpkin")
  ok(Doodles.ideas(DoodleNow(temp: 33)).contains { $0.0 == .hot } && Doodles.ideas(DoodleNow(temp: -4)).contains { $0.0 == .cold } && !Doodles.ideas(DoodleNow(temp: 15)).contains { $0.0 == .hot || $0.0 == .cold }, "hot and cold days, and not mild ones")
  ok(Doodles.ideas(DoodleNow(hour: 9, weekday: 2)).contains { $0.0 == .monday } && Doodles.ideas(DoodleNow(hour: 17, weekday: 6)).contains { $0.0 == .friday }, "Monday mornings and Friday afternoons")
  let seen = DoodleNow(noticed: [.calculator, .capsLock, .driveIn]); let ideas = Doodles.ideas(seen)
  ok(ideas.first { $0.0 == .calculator }!.1 > ideas.first { $0.0 == .capsLock }!.1 && ideas.contains { $0.0 == .drive }, "things he noticed get drawn, the newest most")
  ok(Sketch.noticed(.uptime) == nil && Sketch.noticed(.essay) == .typing && Sketch.noticed(.appHopping) == .windows, "only some little things are worth a drawing")
  ok(Set(Quirk.allCases.compactMap(Sketch.noticed)).count >= 9, "most noticing sketches are reachable")
  let recent: [Sketch] = Doodles.ideas(n).map(\.0).filter { $0 != .me }
  ok((0..<50).allSatisfy { Doodles.pick(n, recent: recent, roll: Double($0) / 50) == .me }, "he doesn't draw the same things again straight away")
  ok(Doodles.ideas(n).contains { $0.0 == Doodles.pick(n, recent: Sketch.allCases, roll: 0.5) }, "with nothing fresh he still draws something that suits")
  ok(Doodles.pick(DoodleNow(), recent: [], roll: 1) == Doodles.pick(DoodleNow(), recent: [], roll: 0.9999999), "a roll of 1 doesn't fall off the end")
  // what he writes
  let samples = [DoodleNow(), DoodleNow(hour: 0, temp: -3.4, song: "Flash in the Pan", artist: "brakence"), DoodleNow(hour: 13, song: "Céline & “Me” 🎧 — a very long title that goes on and on", artist: "Ünïcode Ünïon")]
  let all = samples.flatMap { s in Sketch.allCases.flatMap { $0.captions(s) } }
  let unprintable = all.filter { !$0.uppercased().allSatisfy { PixelFont.glyphs[$0] != nil } }
  ok(unprintable.isEmpty, "every note prints in pixel type, even with odd song names \(unprintable.prefix(2))")
  ok(Sketch.allCases.allSatisfy { s in samples.allSatisfy { !s.captions($0).isEmpty } && !s.title.isEmpty }, "everything he draws has a name and a note")
  ok(!all.contains { $0.contains(":3") || $0.lowercased().contains("nya") || $0.contains("<3") }, "notes are in his old voice: no :3, no nya")
  ok(Set(all).count > 90, "plenty of different notes: \(Set(all).count)")
  ok(Sketch.cold.captions(DoodleNow(temp: -3.4)).contains { $0.contains("-3 degrees") }, "the cold one says how cold")
  ok(Sketch.clock.captions(DoodleNow(hour: 15)).allSatisfy { $0.contains("3") } && Sketch.clock.captions(DoodleNow(hour: 0)).allSatisfy { $0.contains("12") }, "the clock says the hour, on a 12 hour clock")
  ok(Sketch.song.captions(n).contains { $0.contains("Census Designated") } && Sketch.song.captions(n).contains { $0.contains("Jane Remover") }, "the song one names the song and who it's by")
  ok(Doodles.tidy("Céline & “Me”") == "Cline and Me" && Doodles.tidy(String(repeating: "a", count: 40)).count == 28, "song names are tidied and kept short: \(Doodles.tidy("Céline & “Me”"))")
  // drawing them
  for s in Sketch.allCases {
    let d = Doodle(date: clock, sketch: s, caption: s.captions(n)[0], coat: .dusk, seed: 42)
    let full = DoodleArt.paper(d), blank = DoodleArt.paper(d, drawn: 0), inked = (0..<full.px.count).filter { full.px[$0] != blank.px[$0] }.count
    if inked < 30 { ok(false, "\(s) draws something: \(inked) pixels") }
  }
  ok(true, "every doodle draws something")
  let d0 = Doodle(date: clock, sketch: .snail, caption: "x", coat: .dusk, seed: 7)
  ok(DoodleArt.paper(d0).px == DoodleArt.paper(d0).px, "the same doodle draws the same way every time")
  let half = DoodleArt.paper(d0, drawn: 0.5), full = DoodleArt.paper(d0), blank = DoodleArt.paper(d0, drawn: 0)
  ok(half.px != full.px && half.px != blank.px, "he draws it a bit at a time")
  func near(_ a: UInt32, _ b: RGB) -> Bool {
    for k in 0..<3 { let x = Int((a >> UInt32(k * 8)) & 255), y = Int((b >> UInt32(k * 8)) & 255); if abs(x - y) >= 24 { return false } }
    return true
  }
  let pink = DoodleArt.paper(Doodle(date: clock, sketch: .me, caption: "x", coat: .petal, seed: 1)), purple = DoodleArt.paper(Doodle(date: clock, sketch: .me, caption: "x", coat: .dusk, seed: 1))
  ok(pink.px.contains { near($0, Coat.petal.ramp.lo) } && purple.px.contains { near($0, Coat.dusk.ramp.lo) } && !purple.px.contains { near($0, Coat.petal.ramp.lo) }, "his self portrait is in his own colours")
  let page = DoodleArt.page(Doodle(date: clock, sketch: .rain, caption: Sketch.rain.captions(n)[0], coat: .dusk, seed: 3))
  ok(page.w == DoodleArt.w * 2 + 10 && page.h > DoodleArt.h * 2 + 20, "a saved page has the doodle big, with his note underneath")
  ok(DoodleArt.wrap("HI “THERE” Ü", 16) == ["HI THERE"], "anything that can't print is left out when writing it")
  // keeping the stack
  ok(p.doodle(n) != nil && p.s.doodles.pages.count == 1 && p.s.unlocked["doodle1"] != nil && p.s.journal.contains { $0.text.contains("Drew") }, "his first doodle goes on the stack, with a sticker and a journal note")
  ok(p.doodle(n) == nil, "but he doesn't draw another by himself straight away")
  ok(p.doodle(n, asked: true) != nil, "asked, he will")
  clock += Doodles.rest + 1; ok(p.doodle(n) != nil, "after a rest he draws by himself again")
  Feature.doodles.on = false; clock += Doodles.rest + 1; ok(p.doodle(n) == nil && p.doodle(n, asked: true) != nil, "Drawing Doodles off: nothing by himself, asking still works"); Feature.doodles.on = true
  p.s.asleep = true; ok(p.doodle(n, asked: true) == nil, "no drawing in his sleep"); p.s.asleep = false
  let egg = PetStore(folder: dir.appendingPathComponent("e")); ok(egg.doodle(n, asked: true) == nil, "eggs can't hold a crayon")
  ok(p.s.doodles.pages.first?.coat == .dusk && p.s.doodles.pages.first?.date == clock, "a doodle remembers when and in which colours")
  let five = p.s.doodles.pages.prefix(4).map(\.sketch); ok(Set(five).count == five.count, "no repeats in a row: \(five.map(\.rawValue))")
  for _ in 0..<12 { _ = p.doodle(DoodleNow(hour: Int.random(in: 0..<24), sky: [Sky.rain, .snow, .clear, .fog].randomElement()!), asked: true) }
  p.keepDoodle(p.s.doodles.pages.last!.id); let kept = p.s.doodles.pages.last!.id
  for _ in 0..<(Sketchbook.room + 10) { _ = p.doodle(n, asked: true) }
  ok(p.s.doodles.pages.count == Sketchbook.room && p.s.doodles.pages.contains { $0.id == kept } && p.s.unlocked["doodle25"] != nil, "a full stack makes room, but never by losing a starred one")
  ok(p.s.doodles.drawn.count >= 12 && p.s.unlocked["doodle12"] != nil, "drawing a dozen different things earns a sticker")
  p.keepDoodle(kept); ok(!p.s.doodles.pages.first { $0.id == kept }!.kept, "a star can come off again")
  p.doodleSaved(3); ok(p.s.unlocked["doodlesave"] != nil && p.s.doodles.saved == 3, "saving earns a sticker")
  let name = p.fileName(p.s.doodles.pages[0]); ok(name.hasSuffix(".png") && !name.contains("/") && !name.contains(":") && name.contains("doodle"), "a tidy file name: \(name)")
  ok(p.doodleNews(0.9) == nil && p.doodleNews(0.01) != nil, "now and then he brings up an old doodle")
  let back = Save.read(try! JSONEncoder().encode(p.s)); ok(back?.doodles.pages.count == Sketchbook.room && back?.doodles.total == p.s.doodles.total, "the stack is saved")
  ok(Doodles.stay <= 6 && Doodles.fade < Doodles.stay, "desktop doodles go away after a few seconds")
  ok(Achievement.doodling.allSatisfy { a in Achievement.all.contains { $0.id == a.id } }, "doodle stickers are in the sticker book")
}
