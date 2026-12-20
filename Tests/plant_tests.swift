import Foundation

/// Glim's desk plant: growing, drying out, music, flowers and the odd days. Called from tests.swift.
@MainActor func plantTests(_ ok: (Bool, String) -> Void) {
  Plant.keep = false
  let t0 = Date(timeIntervalSince1970: 1_800_000_000), day = 86400.0, cal = Calendar(identifier: .gregorian)
  func never() -> Double { 0.99 }
  func always() -> Double { 0 }

  var p = Plant(kind: .leafy, at: t0)
  ok(p.stage == .seed && !p.thirsty && p.look(music: false) == .fine, "starts as a seed with a drink in it")
  ok(Plant.Stage.at(0.7) == .sprout && Plant.Stage.at(14) == .grown && Plant.Stage.allCases.map(\.days) == Plant.Stage.allCases.map(\.days).sorted(), "stages come in order")
  var ev = p.advance(to: t0 + day, cal: cal, roll: never)
  ok(ev.contains(.grew(.sprout)) && p.growth > 0.9 && p.water < 0.5, "a day later it's sprouted and drunk some: \(ev)")
  ok(p.thirsty, "and it's thirsty")
  ok(p.waterIt(t0 + day) == .drink && p.water == 1 && p.waterings == 1 && p.waterIt(t0 + day) == .notNeeded, "watering it, and not drowning it")

  // music helps it along, but only so much a day
  var quiet = Plant(kind: .leafy, at: t0), loud = Plant(kind: .leafy, at: t0)
  _ = quiet.advance(to: t0 + 3600, cal: cal, roll: never); _ = loud.advance(to: t0 + 3600, music: 3600, cal: cal, roll: never)
  ok(loud.growth > quiet.growth + 0.2, "an hour of music grows it faster")
  var binge = Plant(kind: .leafy, at: t0); _ = binge.advance(to: t0 + 3600, music: 20 * 3600, cal: cal, roll: never)
  ok(binge.growth < 1, "a day of nonstop music doesn't make it a tree")
  ok(p.look(music: true) == .perky, "it perks up while music plays")

  // left alone it flops, then wilts, and never grows backwards or dies
  var dry = Plant(kind: .leafy, at: t0); dry.growth = 6; let stage = dry.stage
  ev = dry.advance(to: t0 + 2 * day, cal: cal, roll: never)
  ok(ev.contains(.droopy) && dry.look(music: false) == .droopy, "two dry days and it droops: \(ev)")
  ok(dry.look(music: true) == .droopy, "music doesn't perk up a thirsty plant")
  ev = dry.advance(to: t0 + 4 * day, cal: cal, roll: never)
  ok(dry.look(music: false) == .wilted && !ev.contains(.droopy), "then it wilts, and he doesn't say it droops twice")
  let g = dry.growth; _ = dry.advance(to: t0 + 5 * day, music: 7200, cal: cal, roll: never)
  ok(dry.growth == g && dry.stage >= stage, "a wilted plant doesn't grow, and never shrinks")
  ok(dry.waterIt(t0 + 5 * day) == .revived && dry.look(music: false) == .fine, "a drink brings it back")
  var gone = Plant(kind: .leafy, at: t0); _ = gone.advance(to: t0 + 400 * day, cal: cal, roll: never)
  ok(gone.water == 0 && gone.stage <= .leafy, "a year away counts as ten days, not a forest")
  var cactus = Plant(kind: .cactus, at: t0), leafy = Plant(kind: .leafy, at: t0); _ = cactus.advance(to: t0 + 3 * day, cal: cal, roll: never); _ = leafy.advance(to: t0 + 3 * day, cal: cal, roll: never)
  ok(cactus.water > leafy.water + 0.2, "cacti hardly need watering")
  ok(cactus.look(music: false) != .droopy, "a cactus is fine after three days")

  // the switch: time while it's off doesn't count
  var off = Plant(kind: .leafy, at: t0); off.paused = true
  ev = off.advance(to: t0 + 6 * day, cal: cal, roll: never)
  ok(ev.isEmpty && off.water == 0.8 && off.growth == 0 && !off.paused, "switched off for a week, it waits")
  var skip = Plant(kind: .leafy, at: t0); skip.skip(to: t0 + 9 * day); ok(skip.seen == t0 + 9 * day && skip.water == 0.8, "skipping ahead costs nothing")

  // flowers, once grown
  var big = Plant(kind: .leafy, at: t0); big.growth = 20; big.water = 1
  ev = big.advance(to: t0 + day, cal: cal, roll: always)
  ok(ev.contains(.bloomed) && big.blooming && big.blooms == 1, "a grown plant flowers: \(ev)")
  ok(Plant.hues.indices.contains(big.bloomHue), "in one of its colours")
  big.water = 1; ev = big.advance(to: t0 + 2.6 * day, cal: cal, roll: always)
  ok(ev.contains(.faded) && !big.blooming, "and the flower fades after a day or so")
  big.water = 1; ev = big.advance(to: t0 + 3.5 * day, cal: cal, roll: always)
  ok(!ev.contains(.bloomed), "it rests a few days before the next one")
  var young = Plant(kind: .leafy, at: t0); young.growth = 5; ev = young.advance(to: t0 + day, cal: cal, roll: always)
  ok(!ev.contains(.bloomed), "a young plant doesn't flower")

  // something odd now and then
  var odd = Plant(kind: .leafy, at: t0); odd.growth = 3
  ev = odd.advance(to: t0 + 3600 * 30, cal: cal, roll: always)
  ok(odd.odd != nil && ev.contains(.odd(odd.odd!)), "an odd day: \(String(describing: odd.odd))")
  ok(odd.advance(to: t0 + 3600 * 31, cal: cal, roll: always).allSatisfy { if case .odd = $0 { false } else { true } }, "only one roll a day")
  _ = odd.advance(to: t0 + 3600 * 45, cal: cal, roll: never); ok(odd.odd == nil, "and it wears off")
  var quietOdd = Plant(kind: .leafy, at: t0); quietOdd.growth = 3; var seen = Set<Plant.Oddity>()
  for k in 0..<40 { var q = quietOdd; var n = 0; _ = q.advance(to: t0 + day, cal: cal, roll: { n += 1; return n == 1 ? 0 : Double(k) / 40 }); if let o = q.odd { seen.insert(o) } }
  ok(!seen.contains(.noteLeaf) && seen.count >= 5, "no note-shaped leaf without music: \(seen.map(\.rawValue).sorted())")
  var spiky = Plant(kind: .cactus, at: t0); spiky.growth = 3; var cs = Set<Plant.Oddity>()
  for k in 0..<40 { var q = spiky; var n = 0; _ = q.advance(to: t0 + day, music: 3600, cal: cal, roll: { n += 1; return n == 1 ? 0 : Double(k) / 40 }); if let o = q.odd { cs.insert(o) } }
  ok(cs.isDisjoint(with: [.heartLeaf, .noteLeaf, .facing]), "a cactus has no leaves to be odd with")

  // keeping it
  let back = try! JSONDecoder().decode(Plant.self, from: try! JSONEncoder().encode(big)); ok(back == big, "the plant round-trips through JSON")
  ok(PlantTalk.status(big, t0 + 4 * day).hasPrefix("Fully grown plant, 4 days old"), "the menu says how it's doing: \(PlantTalk.status(big, t0 + 4 * day))")

  // his voice
  let all = PlantTalk.all
  ok(!all.contains { $0.contains(":3") || $0.lowercased().contains("nya") || $0.contains("~") }, "plant lines are in his old voice")
  ok(all.allSatisfy { $0.count <= 110 }, "plant lines fit his bubble")
  ok(Plant.Oddity.allCases.allSatisfy { !PlantTalk.odd($0).isEmpty } && Plant.Stage.allCases.allSatisfy { !PlantTalk.grew($0, .leafy, days: 2).isEmpty }, "something to say about everything")

  // drawing: every stage, both kinds, every mood and odd thing, without crashing, standing on the bottom row
  var drawn = 0
  for k in Plant.Kind.allCases { for s in Plant.Stage.allCases { for o in [nil] + Plant.Oddity.allCases.map(Optional.some) { for w in [1.0, 0.1, 0] {
    var q = Plant(kind: k, at: t0); q.growth = s.days + 0.1; q.water = w; q.dry = w == 0 ? 20 : 0; q.odd = o; q.bloomUntil = s == .grown ? t0 + day : nil
    let c = PlantArt.draw(q, t: Double(drawn), perk: w == 1 ? 1 : 0, beat: 0.5, wiggle: 0.5, face: -1, wet: 1)
    if c.w == 40, c.h == 48, (0..<40).contains(where: { c.alpha($0, 47) > 0 }) { drawn += 1 }
  } } } }
  ok(drawn == 2 * 6 * 9 * 3, "every plant draws, pot on the floor: \(drawn)")
  ok(PlantArt.can(tilt: 1, flip: true, pour: 0.5).w == 40, "the watering can draws")
}
