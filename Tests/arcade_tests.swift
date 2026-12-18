import Foundation

/// The five arcade games' rules: names, pay, achievements, tickets and saves. Called from tests.swift.
@MainActor func arcadeTests(_ ok: (Bool, String) -> Void) {
  let all = GameKind.allCases
  ok(GameKind.arcade.count == 5 && GameKind.arcade.allSatisfy(all.contains), "five arcade games are on the shelf")
  ok(Set(all.map(\.title)).count == all.count && all.allSatisfy { !$0.title.isEmpty && !$0.how.isEmpty }, "every game has its own name and how-to")
  ok(GameKind.arcade.allSatisfy { $0.arcadePay(0) == 0 && $0.arcadePay(40) > 0 && $0.arcadePay(80) >= $0.arcadePay(40) }, "pay is nothing for nothing and grows with score")
  ok(Set(Achievement.all.map(\.id)).count == Achievement.all.count, "achievement ids stay unique")
  ok(GameKind.arcade.allSatisfy { g in g.arcadeGoal.map { goal in Achievement.all.contains { $0.id == goal.id } } ?? false }, "each arcade game has a reachable achievement")
  ok(all.allSatisfy { LanternArt.ticket($0).px.contains { $0 >> 24 > 0 } }, "every game draws a ticket")
  let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), p = PetStore(folder: dir); p.s.form = .wick
  let coins = p.s.coins, pay = p.finished(.wheresSqueak, score: 10)
  ok(pay == 40 && p.s.coins >= coins + 40 + 60, "Where's Squeak pays and unlocks at round 10 (\(p.s.coins - coins) coins)")
  ok(p.s.best["wheresSqueak"] == 10 && p.s.unlocked["squeak"] != nil && p.s.unlocked["arcade"] == nil, "best saved, not every game played yet")
  for g in all { _ = p.finished(g, score: 1) }
  ok(p.s.unlocked["arcade"] != nil, "scoring in every game earns Arcade regular")
  // An old save with only the first five games' bests still loads, and new bests ride in the same dictionary.
  var old = PetStore.freshEgg(); old.best = ["crumbRain": 12]
  let back = Save.read(try! JSONEncoder().encode(old))
  ok(back?.best["crumbRain"] == 12 && back?.best["boopPatrol"] == nil, "older saves load without the new games")
}
