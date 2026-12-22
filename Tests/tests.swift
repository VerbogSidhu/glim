import Foundation
@main struct T { @MainActor static func main() {
  var fails = 0
  Chatter.keep = false; Feature.keep = false // never write test chatter or switches into real preferences
  func ok(_ c: Bool, _ m: String) { print(c ? "pass" : "FAIL", m); if !c { fails += 1 } }
  let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
  let p = PetStore(folder: dir); var clock = Date(); p.now = { clock }; p.s.lastTick = clock
  ok(p.s.form == .egg, "starts as an egg")
  clock += 61; p.tick(); ok(p.s.form == .spark, "hatches after a minute")
  ok(p.dailyGift() == 25, "daily gift"); ok(p.dailyGift() == nil, "gift only once a day")
  for _ in 0..<61 { clock += 60; p.tick() }; ok(p.s.form == .wick, "spark becomes wick after an hour")
  let f0 = p.s.food; p.feed(.riceball); ok(p.s.food > f0 && p.s.pantry["riceball"] == 1, "feeding works and uses stock")
  p.s.food = 99; p.feed(.riceball); ok(p.s.pantry["riceball"] == 1, "refuses when full, keeps stock")
  p.s.coins = 3; ok(!p.buyFood(.pudding) && p.s.coins == 3, "cannot overspend")
  p.s.coins = 100; ok(p.pick(Hat.bow) && p.s.worn == [.bow] && p.s.coins == 60, "buys and wears hat"); _ = p.pick(Hat.bow); ok(p.s.worn.isEmpty && p.s.coins == 60, "toggles hat free")
  p.s.hats += [.scarf, .crown, .party, .shades, .goggles]; for h in [Hat.scarf, .crown, .shades, .bow] { _ = p.pick(h) }
  ok(Set(p.s.worn) == [.scarf, .crown, .shades, .bow], "wears a scarf, a hat, sunglasses and a bow at once")
  _ = p.pick(Hat.party); _ = p.pick(Hat.goggles); ok(Set(p.s.worn) == [.scarf, .party, .goggles, .bow] && p.s.coins == 60, "a second hat swaps out the first")
  ok(Hat.dressed(p.s.worn).map(\.slot) == [.neck, .head, .face, .clip], "drawn back to front"); p.undress(); ok(p.s.worn.isEmpty, "takes everything off")
  var old = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(Save())) as! [String: Any]; old["hat"] = "crown"; old["worn"] = nil
  let moved = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(moved?.worn == [.crown] && moved?.hat == nil, "an old save's one hat carries over")
  clock += 86400 * 3; p.tick(); ok(!p.s.dim && p.s.food >= 12, "three days away does not dim it")
  ok(p.s.form.isAdult || p.s.form == .flicker, "grows while away: \(p.s.form)")
  p.save(); let q = PetStore(folder: dir); ok(q.s.form == p.s.form && q.s.name == p.s.name && q.s.hats.contains(.bow) && q.s.worn.isEmpty, "save round trip")
  p.s.health = 0.01; p.s.sick = true; p.s.asleep = false; for _ in 0..<3 { clock += 200; p.tick() }; ok(p.s.dim, "goes dim at zero health")
  for _ in 0..<15 { p.pet() }; ok(!p.s.dim, "petting rekindles")
  p.s.form = .flicker; p.s.growth = 2459.9; p.s.careSum = 90; p.s.careTime = 1; p.s.bond = 80; p.s.playPoints = 40; p.s.focusPoints = 60
  ok(p.adultForm() == .nova, "nova path"); p.s.bond = 10; p.s.focusPoints = 90; ok(p.adultForm() == .moonmoth, "moonmoth path")
  p.s.focusPoints = 0; p.s.playPoints = 70; ok(p.adultForm() == .ember, "ember path"); p.s.playPoints = 0; ok(p.adultForm() == .beacon, "beacon path"); p.s.careSum = 30; ok(p.adultForm() == .gloam, "gloam path")
  p.startFocus(25); ok(!p.checkFocus(), "focus running"); clock += 1501; let c = p.s.coins; ok(p.checkFocus() && p.s.coins >= c + 25 && !p.checkFocus(), "focus pays once")
  p.s.form = .beacon; p.s.coins = 77; p.newGeneration(); ok(p.s.form == .egg && p.s.coins == 77 && p.s.album.count == 1 && p.s.generation == 2, "new generation keeps belongings")
  // a save that can't be read: set aside, and back to the newest copy that can
  func files(_ d: URL) -> [String] { ((try? FileManager.default.contentsOfDirectory(atPath: d.path)) ?? []).sorted() }
  let b1 = dir.appendingPathComponent("lost"), junk = Data("junk".utf8); try! FileManager.default.createDirectory(at: b1, withIntermediateDirectories: true); try! junk.write(to: b1.appendingPathComponent("glim.json"))
  let r = PetStore(folder: b1); ok(r.s.form == .egg && r.trouble == .lost && files(b1).contains { $0.hasPrefix("glim-unreadable") }, "unreadable save is set aside")
  r.save(); ok(files(b1.appendingPathComponent("backups")).isEmpty && Save.read(try! Data(contentsOf: b1.appendingPathComponent("glim.json"))) != nil, "an unreadable save isn't kept as a backup, and the new egg saves")
  let b2 = dir.appendingPathComponent("backed"), kept = b2.appendingPathComponent("backups"), live = b2.appendingPathComponent("glim.json"); var bt = Date()
  let k1 = PetStore(folder: b2); k1.now = { bt }; ok(k1.trouble == nil, "a first egg is no trouble"); k1.s.coins = 1; k1.save(); ok(files(kept).isEmpty, "nothing to back up before the first save")
  for i in 2...12 { bt += 86400; k1.s.coins = i; k1.save(); k1.s.coins += 100; k1.save() }
  ok(files(kept).count == 7 && files(kept).last == "glim-\(PetStore.stamp(bt)).json", "one backup a day, the last seven kept")
  try! junk.write(to: live); try! junk.write(to: kept.appendingPathComponent(files(kept).last!))
  let k2 = PetStore(folder: b2); ok(k2.s.coins == 110 && k2.trouble == .restored(PetStore.stamp(bt - 86400)), "comes back from the newest backup that opens")
  ok((try? Data(contentsOf: b2.appendingPathComponent(files(b2).first { $0.hasPrefix("glim-unreadable") } ?? ""))) == junk, "and the broken one is kept as it was")
  k2.save(); ok(PetStore(folder: b2).s.coins == 110 && PetStore(folder: b2).trouble == nil, "a restored save carries on as normal")
  let b3 = dir.appendingPathComponent("stuck"); try! FileManager.default.createDirectory(at: b3, withIntermediateDirectories: true); try! junk.write(to: b3.appendingPathComponent("glim.json"))
  try! FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: b3.path); let k3 = PetStore(folder: b3); try! FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: b3.path)
  k3.s.coins = 999; k3.save(); ok(k3.trouble == .stuck && (try! Data(contentsOf: b3.appendingPathComponent("glim.json"))) == junk, "never writes over a save it couldn't set aside")
  // the daily gift, for a Glim who's never quit
  let g1 = PetStore(folder: dir.appendingPathComponent("gift")); var gt = Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 10, hour: 12))!; g1.now = { gt }
  for _ in 0..<7 { _ = g1.dailyGift(); _ = g1.dailyGift(); gt += 86400 }; ok(g1.s.streak == 7 && g1.s.unlocked["streak7"] != nil, "seven days running, without a relaunch")
  gt -= 2 * 86400; let gc = g1.s.coins; ok(g1.dailyGift() == nil && g1.s.coins == gc && g1.s.streak == 7, "flying west doesn't pay twice or break the streak")
  g1.s.lastVisit = "2031-01-01"; ok(g1.dailyGift() != nil, "a clock that was years ahead doesn't stop gifts for good")
  // full screen
  let desk = CGRect(x: 0, y: 0, width: 1710, height: 1107), bar = FullScreen.Window(layer: FullScreen.menuBar, rect: CGRect(x: 0, y: 0, width: 1710, height: 34)), big = FullScreen.Window(layer: 0, rect: CGRect(x: 0, y: 34, width: 1710, height: 1073))
  ok(!FullScreen.fills(desk, [bar, big]) && FullScreen.fills(desk, [big]), "a zoomed window isn't full screen, the same one without a menu bar is")
  ok(!FullScreen.fills(desk, []) && !FullScreen.fills(desk, [.init(layer: 0, rect: CGRect(x: 0, y: 34, width: 855, height: 1073))]) && !FullScreen.fills(desk, [.init(layer: 20, rect: desk)]) && !FullScreen.fills(desk, [.init(layer: 0, rect: desk, mine: true)]), "nor is an empty desktop, half a screen, the Dock's overlays or Glim himself")
  let side = CGRect(x: 1710, y: 0, width: 1920, height: 1080); ok(FullScreen.fills(side, [bar, .init(layer: 0, rect: side)]) && !FullScreen.fills(desk, [bar, .init(layer: 0, rect: side)]), "each screen on its own")
  // Life
  let d2 = dir.appendingPathComponent("b"), q2 = PetStore(folder: d2); q2.now = { clock }; q2.s.lastTick = clock; q2.s.form = .wick; q2.s.growth = 100; q2.s.energy = 90; q2.s.coins = 100
  func wait(_ m: Int) { for _ in 0..<m { clock += 60; q2.tick() } }
  ok(q2.plant(0, .glowcap) && q2.s.life.seeds["glowcap"] == 1 && !q2.plant(0, .glowcap), "plants once per pot"); wait(10); ok(!q2.ripe(0) && q2.harvest(0) == 0, "cannot pick early"); wait(11); ok(q2.ripe(0), "watered glowcap ripens in 20 minutes")
  let got = q2.harvest(0); ok((2...3).contains(got) && q2.s.pantry["glowcap"] == got && q2.s.life.plots[0].crop == nil, "harvest fills pantry")
  q2.s.life.seeds["moonbean"] = 1; _ = q2.plant(1, .moonbean); wait(100); let dry = q2.s.life.plots[1].grown; ok(dry > 70 && dry < 78, "dry pots grow slower (\(Int(dry)))")
  q2.s.pantry = ["moonberry": 2, "toast": 1, "carrot": 1]; let pie = q2.cook(.toast, .moonberry); ok(pie?.0 == .berrypie && pie?.isNew == true && q2.s.pantry["toast"] == 0 && q2.s.pantry["berrypie"] == 1, "cooks a recipe in either order")
  ok(q2.cook(.toast, .moonberry) == nil, "no cooking without stock"); ok(q2.cook(.carrot, .moonberry)?.0 == .mysterymush, "odd pairs make mush")
  let pairs = Food.dishes.compactMap(\.recipe); ok(Set(pairs).count == pairs.count && pairs.count == 21, "recipes are distinct")
  q2.s.energy = 90; q2.s.food = 80; q2.depart(.mosswood); ok(q2.away, "departs"); let m = q2.s.meals; q2.s.pantry["toast"] = 1; q2.feed(.toast); q2.wash(); ok(q2.s.meals == m, "no care while away")
  wait(16); ok(!q2.away && q2.s.life.trips == 1 && q2.s.life.postcards.count == 1 && q2.s.life.finds.count == 1, "comes home with a souvenir and postcard")
  q2.s.energy = 90; q2.s.food = 80; q2.depart(.quietmoon); q2.callHome(); ok(!q2.away && q2.s.life.trips == 1, "called home early earns nothing")
  q2.s.energy = 10; q2.s.asleep = true; q2.s.lastTick = clock; clock = clock.addingTimeInterval(600); q2.tick(); ok(q2.s.energy > 55 && q2.s.energy < 65, "ten minutes of sleep is half a candle"); q2.s.asleep = false
  q2.s.energy = 100; for _ in 0..<8 { q2.practise(.spin) }; ok(q2.knows(.spin), "practice masters a trick")
  q2.s.form = .spark; q2.depart(.mosswood); ok(!q2.away, "babies stay home"); q2.s.form = .wick
  q2.s.life.day = PetStore.stamp(clock); q2.s.life.wishes = ["bath", "cook", "ball"]; q2.s.life.counts = [:]; q2.s.life.granted = []; let w = Wish.all.first { $0.id == "bath" }!; ok(!q2.isReady(w), "wish starts unmet"); q2.wash(); ok(q2.isReady(w), "wish becomes ready"); let c0 = q2.s.coins; q2.grant(w); q2.grant(w); ok(q2.s.coins == c0 + 10, "wish pays once")
  clock += 86400; q2.tick(); ok(q2.s.life.counts.isEmpty && q2.s.life.wishes.count == 3, "wishes renew daily")
  q2.s.life.visitor = .button; let c1 = q2.s.coins; ok(q2.greet() != nil && q2.s.coins >= c1 + 20 && q2.greet() == nil, "visitor gives one gift")
  q2.save(); ok(PetStore(folder: d2).s.life.trips == 1, "new life saves and loads")
  let n = 20000, rolls = (0..<n).map { BallKind.roll((Double($0) + 0.5) / Double(n)) }
  ok(rolls.filter { $0 == .bomb }.count == n / 100, "one ball in a hundred is a bomb")
  ok(BallKind.jokes.count == 13 && BallKind.jokes.filter { $0 != .bomb }.allSatisfy { k in abs(rolls.filter { $0 == k }.count - n * 3 / 200) <= 1 }, "the other jokes are one and a half in a hundred each")
  ok(BallKind.bombChoices.allSatisfy { b in let r = (0..<n).map { BallKind.roll((Double($0) + 0.5) / Double(n), bomb: b) }; return abs(r.filter { $0 == .bomb }.count - n * b / 100) <= 1 && (b > 0 || !r.contains(.bomb)) }, "the bomb chance setting is honoured, Never and Always included")
  ok(Save().bombChance == 1 && Save.read(try! JSONEncoder().encode(Save()))?.bombChance == 1, "bomb chance starts at 1%")
  ok(Set((0..<13).map { _ in BallKind.deal() }).count == 13, "Option deals every joke before repeating")
  for k in BallKind.allCases { q2.met(k); q2.met(k) }; ok(q2.s.life.jokes.count == 13 && q2.s.unlocked["jokes"] != nil, "meeting every odd ball earns the award")
  // remembering odd things
  let d9 = dir.appendingPathComponent("mem"), q9 = PetStore(folder: d9); var c9 = clock; q9.now = { c9 }
  ok(q9.recall("bomb", "bomb", chance: 1) == nil, "nothing to say about the first bomb")
  c9 += 60; let again = q9.recall("bomb", "bomb", chance: 1)
  ok(again != nil && q9.s.life.memories["bomb"]?.count == 2 && q9.s.life.memories["bomb"]?.today == 2, "the second bomb soon after gets a callback: \(again ?? "nil")")
  _ = q9.recall("paint", "paint ball", note: "teal"); c9 += 5 * 86400; let older = q9.recall("paint", "paint ball", note: "pink", noted: "Last time I came out {}.", chance: 1)
  ok(older != nil && q9.s.life.memories["paint"]?.note == "pink" && q9.s.life.memories["paint"]?.today == 1, "days later it's been a while, and the colour is kept: \(older ?? "nil")")
  ok(q9.musing() != nil, "he can bring up old times")
  let back = Save.read(try! JSONEncoder().encode(q9.s)); ok(back?.life.memories["bomb"]?.count == 2, "memories are saved")
  personalityTests(ok); voiceTests(ok); chatterTests(ok); songTalkTests(ok)
  collectionTests(ok); arcadeTests(ok); dreamTests(ok); photoTests(ok); tasteTests(ok); featureTests(ok); quirkTests(ok); plantTests(ok); recapTests(ok); doodleTests(ok); momentTests(ok); releaseTests(ok); songQuizTests(ok); lateNightTests(ok); diaryTests(ok); poemTests(ok); fortuneTests(ok); letterTests(ok); songOfDayTests(ok); speechTests(ok); focusTests(ok); decideTests(ok); questionTests(ok)
  var dressed = Save(); dressed.worn = [.crown, .shades, .scarf]
  ok(Brain.context(dressed).contains { $0.contains("Fashion") || $0.contains("outfit") } && Brain.context(dressed).contains { $0.contains("cool") || $0.contains("Can't see") }, "what he's wearing gives him things to say")

  // finding the beat
  for bpm in [72.0, 100, 124, 150] {
    let b = BeatTracker(); for i in 0..<1200 { let (l, a) = BeatTracker.fakeSong(i, bpm: bpm, start: 0.31); b.feed(low: l, all: a) }
    let t = Double(b.frames) / 100 - 0.31, q = t / (60 / bpm), real = q - q.rounded(.down), off = abs((b.phase() ?? 9) - real)
    ok(abs((b.bpm ?? 0) - bpm) < 2 && min(off, 1 - off) < 0.08 && b.confidence > 0.3, "hears \(Int(bpm)) a minute as \(String(format: "%.1f", b.bpm ?? -1)), on the beat")
  }
  let hush = BeatTracker(); for _ in 0..<600 { hush.feed(low: 0, all: 0) }
  ok(hush.bpm == nil || hush.confidence < 0.12, "silence has no beat")

  // timed lyrics (made-up words only)
  let lrc = Lyrics.parse(Lyrics.sample)
  ok(lrc.count == 10 && lrc.first?.at == 5 && lrc.last?.at == 77 && !lrc.contains { $0.text.hasPrefix("[") }, "reads timed lines, repeats included, tags skipped")
  let chorus = Lyrics.picks(lrc, count: 3)
  ok(chorus.count == 3 && Set(chorus.map(\.text)).count == 1 && chorus.map(\.at) == [16, 41, 72], "sings the chorus, spread through the song")
  ok(Lyrics.picks(Lyrics.parse("[00:20.00] just once\n[00:50.00] and again different"), count: 2).count == 2 && Lyrics.parse("no times here").isEmpty, "copes with no chorus, and with no timings")

  // version numbers, for the updater
  ok(Version("v1.0.1")! > Version("1.0")! && Version("1.10.0")! > Version("1.9.9")! && Version("v2")! == Version("2.0.0")! && Version("1.0")! < Version("v1.0.1")!, "newer versions are newer")
  ok(Version("beta") == nil && Version("") == nil && Version("1..2") == nil, "nonsense isn't a version")

  // Cider and Last.fm replies
  let cj = #"{"status":"ok","info":{"name":"Song A","artistName":"Band","albumName":"LP","genreNames":["Rock","Music"],"durationInMillis":200500,"currentPlaybackTime":12.5,"playParams":{"id":"123"},"artwork":{"url":"https://x/{w}x{h}bb.jpg"}}}"#
  let cs = Cider.parse(Data(cj.utf8)); ok(cs?.name == "Song A" && cs?.artist == "Band" && cs?.genre == "Rock" && cs?.length == 200.5 && cs?.position == 12.5 && cs?.id == "123" && cs?.artwork?.absoluteString == "https://x/300x300bb.jpg", "reads what Cider is playing")
  ok(cs?.asPlayerInfo["Total Time"] as? Double == 200_500 && cs?.asPlayerInfo["Player State"] as? String == "Paused", "Cider's song reads like Music's")
  ok(Cider.parse(Data(#"{"status":"ok","info":{}}"#.utf8)) == nil && Cider.parse(Data("nope".utf8)) == nil, "nothing loaded in Cider is no song")

  // random happenings
  var deck = HappeningDeck(); var seen: [Happening] = []
  for i in 0..<400 { if let h = deck.draw(at: Double(i) * 300, night: i % 2 == 0) { seen.append(h) } }
  ok(Set(seen).count > 18, "the deck gets round most happenings (\(Set(seen).count) of \(Happening.allCases.count))")
  ok(!zip(seen, seen.dropFirst()).contains { $0 == $1 }, "never the same one twice in a row")
  let gaps = Happening.allCases.compactMap { h -> Bool? in let at = seen.indices.filter { seen[$0] == h }.map { Double($0) * 300 }; return at.count > 1 ? zip(at, at.dropFirst()).allSatisfy { $1 - $0 >= h.cooldown * 60 } : nil }
  ok(!gaps.isEmpty && !gaps.contains(false), "waits out each cooldown")
  ok(seen.filter { $0.kind == .rare }.count < seen.filter { $0.kind == .antic }.count / 2, "rare things stay rare")
  var deck2 = HappeningDeck(); deck2.record(.whale, at: 0); ok(deck2.odds(.whale, at: 600, night: true) == 0 && deck2.odds(.firefly, at: 600, night: false) == 0 && deck2.odds(.kitty, at: 600, night: false, low: false) == 0 && deck2.odds(.stare, at: 600, night: false) > 0, "cooldowns, night-only and floor-only")
  ok(deck2.odds(.golden, at: 4 * 3600, night: false) > deck2.odds(.golden, at: 600, night: false), "the longer without something rare, the likelier")
  let rainyMidnight = Now(hour: 0, sky: .rain); ok(Happening.telly.fits(rainyMidnight) && Happening.puddle.fits(rainyMidnight) && Happening.hiddenhour.fits(rainyMidnight) && !Happening.puddle.fits(Now(sky: .clear)) && !Happening.hiddenhour.fits(Now(hour: 1)) && !Happening.puddle.fits(Now(low: false, sky: .rain)), "weather and hour moments wait for their moment")
  ok(Happening.howl.fits(Now(hour: 22, moon: 0.51)) && !Happening.howl.fits(Now(hour: 22, moon: 0.2)) && Happening.doodle.fits(Now(feeling: .cheeky)) && !Happening.doodle.fits(Now()) && Happening.cocoa.fits(Now(temp: -3)) && !Happening.cocoa.fits(Now()), "full moons, moods and cold days")
  var deck3 = HappeningDeck(); let quiet = (0..<300).compactMap { deck3.draw(at: Double($0) * 300, now: Now(hour: 15)) }; ok(Double(quiet.filter { $0.kind == .nod }.count) < Double(quiet.count) * 0.08, "the winks stay rare")
  ok(Chances.time(hour: 23, minute: 11)?.0 == .wish && Chances.time(hour: 13, minute: 37)?.0 == .leet && Chances.time(hour: 15, minute: 33)?.0 == .sametime && Chances.time(hour: 21, minute: 21)?.0 == .mirrortime && Chances.time(hour: 12, minute: 21)?.0 == .palindrome && Chances.time(hour: 9, minute: 41) == nil, "notices special clock readings")
  ok(Chances.date(month: 2, day: 22, dayOfYear: 53) == .twosday && Chances.date(month: 9, day: 13, dayOfYear: 256) == .devday && Chances.date(month: 7, day: 7, dayOfYear: 188) == .doubleday && Chances.date(month: 7, day: 8, dayOfYear: 189) == nil, "notices special dates")
  ok(Chances.song("Fly Me to the Moon", night: true, wet: false) == "moon" && Chances.song("Fly Me to the Moon", night: false, wet: false) == nil && Chances.song("Here Comes the Rain Again", night: false, wet: true) == "rain+" && Chances.song("Stray Cat Strut", night: false, wet: false) == "cat" && Chances.song("Catalogue", night: false, wet: false) == nil, "notices what a song is called, by whole words")
  let cal = Calendar(identifier: .gregorian), d0 = cal.date(from: DateComponents(year: 2026, month: 3, day: 2, hour: 9))!
  ok(Chances.streak(last: "2026-03-01", count: 6, today: d0, cal: cal) == 7 && Chances.streak(last: "2026-03-02", count: 7, today: d0, cal: cal) == 7 && Chances.streak(last: "2026-02-20", count: 9, today: d0, cal: cal) == 1 && Chances.streak(last: "", count: 0, today: d0, cal: cal) == 1, "counts days in a row")
  ok(Chances.pats(from: 990, to: 1003) == 1000 && Chances.pats(from: 1003, to: 1100) == nil && Happening.allCases.filter { $0.kind == .chance }.allSatisfy { $0.weight == 0 }, "pat milestones, and chance moments never come from the deck")
  ok(Happening.raindrops.fits(Now(sky: .rain)) && !Happening.raindrops.fits(Now(sky: .snow)) && Happening.snowflakes.fits(Now(sky: .snow)) && Happening.foghorn.fits(Now(sky: .fog)) && !Happening.foghorn.fits(Now()) && Happening.shiver.fits(Now(temp: -1)) && !Happening.shiver.fits(Now()) && Happening.heatwave.fits(Now(temp: 31)) && !Happening.heatwave.fits(Now()), "little bits wait for their weather")
  ok(Happening.friday.fits(Now(hour: 16, weekday: 6)) && !Happening.friday.fits(Now(hour: 16, weekday: 5)) && !Happening.friday.fits(Now(hour: 16)) && Happening.monday.fits(Now(hour: 9, weekday: 2)) && Happening.elevenses.fits(Now(hour: 11)) && !Happening.elevenses.fits(Now(hour: 12)) && Happening.bedtime.fits(Now(hour: 22)) && Happening.stargaze.fits(Now(hour: 23)) && !Happening.stargaze.fits(Now(hour: 23, sky: .rain)) && !Happening.stargaze.fits(Now(hour: 13)), "and their hour and day")
  ok(Happening.stomp.fits(Now(feeling: .grumpy)) && !Happening.stomp.fits(Now(feeling: .calm)) && !Happening.zoomies.fits(Now(low: false)) && Happening.zoomies.fits(Now()), "stomps when cross, zoomies on the floor")
  var deck4 = HappeningDeck(); let bits = (0..<400).compactMap { deck4.draw(at: Double($0) * 300, now: Now(hour: 14)) }.filter { [.hum, .spin, .ponder, .sniff, .stretch, .bow, .hide, .rehearse, .sneezes, .echo, .statue, .sigh].contains($0) }; ok(Set(bits).count >= 10, "the deck gets round the little bits (\(Set(bits).count) of 12)")
  for k in Happening.allCases { _ = k.title }; ok(HappenArt.whale(1, left: true).w == 130 && HappenArt.kitty(1, pose: 2, left: false).w == 40, "happening pictures draw")

  // the world outside: weather, seasons, holidays, the moon
  let wj = #"{"current":{"temperature_2m":-2.4,"weather_code":73,"is_day":0,"wind_speed_10m":40.1}}"#
  let wx = Weatherman.parse(Data(wj.utf8)); ok(wx?.sky == .snow && wx?.temp == -2.4 && wx?.day == false && wx!.cold && wx!.windy && !wx!.wet, "reads Open-Meteo's weather")
  ok(Weatherman.parse(Data("{}".utf8)) == nil && Weatherman.parsePlace(Data(#"{"results":[{"latitude":51.5,"longitude":-0.12}]}"#.utf8))! == (51.5, -0.12) && Weatherman.parsePlace(Data(#"{"generationtime_ms":1}"#.utf8)) == nil, "finds a town, and copes with none")
  ok([0: Sky.clear, 3: .cloudy, 45: .fog, 53: .drizzle, 63: .rain, 81: .rain, 75: .snow, 86: .snow, 95: .storm].allSatisfy { Weatherman.sky(code: $0.key) == $0.value }, "weather codes become skies")
  ok(Weatherman.guessTown("America/Los_Angeles") == "Los Angeles" && Weatherman.guessTown("America/Argentina/Buenos_Aires") == "Buenos Aires" && Weatherman.guessTown("UTC") == "", "guesses the town from the time zone")
  ok(Weatherman.southern("Australia/Sydney") && !Weatherman.southern("Europe/London") && Weatherman.degrees(-2.4, us: false) == "-2°" && Weatherman.degrees(30, us: true) == "86°", "hemispheres and degrees")
  ok(Outside(sky: .clear, temp: 20, day: false, wind: 0).scene(hour: 22, summer: true) == .fireflies && Outside(sky: .storm, temp: 20, day: true, wind: 0).scene(hour: 12, summer: false) == .storm, "the window shows the real sky")
  ok(!Weatherman.lines(wx!).isEmpty && Weatherman.report(wx!).hasSuffix("snowing"), "has things to say about the weather")
  func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date { Calendar.current.date(from: DateComponents(year: y, month: m, day: d, hour: h))! }
  ok(Days.easter(2026) == (4, 5) && Days.easter(2027) == (3, 28) && Days.easter(2000) == (4, 23) && Days.easter(2038) == (4, 25), "works out Easter")
  ok(Days.holiday(day(2026, 12, 25)) == .christmas && Days.holiday(day(2027, 3, 28)) == .easter && Days.holiday(day(2026, 2, 13)) == .friday13 && Days.holiday(day(2026, 6, 21), south: true) == .longestNight && Days.holiday(day(2026, 7, 7)) == nil, "knows the special days")
  ok(Days.season(day(2026, 1, 10), south: false) == .winter && Days.season(day(2026, 1, 10), south: true) == .summer && Days.season(day(2026, 10, 1), south: false) == .autumn, "seasons flip south of the equator")
  ok(abs(Days.moon(Date(timeIntervalSince1970: 1_767_434_580)) - 0.5) < 0.03 && abs(Days.moon(Date(timeIntervalSince1970: 1_766_084_400)) - 0.5) > 0.45, "follows the moon")
  ok(Days.birthday(day(2024, 3, 3), day(2026, 3, 3)) == 2 && Days.birthday(day(2026, 3, 3), day(2026, 3, 3)) == nil && Days.together(day(2026, 1, 1), day(2026, 4, 11)) == 100, "remembers his birthday")
  ok(Days.lines(day(2026, 2, 14, 21), born: day(2025, 2, 14)).contains { $0.contains("birthday") } && Days.lines(day(2026, 2, 14)).contains { $0.contains("Valentine") }, "says something about today")
  let deco = PixelCanvas(SceneArt.w, SceneArt.h); Days.decorate(deco, date: day(2026, 2, 14), t: 3, born: day(2025, 2, 14)); ok((0..<SceneArt.w).contains { deco.alpha($0, 7) > 0 }, "decorates his room for the day")

  if CommandLine.arguments.count > 1, let data = FileManager.default.contents(atPath: CommandLine.arguments[1]), let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
    let v = Save.read(data); ok(v != nil && v!.coins == raw["coins"] as? Int && v!.form.rawValue == raw["form"] as? String && v!.meals == raw["meals"] as? Int && v!.best as NSDictionary == raw["best"] as? NSDictionary && v!.life.plots.count == 4, "existing save loads whole: \(v?.form.title ?? "nil"), \(v?.coins ?? -1) coins")
  }
  print(fails == 0 ? "ALL PASS" : "\(fails) FAILED")
}}
