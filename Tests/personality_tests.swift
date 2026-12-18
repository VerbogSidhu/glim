import Foundation

/// Moods, drifting traits and remembering you. Called from tests.swift. (Not personality.swift: on a case-insensitive Mac its object file would clash with Sources/Personality.swift.)
@MainActor func personalityTests(_ ok: (Bool, String) -> Void) {
  let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), p = PetStore(folder: dir); var clock = Date(); p.now = { clock }
  p.s.form = .wick; p.s.trait = .shy; p.s.lastTick = clock
  // old saves
  var old = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(Save())) as! [String: Any]; old["heart"] = nil
  let o = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o != nil && o!.heart.leanings.isEmpty && o!.heart.kindness == 55, "a save from before he had a personality loads with a fresh one")
  old["heart"] = ["kindness": 90, "feeling": "a feeling from the future", "hours": [1, 2]]
  let o2 = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o2?.heart.kindness == 90 && o2?.heart.feeling == .calm && o2?.heart.hours.count == 24, "a half-written or newer heart keeps what it can read")
  ok(o2?.nature == o2?.trait, "with no leanings yet, his nature is the trait he hatched with")
  // leanings drift with how he's raised
  p.lean("pet"); ok(p.s.heart.leanings["shy"] == 60 && p.s.heart.lean == "shy", "leanings start from his birth trait")
  for _ in 0..<400 { p.pet() }
  ok(p.s.nature == .cuddly && p.s.journal.contains { $0.text.contains("cuddlier") }, "lots of pats make him cuddly, and the journal notices: \(p.s.nature)")
  ok(p.s.heart.kindness > 75, "being looked after raises kindness: \(Int(p.s.heart.kindness))")
  let k0 = p.s.heart.kindness; clock += 86400; p.tick(); ok(p.s.heart.kindness < k0 && p.s.heart.kindness > 55, "kindness eases back towards the middle each day")
  // feelings change, and not into the same one every time
  var seenFeelings = Set<Feeling>(); for _ in 0..<60 { clock += 90 * 60; p.s.food = 90; p.s.joy = 90; p.s.energy = 90; p.s.clean = 100; p.s.messes = []; p.s.asleep = false; p.s.sick = false; p.tick(); seenFeelings.insert(p.feeling) }
  ok(seenFeelings.count >= 5, "his feelings wander: \(seenFeelings.map(\.rawValue).sorted())")
  p.feel(.calm, minutes: 600); p.s.heart.seen = clock; p.s.food = 5; p.s.asleep = false; for _ in 0..<8 { clock += 300; p.s.heart.seen = clock; p.s.food = 5; p.tick() }
  ok(p.feeling == .pouty, "left hungry while you're right there, he pouts")
  var forgiven: String?; p.s.food = 90; for _ in 0..<6 { if let l = p.patted() { forgiven = l } }
  ok(p.feeling == .cuddly && forgiven != nil, "a pout can be patted away: \(forgiven ?? "nil")")
  p.feel(.calm, minutes: 60); p.emit(.ate(.moonberry, loved: true)); ok([.smug, .bouncy].contains(p.feeling), "his favourite food makes him smug or bouncy")
  _ = p.recall("bomb", "bomb"); ok([.grumpy, .smug].contains(p.feeling), "a bomb leaves him grumpy (or smug about it)")
  ok(p.tagLine == p.feeling.tag || p.mood != .content && p.mood != .radiant, "the name tag shows how he feels when his needs are met")
  // songs
  ok(p.heard("Song A", "Band") == nil && p.s.heart.firstSong == "Song A\tBand", "remembers the first song you played him")
  for _ in 0..<4 { _ = p.heard("Song A", "Band") }; _ = p.heard("Song B", "Band")
  ok(p.s.heart.topSong?.name == "Song A" && p.s.heart.topSong?.plays == 5, "knows your most played song")
  var talk = ""; for _ in 0..<5 { talk = p.heard("Song B", "Band") ?? talk }; _ = p.heard("Song B", "Band")
  ok(p.s.heart.topSong?.name == "Song B" && !talk.isEmpty, "notices when a new song takes over: \(talk)")
  for i in 0..<400 { _ = p.heard("Filler \(i)", "X") }; ok(p.s.heart.songs.count <= 300 && p.s.heart.songs["Song A\tBand"] == 5 && p.s.heart.songs[p.s.heart.firstSong] != nil, "the song list stays small, keeping favourites and the first")
  // your hours
  let base = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: clock)!
  for d in 0..<14 { clock = base.addingTimeInterval(Double(d) * 86400); _ = p.seen(true); clock += 1800; _ = p.seen(true) }
  ok(p.s.heart.usualHours.contains(20) && p.s.heart.days >= 10, "learns when you're usually around: \(p.s.heart.usualHours)")
  clock = base.addingTimeInterval(14 * 86400); ok(p.seen(true) != nil, "says hello after a day away")
  clock += 3 * 86400; let hi = p.seen(true); ok(hi != nil && p.feeling == .pouty, "after days away he's missed you, and pouts a bit: \(hi ?? "nil")")
  ok(p.seen(false) == nil && p.seen(true) == nil, "only once")
  // what he says
  p.feel(.cheeky, minutes: 60); let lines = Heart.lines(p.s, .content)
  ok(lines.contains { Feeling.cheeky.lines.contains($0) } && lines.contains { $0.contains("Song B") } && lines.contains { $0.contains(p.s.nature.lately) }, "his chatter draws on his feeling, your songs and how he's changed")
  ok(Heart.describe(p.s).contains(p.s.nature.title.lowercased()) && Heart.describe(p.s).contains("cheeky"), "the chat model is told who he is")
  var said = Set<String>(); for _ in 0..<40 { said.insert(Brain.idle(.content, p.s)) }; ok(said.count >= 20, "idle chatter rarely repeats: \(said.count) different in 40")
  p.save(); let back = PetStore(folder: dir); ok(back.s.heart.songs["Song A\tBand"] == 5 && back.s.heart.lean == p.s.heart.lean && back.s.heart.days == p.s.heart.days, "the heart is saved")
}
