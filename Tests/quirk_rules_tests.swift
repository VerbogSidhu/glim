import Foundation

/// The very specific things Glim notices: lines, memory, cooldowns and the little counters. Called from tests.swift.
@MainActor func quirkTests(_ ok: (Bool, String) -> Void) {
  QuirkBook.keep = false
  let all = Quirk.allCases
  ok(all.allSatisfy { !$0.lines.isEmpty && $0.rest > 0 }, "every quirk has lines and a rest")
  let every = all.flatMap { $0.lines + $0.again + ($0.first.map { [$0] } ?? []) }
  ok(!every.contains { $0.contains(":3") || $0.lowercased().contains("nya") || $0.contains("~") }, "no :3s: these are in his old voice")
  ok(every.allSatisfy { $0.count <= 110 }, "lines stay short enough for his bubble")
  ok(Set(every).count == every.count, "no line is used twice")
  ok(Quirk.app("com.apple.Calculator") == .calculator && Quirk.app("com.apple.Safari") == nil && Set(Quirk.apps.values).allSatisfy(\.isApp) && !Quirk.capsLock.isApp, "odd apps are matched by bundle id, common ones are left to Perch")

  var b = QuirkBook(), t = Date(timeIntervalSince1970: 1_800_000_000); let cal = Calendar(identifier: .gregorian)
  let first = b.say(.calculator, t, cal: cal, roll: { _ in 0 })
  ok(first == Quirk.calculator.first, "the first time ever is a discovery: \(first ?? "nil")")
  ok(b.say(.calculator, t + 60, cal: cal) == nil && b.resting(.calculator, t + 60), "and he won't bring it up again a minute later")
  let second = b.say(.calculator, t + Quirk.calculator.rest + 1, cal: cal, roll: { _ in 1 })
  ok(second?.contains("2") == true || Quirk.calculator.again.map { $0.replacingOccurrences(of: "{n}", with: "2") }.contains(second ?? ""), "later the same day he says it's happened again: \(second ?? "nil")")
  ok(b.today(.calculator, t + Quirk.calculator.rest + 1, cal) == 2 && b.pages["calculator"]?.count == 2, "counts today and ever")
  let nextDay = b.say(.calculator, t + 86400 * 2, cal: cal, roll: { _ in 0 })
  ok(nextDay.map(Quirk.calculator.lines.contains) == true && b.today(.calculator, t + 86400 * 2, cal) == 1, "a new day starts the count over: \(nextDay ?? "nil")")

  var c = QuirkBook(), said: [String] = [], at = t
  for _ in 0..<12 { at += Quirk.essay.rest + 86400; if let l = c.say(.essay, at, n: 17, cal: cal, roll: { _ in 0 }) { said.append(l) } }
  ok(said.count == 12 && zip(said, said.dropFirst()).allSatisfy { $0 != $1 }, "never the same line twice running")
  ok(said.contains { $0.hasPrefix("17 minutes") } && !said.contains { $0.contains("{") }, "blanks are filled in")
  var d = QuirkBook(); let drive = d.say(.driveIn, t, fill: ["name": "PHOTOS 2019"], cal: cal)
  ok(drive?.contains("\"PHOTOS 2019\"") == true, "the drive gets named: \(drive ?? "nil")")
  let longHaul = d.say(.longHaul, t, n: 3, fill: ["app": "Xcode", "time": "9:14 AM"], cal: cal) ?? ""
  ok(longHaul.contains("Xcode") && !longHaul.contains("{"), "the app gets named: \(longHaul)")
  let saved = try! JSONDecoder().decode(QuirkBook.self, from: JSONEncoder().encode(d)); ok(saved == d, "the book saves and loads")

  ok(QuirkRules.frenzy([1, 3, 5, 7, 9, 11, 13, 15], now: 20) && !QuirkRules.frenzy([1, 3, 5, 7, 9, 11, 13], now: 20) && !QuirkRules.frenzy([1, 3, 5, 7, 9, 11, 13, 15], now: 60), "eight hops in 25 seconds is a frenzy")
  ok(QuirkRules.copyingLots([0, 10, 20, 30, 40, 50], now: 60) && !QuirkRules.copyingLots([0, 10, 20, 30, 40, 50], now: 200), "six copies in 90 seconds")
  var run = 0.0; for g in [0.5, 3, 12, 19, 1] { run = QuirkRules.streak(run, gap: g, dt: 1, grace: 20) }; ok(run == 5, "short pauses don't break a streak")
  ok(QuirkRules.streak(300, gap: 25, dt: 1, grace: 20) == 0, "a long one does")
  ok(QuirkRules.uptimeDays(13.9 * 86400) == nil && QuirkRules.uptimeDays(15.2 * 86400) == 15, "two weeks up before he mentions a restart")
  ok(QuirkRules.lowDisk(7_400_000_000) == 7 && QuirkRules.lowDisk(40_000_000_000) == nil, "under 10 GB free is low")
  ok(QuirkRules.crossedHalf(from: 51, to: 50, charging: false) && !QuirkRules.crossedHalf(from: 51, to: 50, charging: true) && !QuirkRules.crossedHalf(from: 50, to: 49, charging: false) && !QuirkRules.crossedHalf(from: nil, to: 50, charging: false), "half battery only on the way down")
  ok(QuirkRules.smallHours(3) && !QuirkRules.smallHours(5) && !QuirkRules.smallHours(23), "small hours are 2 to 5")
  var g = cal; g.timeZone = TimeZone(identifier: "UTC")!
  let fri = g.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 18, minute: 2))!, thu = g.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 18, minute: 2))!
  ok(QuirkRules.fridayEvening(fri, g) && !QuirkRules.fridayEvening(thu, g) && !QuirkRules.fridayEvening(fri.addingTimeInterval(-3600), g), "Friday after half five")
  let noon = g.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 12, minute: 0))!
  ok(QuirkRules.lunchWindow(noon, g) == (true, false) && QuirkRules.lunchWindow(noon.addingTimeInterval(9000), g) == (false, true), "lunch is 11:30 to 2:30, asked just after")
}
