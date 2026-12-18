import Foundation

/// Dreams: what he picks, what he says, how they're drawn, and old saves. Called from tests.swift.
@MainActor func dreamTests(_ ok: (Bool, String) -> Void) {
  var s = Save(); s.form = .wick; s.asleep = true; let now = Date(), today = PetStore.stamp(now)
  // old and newer saves
  var old = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(Save())) as! [String: Any]; old["dreams"] = nil
  let o = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o != nil && o!.dreams.log.isEmpty && o!.dreams.count == 0, "a save from before dreams loads with an empty diary")
  old["dreams"] = ["log": [["scene": "feast", "about": "Toast"], ["scene": "a dream from the future"]], "count": 7, "lucid": true]
  let o2 = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o2?.dreams.count == 7 && o2?.dreams.log.count == 2 && o2?.dreams.log.first?.about == "Toast", "a half-written or newer diary keeps what it can read")
  var dd = DreamDiary(); dd.keep(Dream(.feast, "Toast")); let back = Save.read(try! JSONEncoder().encode({ var x = s; x.dreams = dd; return x }()))
  ok(back?.dreams.last?.scene == .feast && back?.dreams.last?.about == "Toast", "dreams are saved")
  for _ in 0..<50 { dd.keep(Dream(.chase)) }; ok(dd.log.count == 40 && dd.count == 51 && dd.wobbly == 50, "the diary keeps the last 40 and counts them all")
  // words
  for sc in DreamScene.allCases { for seed in [0.0, 0.37, 0.99] {
    let d = Dream(sc, sc == .pal ? "kitty" : sc == .trip ? "Mosswood" : sc == .ancestor ? "Ember" : sc == .feast ? "Toast" : sc == .song ? "\u{201C}Spoons\u{201D}" : sc == .hats ? "Crown" : "", seed: seed)
    ok(!d.story.isEmpty && !d.mumbles.isEmpty && !d.diary.isEmpty && !d.story.contains("{}") && !d.story.contains("  "), "\(sc) at \(seed) has words: \(d.story)")
  } }
  var bad = Dream(.chase); ok(bad.bad, "being chased is wobbly"); bad.soothed = true; ok(!bad.bad && bad.story != Dream(.chase).story && bad.diary.contains("patted"), "a soothed dream is nice, and says so")
  ok(Dream.pals.keys.allSatisfy { Dream(.pal, $0).pal != "a little friend" }, "every pal has a name")
  ok(Set(Achievement.all.map(\.id)).count == Achievement.all.count && Dream.stickers.allSatisfy { a in Achievement.all.contains { $0.id == a.id } }, "dream stickers are in the sticker book, ids unique")
  // picking
  func share(_ sc: DreamScene, _ x: Save, song: String? = nil, at: Date = now) -> Double { let o = Dream.odds(x, now: at, song: song); return o.filter { $0.0.scene == sc }.reduce(0) { $0 + $1.1 } / o.reduce(0) { $0 + $1.1 } }
  ok(share(.song, s, song: "Spoons") > 0.3, "music playing while he sleeps makes a song dream likely: \(share(.song, s, song: "Spoons"))")
  _ = Dream.pick(s, now: now, song: "Spoons", roll: 0.99999); _ = Dream.pick(s, now: now, roll: 0)
  ok(Set((0..<200).map { Dream.pick(s, now: now, roll: Double($0) / 200).scene }).count >= 10, "plenty of different dreams")
  var kind = s; kind.heart.kindness = 80; var rough = s; rough.heart.kindness = 20; rough.life.memories["bomb"] = Memory(count: 1, last: now, day: today, today: 1)
  ok(share(.chase, rough) > share(.chase, kind) * 4 && share(.chase, kind) < 0.03, "wobbly dreams come after rough days, rarely otherwise: \(share(.chase, kind)) vs \(share(.chase, rough))")
  var met = s; met.life.memories["kitty"] = Memory(count: 1, last: now, day: today, today: 1)
  let palOdds = Dream.odds(met, now: now).first { $0.0.scene == .pal }; ok(palOdds?.0.about == "kitty" && palOdds!.1 >= 3, "meeting the kitty today puts her in his dreams")
  var fed = s; fed.knowsFavourite = true; fed.favourite = .dumpling; fed.life.day = today; fed.life.counts = ["meal": 4]
  let feast = Dream.odds(fed, now: now).first { $0.0.scene == .feast }; ok(feast?.0.about == "Dumpling" || feast?.0.about == Food.dumpling.title, "he dreams about his favourite food")
  var cal = DateComponents(); cal.year = 2026; cal.month = 1; cal.day = 15; cal.hour = 12; let jan = Calendar.current.date(from: cal)!; cal.month = 7; let jul = Calendar.current.date(from: cal)!
  let winter = Days.season(jan) == .winter ? jan : jul, summer = winter == jan ? jul : jan
  ok(share(.snow, s, at: winter) > share(.snow, s, at: summer) * 5, "snow dreams in winter")
  var again = s; again.dreams.keep(Dream(.feast)); ok(share(.feast, again) < share(.feast, s), "the same dream doesn't come back straight away")
  var traveller = s; traveller.life.postcards = [Postcard(place: .quietmoon, date: now, form: .wick, coat: .dusk, hat: nil)]
  ok(Dream.odds(traveller, now: now).contains { $0.0.scene == .trip && $0.0.about == "Quiet Moon" }, "he dreams about where he's been")
  // pictures
  for f in Form.allCases where f != .egg { var x = s; x.form = f; x.hats = [.crown, .party]; x.album = [Ancestor(name: "Ember", form: .beacon, coat: .fern, hat: nil, days: 9)]
    for sc in DreamScene.allCases { let b = DreamArt.bubble(Dream(sc, sc == .pal ? "whale" : sc == .trip ? "Tin Harbor" : ""), x, 3.3, fade: 1); ok(b.w == 54 && b.px.filter { $0 >> 24 > 0 }.count > 900, "\(f) \(sc) dream draws") } }
  for c in Coat.allCases { var x = s; x.coat = c; x.form = .beacon
    let full = Set(GlimArt.draw(x.form, c, wear: [], { var p = Pose(); p.eyes = .happy; p.mouth = .grin; p.blush = true; return p }()).px.filter { $0 >> 24 > 128 }.map { $0 & 0xFFFFFF })
    let mini = Set(DreamArt.mini(x, wear: []).px.filter { $0 >> 24 > 0 }.map { $0 & 0xFFFFFF })
    ok(mini.isSubset(of: full) && mini.count > 4, "dream Glim in \(c) uses only his own colours") }
  ok(Dream.pals.keys.allSatisfy { let a = DreamArt.palArt($0, 1); return a.w <= 26 && a.h <= 24 && a.px.contains { $0 >> 24 > 0 } }, "every pal fits in a dream")
}
