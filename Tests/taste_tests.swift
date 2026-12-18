import Foundation

/// New foods, likes and dislikes, cravings and the new recipes. Called from tests.swift. (Not tastes.swift: on a case-insensitive Mac it would clash with Sources/Tastes.swift.)
@MainActor func tasteTests(_ ok: (Bool, String) -> Void) {
  let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), p = PetStore(folder: dir); var clock = Date(); p.now = { clock }
  p.s.form = .wick; p.s.asleep = false
  // old and newer saves
  var old = try! JSONSerialization.jsonObject(with: JSONEncoder().encode(Save())) as! [String: Any]; old["tastes"] = nil
  let o = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o != nil && o!.tastes.yuck == nil && o!.tastes.recipes.isEmpty, "a save from before tastes loads with none")
  old["tastes"] = ["likes": ["pancake", "a snack from the future"], "yuck": "space jelly", "cooked": 3, "new thing": true]
  let o2 = Save.read(try! JSONSerialization.data(withJSONObject: old)); ok(o2?.tastes.likes == [.pancake] && o2?.tastes.yuck == nil && o2?.tastes.cooked == 3, "a half-written or newer tastes keeps what it can read")
  // the food itself
  ok(Set(Food.allCases.map(\.title)).count == Food.allCases.count, "every food has its own name")
  ok(Food.treats.allSatisfy { $0.price > 0 } && Food.fancy.allSatisfy { $0.price == 0 }, "new snacks are sold, new dishes are only cooked")
  ok(Food.allCases.allSatisfy { let i = SceneArt.icon($0); return i.px.filter { $0 >> 24 > 0 }.count > 30 }, "every food has a picture")
  ok(Set(Food.allCases.map { SceneArt.icon($0).px }).count == Food.allCases.count, "no two foods look the same")
  ok(Food.fancy.allSatisfy { $0.recipe?.count == 2 && $0.isDish && $0.parts.allSatisfy(Food.ingredients.contains) }, "every new dish is two things you can put in the pot")
  let pairs = Food.dishes.compactMap(\.recipe); ok(Set(pairs).count == pairs.count && pairs.count == Food.dishes.count - 1, "no two dishes share a recipe, and only mush has none")
  ok(Food.ingredients.count == 25 && Food.dishes.count == 22, "25 things to cook with, 22 dishes")
  // tastes
  p.settleTastes(); let t = p.s.tastes
  ok(t.yuck != nil && t.yuck != p.s.favourite && t.likes.count == 2 && !t.likes.contains(p.s.favourite) && !t.likes.contains(t.yuck!), "a least favourite and two likes, none of them his favourite")
  p.settleTastes(); ok(p.s.tastes.yuck == t.yuck && p.s.tastes.likes == t.likes, "his tastes don't change once picked")
  var many = Set<Food>(); for _ in 0..<40 { var x = Tastes(); x.settle(favourite: .toast); many.insert(x.yuck!) }; ok(many.count > 5 && !many.contains(.toast), "different Glims hate different things")
  let y = t.yuck!; p.s.pantry[y.rawValue] = 2; p.s.food = 40; p.s.joy = 50; p.s.tastes.sated = "\(Save.window(clock))"
  ok(p.ateLine(y, loved: false)?.contains("Never again") == true, "the first taste of his least favourite is dramatic")
  p.feed(y); ok(p.s.joy < 50 + y.effect.1 && p.s.tastes.found.contains("yuck") && p.s.unlocked["yuck"] != nil && p.s.journal.contains { $0.text.contains(y.title.lowercased()) }, "he eats it, grumpily, and you find out")
  ok(p.eatFace(y)?.0 == .squint && p.tasteNote(y).contains("least"), "he pulls a face, and the pantry says so")
  let l = t.likes[0]; p.s.pantry[l.rawValue] = 1; p.s.food = 40; p.s.joy = 40; p.feed(l)
  ok(p.s.joy > 40 + l.effect.1 && p.s.tastes.found.contains(l.rawValue) && p.tasteNote(l).contains("like"), "a snack he likes cheers him up and gets noted")
  // the dish that hides his least favourite
  if let sneaky = Food.dishes.first(where: { $0.recipe?.contains(y) == true }) { p.s.pantry[sneaky.rawValue] = 1; p.s.food = 30; ok(p.opinion(sneaky) == .sneaky, "a dish hiding his least favourite is sneaky"); p.feed(sneaky); ok(p.s.unlocked["sneaky"] != nil && p.s.tastes.sneaky == 1, "hiding it in a dish works") }
  else { ok(true, "(his least favourite isn't in any dish)"); ok(true, "") }
  // cravings
  p.s.tastes.sated = ""; var found: (Date, Food)?; var day = clock; for _ in 0..<60 { if let c = p.s.craving(day) { found = (day, c); break }; day += 18000 }
  ok(found != nil && found!.1 != y, "he craves something now and then, never his least favourite")
  if let fd = found { let when = fd.0, c = fd.1; clock = when; p.s.pantry[c.rawValue] = 1; p.s.food = 30; ok(p.opinion(c) == .craving && p.s.tasteLines(when).contains { $0.contains(c.title.lowercased()) }, "he talks about his craving"); p.feed(c); ok(p.s.craving(when) == nil, "a craving goes once it's fed") }
  var none = 0; for i in 0..<300 { if p.s.craving(clock + Double(i) * 18000) == nil { none += 1 } }; ok(none > 150 && none < 260, "most of the time he's not craving anything (\(none) of 300)")
  // cooking the new dishes
  p.s.pantry["fishcake"] = 1; p.s.pantry["noodles"] = 1; let r = p.cook(.fishcake, .noodles)
  ok(r?.0 == .fishnoodles && r?.isNew == true && p.s.tastes.recipes == ["fishnoodles"] && !p.s.life.recipes.contains(.fishnoodles) && p.s.knows(.fishnoodles), "new dishes are learnt, and kept where an older Glim won't trip on them")
  ok(p.s.pantry["fishnoodles"] == 1 && p.s.knownDishes.contains(.fishnoodles), "the dish goes in the pantry")
  p.s.pantry["fishcake"] = 1; p.s.pantry["noodles"] = 1; ok(p.cook(.noodles, .fishcake)?.isNew == false && p.s.tastes.recipes.count == 1, "cooking it again is nothing new")
  for d in Food.fancy { for f in d.parts { p.s.pantry[f.rawValue, default: 0] += 1 }; _ = p.cook(d.parts[0], d.parts[1]) }; ok(p.s.unlocked["fancy"] != nil, "all the new dishes earn a sticker")
  let back = try! JSONDecoder().decode(Save.self, from: JSONEncoder().encode(p.s)); ok(back.tastes.recipes.count == 12 && back.tastes.yuck == y && back.tastes.likes == t.likes, "tastes and new recipes survive a save")
  ok(Achievement.tasting.allSatisfy { a in Achievement.all.contains { $0.id == a.id } }, "the new stickers are in the book")
  // the pot
  let pot = KitchenArt.pot(1, stew: KitchenArt.stew([.lemon, .cheese]), boil: 1, splash: 0.5, done: true); ok(pot.w == 40 && pot.px.filter { $0 >> 24 > 0 }.count > 300, "the pot draws")
  ok(KitchenArt.stew([]) == nil && KitchenArt.stew([.apple]) == SceneArt.crumb(.apple), "an empty pot has nothing in it")
}
