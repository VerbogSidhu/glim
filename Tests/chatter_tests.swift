import Foundation

/// Glim's everyday chatter. Called from tests.swift.
@MainActor func chatterTests(_ ok: (Bool, String) -> Void) {
  typealias C = Chatter
  C.keep = false; C.forget(); C.tune = nil; C.perched = false
  var s = Save(); s.form = .flicker; s.name = "Glim"
  let cal = Calendar.current, noon = cal.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 13, minute: 5))!
  let rain = Outside(sky: .rain, temp: 2, day: true, wind: 40)
  let every = C.topics(s, .content, noon, weather: rain).flatMap(\.lines)
  ok(every.count >= 240, "lots to say on an ordinary afternoon: \(every.count) lines")
  var all = Set(every)
  for m in [Mood.hungry, .bored, .tired, .grubby, .lonely, .sick, .asleep] { all.formUnion(C.topics(s, m, noon).flatMap(\.lines)) }
  for h in stride(from: 0, to: 24, by: 2) { all.formUnion(C.time(s, cal.date(bySettingHour: h, minute: 0, second: 0, of: noon)!)) }
  for f in Feeling.allCases { all.formUnion(C.feeling(f)) }; for t in Trait.allCases { all.formUnion(C.nature(t)) }; for f in Form.allCases { all.formUnion(C.form(f, s)) }; for r in Room.allCases { all.formUnion(C.room(r)) }
  for g in ["Rock", "Pop", "Jazz", "Electronic", "Hip-Hop/Rap", "Classical", "Country", "Metal", "Lo-fi", "K-Pop", "R&B/Soul"] { all.formUnion(C.music("Song", "Band", g, s)) }
  ok(all.count >= 500, "over 500 different lines in all: \(all.count)")
  ok(all.allSatisfy { !$0.isEmpty && !$0.contains("{") && $0.count <= 92 }, "every line fits a speech bubble: \(all.filter { $0.count > 92 }.prefix(2))")
  typealias M = C.More
  var more = M.idle + M.thoughts + M.you + M.pretend + M.jokes + M.quiet + M.perch + M.sleep
  for h in 0..<24 { more += M.time(h) }; for d in 1...7 { more += M.weekday(d) }; for x in [Season.spring, .summer, .autumn, .winter] { more += M.season(x) }
  for f in Feeling.allCases { more += M.feeling(f) }; for t in Trait.allCases { more += M.nature(t) }; for r in Room.allCases { more += M.room(r) }
  for m in [Mood.hungry, .bored, .tired, .grubby, .lonely, .sick] { more += M.needs(m) }
  for k in [Sky.clear, .cloudy, .fog, .drizzle, .rain, .snow, .storm] { more += M.sky(Outside(sky: k, temp: 12, day: true, wind: 5)) }
  ok(Set(more).count >= 340 && more.allSatisfy { !$0.isEmpty && $0.count <= 92 && !$0.contains(":3") }, "a second helping of \(Set(more).count) lines, in his own voice, that fit a bubble")
  ok(every.count >= 400, "and an ordinary afternoon has plenty more now: \(every.count)")
  ok(C.jokes.count >= 30, "knows \(C.jokes.count) jokes")

  var picked: [String] = [], topics: [String] = []
  for _ in 0..<150 { if let l = C.line(s, .content, noon, weather: rain) { picked.append(l); topics.append(C.lastTopic ?? "") } }
  ok(Set(picked).count == picked.count, "150 lines in a row without a single repeat")
  ok(zip(topics, topics.dropFirst()).allSatisfy { $0 != $1 }, "never on the same topic twice running")
  ok(Set(topics).count >= 10, "wanders across \(Set(topics).count) topics")

  ok(C.topics(s, .dim, noon).isEmpty && C.line({ var e = s; e.form = .egg; return e }(), .content, noon) == nil, "a dim lantern or an egg says nothing")
  ok(C.topics(s, .asleep, noon).map(\.name) == ["sleep"] && C.topics(s, .sick, noon).map(\.name) == ["sick"], "asleep he only sleep-talks, sick he only feels sick")
  ok(C.topics(s, .hungry, noon).first { $0.name == "needs" }!.weight > C.topics(s, .hungry, noon).first { $0.name == "time" }!.weight && C.topics(s, .hungry, noon).first { $0.name == "jokes" } == nil, "when he needs something he mostly says so, and doesn't joke")

  C.tune = ("Moonlight Drive", "The Lanterns", "Jazz")
  let mus = C.topics(s, .content, noon).first { $0.name == "music" }?.lines ?? []
  ok(mus.contains { $0.contains("Moonlight Drive") } && mus.contains { $0.contains("The Lanterns") } && mus.contains { $0.contains("Jazz") }, "talks about what's playing, who it's by and what kind it is")
  s.heart.songs = ["Moonlight Drive\tThe Lanterns": 9]; ok(C.music("Moonlight Drive", "The Lanterns", "", s).contains("OUR SONG! Our song is on!"), "knows when it's our song")
  C.tune = nil; ok(C.topics(s, .content, noon).contains { $0.name == "quiet" } && !C.topics(s, .content, noon).contains { $0.name == "music" }, "notices when nothing's playing")
  C.perched = true; ok(C.topics(s, .content, noon).contains { $0.name == "perch" }, "knows when he's sitting on a window"); C.perched = false

  let ago = { (h: Double) in noon.addingTimeInterval(-h * 3600) }
  ok(C.when(ago(0.5), noon) == "a little while ago" && C.when(ago(2), noon) == "earlier" && C.when(ago(0.01), noon) == nil, "earlier today")
  let morning = cal.date(bySettingHour: 9, minute: 0, second: 0, of: noon)!, evening = cal.date(bySettingHour: 18, minute: 0, second: 0, of: noon)!
  ok(C.when(morning, evening) == "this morning" && C.when(ago(14), noon) == "last night" && C.when(ago(26), noon) == "yesterday" && C.when(ago(60), noon) == nil, "this morning, last night, yesterday, and not further back")
  C.noted(.ate(.toast, loved: true), at: ago(2)); C.noted(.trick(.backflip, nailed: true), at: ago(20)); C.noted(.knock(.fennel), at: ago(80)); C.noted(.petted, at: noon)
  let cb = C.callbacks(s, noon)
  ok(cb.contains { $0.contains("toast earlier") } && cb.contains { $0.contains("backflip yesterday") }, "brings up the toast from earlier and yesterday's backflip")
  ok(!cb.contains { $0.contains("Fennel") } && !cb.contains { $0.contains("pats from") }, "but not a visit three days ago, or a pat this second")
  C.noted(.ate(.pudding, loved: false), at: ago(1)); ok(C.moments.filter { $0.kind == "ate" }.count == 1 && C.callbacks(s, noon).contains { $0.contains("pudding") } && !C.callbacks(s, noon).contains { $0.contains("toast") }, "remembers only the latest of each thing")
  s.life.day = PetStore.stamp(noon); s.life.counts = ["pet": 14, "meal": 4]
  ok(C.callbacks(s, noon).contains { $0.contains("14 times today") } && C.callbacks(s, noon).contains { $0.contains("4 snacks") }, "counts today's pats and snacks")

  C.forget(); var said = Set<String>(); for _ in 0..<60 { said.insert(Brain.idle(.content, s)) }
  ok(said.count >= 45, "his idle chatter barely repeats now: \(said.count) different in 60")
  C.forget()
}
