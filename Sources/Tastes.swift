import Foundation

// What Glim thinks of his food: more snacks and dishes, his favourite and two more he likes, the one he can't
// stand, what he's craving right now, and what you've cooked together. The desktop cooking is in DeskKitchen.swift.

extension Food {
    /// Shop snacks added after the first ten. Their own shelf in the pantry.
    static let treats: [Food] = [.pancake, .mochi, .cheese, .apple, .cookie, .popcorn, .fishcake, .lemon, .broccoli, .marshmallow]
    /// Dishes added after the first ten, made from the new snacks.
    static let fancy: [Food] = [.honeypancakes, .berrymochi, .cheesytoast, .applecrumble, .starpopcorn, .fishyriceball, .lemonade, .cheesytrees, .fluffycocoa, .smore, .carrotcake, .fishnoodles]
    /// Everything that can go in the pot.
    static let ingredients: [Food] = basics + treats + crops
    static let moreTitles: [Food: String] = [.fishcake: "Fish cake", .honeypancakes: "Honey pancakes", .berrymochi: "Berry mochi", .cheesytoast: "Cheesy toast", .applecrumble: "Apple crumble",
        .starpopcorn: "Star popcorn", .fishyriceball: "Fishy rice ball", .cheesytrees: "Cheesy trees", .fluffycocoa: "Fluffy cocoa", .smore: "S'more", .carrotcake: "Carrot cake", .fishnoodles: "Fishy noodles"]
    static let morePrices: [Food: Int] = [.apple: 5, .lemon: 4, .broccoli: 5, .cookie: 6, .popcorn: 6, .cheese: 7, .pancake: 8, .marshmallow: 9, .fishcake: 11, .mochi: 12]
    /// food, joy, energy, health
    static let moreEffects: [Food: (Double, Double, Double, Double)] = [
        .pancake: (22, 6, 4, 0), .mochi: (18, 12, 2, 0), .cheese: (16, 4, 2, 2), .apple: (10, 3, 2, 6), .cookie: (10, 10, 4, -2), .popcorn: (8, 8, 2, 0), .fishcake: (20, 10, 2, 2), .lemon: (4, -2, 8, 4), .broccoli: (12, -1, 2, 8), .marshmallow: (6, 14, 6, -3),
        .honeypancakes: (40, 24, 4, 2), .berrymochi: (30, 30, 4, 3), .cheesytoast: (40, 14, 6, 3), .applecrumble: (34, 26, 4, 4), .starpopcorn: (20, 30, 14, -2), .fishyriceball: (46, 22, 6, 4),
        .lemonade: (16, 26, 14, 8), .cheesytrees: (36, 14, 6, 14), .fluffycocoa: (20, 38, -6, 2), .smore: (26, 36, 10, -3), .carrotcake: (40, 28, 6, 6), .fishnoodles: (58, 24, 8, 4)]
    static let moreSweets: Set<Food> = [.pancake, .mochi, .cookie, .marshmallow, .honeypancakes, .berrymochi, .applecrumble, .starpopcorn, .lemonade, .fluffycocoa, .smore, .carrotcake]
    static let moreRecipes: [Food: Set<Food>] = [.honeypancakes: [.pancake, .honeymilk], .berrymochi: [.mochi, .moonberry], .cheesytoast: [.cheese, .toast], .applecrumble: [.apple, .cookie],
        .starpopcorn: [.popcorn, .starcandy], .fishyriceball: [.fishcake, .riceball], .lemonade: [.lemon, .honeymilk], .cheesytrees: [.broccoli, .cheese], .fluffycocoa: [.marshmallow, .hotcocoa],
        .smore: [.marshmallow, .cookie], .carrotcake: [.carrot, .pancake], .fishnoodles: [.fishcake, .noodles]]
    var isDish: Bool { Food.dishes.contains(self) }
    /// The two parts, in a fixed order, for showing.
    var parts: [Food] { (recipe ?? []).sorted { $0.rawValue < $1.rawValue } }
}

/// How he feels about one thing he's eating.
enum Opinion: Equatable {
    case favourite, likes, yuck, craving, sneaky, fancy, plain
    /// On top of what the food does anyway. The favourite's bonus is in feed().
    var joy: Double { switch self { case .likes: 6; case .yuck: -12; case .craving: 10; case .sneaky: 4; case .fancy: 5; default: 0 } }
}

struct Tastes: Codable {
    /// Two more snacks he's keen on, besides his favourite.
    var likes: [Food] = []
    /// The one snack he can't stand. Picked the first time anyone asks.
    var yuck: Food?
    /// What you've found out by feeding him: each liked snack's name, and "yuck".
    var found: [String] = []
    /// The craving he's already had, so he doesn't crave it twice.
    var sated = ""
    /// Everything he's eaten, and how often.
    var eaten: [String: Int] = [:]
    /// New dishes he knows. Kept here, not in life.recipes, so an older Glim can still read the save.
    var recipes: [String] = []
    /// Dishes cooked together out on the desktop, and how many hid his least favourite.
    var cooked = 0, sneaky = 0
    init() {}
    /// Reads whatever it can. A snack from a newer version is skipped, not a reason to lose the save.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        likes = ((try? c.decodeIfPresent([String].self, forKey: .likes)) ?? []).compactMap(Food.init(rawValue:))
        yuck = (try? c.decodeIfPresent(String.self, forKey: .yuck)).flatMap(Food.init(rawValue:))
        found = (try? c.decodeIfPresent([String].self, forKey: .found)) ?? []
        sated = (try? c.decodeIfPresent(String.self, forKey: .sated)) ?? ""
        eaten = (try? c.decodeIfPresent([String: Int].self, forKey: .eaten)) ?? [:]
        recipes = (try? c.decodeIfPresent([String].self, forKey: .recipes)) ?? []
        cooked = (try? c.decodeIfPresent(Int.self, forKey: .cooked)) ?? 0
        sneaky = (try? c.decodeIfPresent(Int.self, forKey: .sneaky)) ?? 0
    }
    /// Picks what he likes and doesn't, once. Never his favourite.
    mutating func settle(favourite: Food) {
        let pool = (Food.basics + Food.treats).filter { $0 != favourite }
        if yuck == nil || yuck == favourite { yuck = pool.randomElement() }
        likes = likes.filter { $0 != favourite && $0 != yuck }
        while likes.count < 2, let f = pool.filter({ $0 != yuck && !likes.contains($0) }).randomElement() { likes.append(f) }
    }
}

extension Save {
    /// Every dish he's worked out, old and new.
    func knows(_ d: Food) -> Bool { life.recipes.contains(d) || tastes.recipes.contains(d.rawValue) }
    var knownDishes: [Food] { Food.dishes.filter(knows) }
    /// Which few hours this is. He gets one craving at most in each.
    static func window(_ d: Date) -> Int { Int(d.timeIntervalSince1970 / 18000) }
    /// What he fancies right now, if anything: about one stretch in three, never his least favourite.
    func craving(_ d: Date = Date()) -> Food? {
        let w = Save.window(d); guard tastes.sated != "\(w)" else { return nil }
        var x = UInt64(truncatingIfNeeded: w) &* 0x9E37_79B9_7F4A_7C15 &+ UInt64(truncatingIfNeeded: Int(born.timeIntervalSince1970))
        x ^= x >> 31; x = x &* 0xBF58_476D_1CE4_E5B9; x ^= x >> 29
        guard x % 3 == 0 else { return nil }
        let pool = (Food.basics + Food.treats).filter { $0 != tastes.yuck }
        return pool[Int((x / 3) % UInt64(pool.count))]
    }
    /// Chatter about food, for Brain.context.
    func tasteLines(_ d: Date = Date()) -> [String] {
        var l: [String] = []
        if let c = craving(d) { let n = c.title.lowercased(); l += ["I could really go for some \(n) right now...", "Craving: \(n). Just putting that out there :3", "Do we have any \(n)? Asking for me.", "*dreams of \(n)*"] }
        if let y = tastes.yuck, tastes.found.contains("yuck") { l.append("Please no more \(y.title.lowercased()). Please. :<") }
        if pantry.filter({ $0.value > 0 && Food.ingredients.contains(Food(rawValue: $0.key) ?? .mysterymush) }).count >= 2 { l += ["Can we cook something together? :3", "I want to stir a pot. Any pot."] }
        if let d = knownDishes.filter({ $0 != .mysterymush }).randomElement(), tastes.cooked > 0 { l.append("Remember when we made \(d.title.lowercased())? Good times :3") }
        return l
    }
}

extension PetStore {
    /// His likes and dislikes, picked the first time they're needed.
    func settleTastes() { if s.tastes.yuck == nil || s.tastes.likes.count < 2 || s.tastes.yuck == s.favourite { s.tastes.settle(favourite: s.favourite) } }
    func opinion(_ f: Food) -> Opinion {
        settleTastes(); let t = s.tastes
        if f == t.yuck { return .yuck }
        if f == s.craving(now()) { return .craving }
        if f == s.favourite { return .favourite }
        if t.likes.contains(f) { return .likes }
        if let r = f.recipe { if let y = t.yuck, r.contains(y) { return .sneaky }; if r.contains(s.favourite) || !r.isDisjoint(with: t.likes) { return .fancy } }
        return .plain
    }
    /// After a meal: what he's learnt and what you've found out.
    func tasted(_ f: Food, _ o: Opinion) {
        s.tastes.eaten[f.rawValue, default: 0] += 1
        switch o {
        case .yuck: if !s.tastes.found.contains("yuck") { s.tastes.found.append("yuck"); note("\(s.name) really, really doesn\u{2019}t like \(f.title.lowercased()). Noted."); unlock("yuck") }
        case .likes: if !s.tastes.found.contains(f.rawValue) { s.tastes.found.append(f.rawValue); note("\(s.name) likes \(f.title.lowercased()) a lot.") }; if s.tastes.likes.allSatisfy({ s.tastes.found.contains($0.rawValue) }) { unlock("likes") }
        case .craving: s.tastes.sated = "\(Save.window(now()))"; bump("crave")
        case .sneaky: s.tastes.sneaky += 1; unlock("sneaky")
        default: break
        }
        if (Food.basics + Food.treats).allSatisfy({ s.tastes.eaten[$0.rawValue] != nil }) { unlock("taster") }
    }
    /// What he says about a mouthful. Nil leaves it to the usual lines.
    func ateLine(_ f: Food, loved: Bool) -> String? {
        let o = opinion(f), n = f.title.lowercased(), first = s.tastes.eaten[f.rawValue] == nil
        switch o {
        case .yuck: return !s.tastes.found.contains("yuck") ? "...\(n)? Blegh. >:3 I ate it. For you. Never again." : ["Hmph. \(f.title). You KNOW I hate \(n).", "*chews very slowly* ...mean :<", "I'm only eating this because I love you. Blep.", "\(f.title). Again. Why."].randomElement()!
        case .craving: return ["\(f.title)!! EXACTLY what I wanted! How did you know?! :3", "You read my mind. \(f.title). Perfect.", "I was JUST thinking about \(n)! *wiggle*"].randomElement()!
        case .likes: return !s.tastes.found.contains(f.rawValue) ? "Ooh, \(n)! I really like \(n), you know :3" : ["\(f.title)! Good choice.", "Mmm, \(n). You get me :3", "\(f.title) is one of my things."].randomElement()!
        case .sneaky: let y = s.tastes.yuck!.title.lowercased(); return ["Wait. Is there \(y) in this? ...it's actually good?? :3", "I can taste \(y). Somehow I don't mind. Sneaky.", "You hid \(y) in here. I'm onto you. *keeps eating*"].randomElement()!
        case .fancy: return ["Fancy! And it has my favourite bits in :3", "Chef's kiss. *mwah*", "This is restaurant food. I'm a restaurant pet now."].randomElement()!
        case .favourite: return nil
        case .plain: return first && (Food.treats + Food.fancy).contains(f) ? ["Ooh, never had \(n) before. Nom... I like it!", "First ever \(n)! Hmm. Hmm! Yes :3", "\(f.title)? New! *sniff sniff* *nom*"].randomElement()! : nil
        }
    }
    /// The face he pulls while he chews it, if it's anything other than happy.
    func eatFace(_ f: Food) -> (Eyes, Mouth, Mark?)? {
        switch opinion(f) { case .yuck: (.squint, .wobble, .sweat); case .craving: (.heart, .chew, .love); case .likes: (.sparkle, .chew, nil); case .sneaky: (.wide, .chew, .what); case .fancy: (.happy, .chew, .shine); default: nil }
    }
    /// For the pantry: what you've found out about it. Only reads, as it's called while the pantry draws.
    func tasteNote(_ f: Food) -> String {
        if f == s.tastes.yuck, s.tastes.found.contains("yuck") { return "Their least favourite! " }
        if s.tastes.likes.contains(f), s.tastes.found.contains(f.rawValue) { return "They like this! " }
        return f == s.craving(now()) ? "They're craving it! " : ""
    }
}

extension Achievement {
    static let tasting: [Achievement] = [
        .init(id: "yuck", title: "Picky, picky", detail: "Find the snack they can't stand", reward: 25),
        .init(id: "likes", title: "Snack scholar", detail: "Find the two other snacks they like", reward: 40),
        .init(id: "sneaky", title: "Hidden veggies", detail: "Hide their least favourite in a dish", reward: 30),
        .init(id: "taster", title: "Tried it all", detail: "Taste every snack in the shop", reward: 60),
        .init(id: "sous", title: "Sous-chef", detail: "Cook together on the desktop", reward: 20),
        .init(id: "kitchen10", title: "Little kitchen", detail: "Cook 10 dishes together on the desktop", reward: 60),
        .init(id: "fancy", title: "Fancy feast", detail: "Work out all 12 new dishes", reward: 80),
    ]
}

/// The new snacks and dishes, and the little pot he cooks in on the desktop.
enum KitchenArt {
    static let dark: RGB = 0x241C3A
    static func crumb(_ f: Food) -> RGB? {
        switch f {
        case .mochi, .marshmallow, .fishyriceball: 0xFFF4F4; case .cheese, .cheesytoast, .lemon, .lemonade: 0xFFD45C; case .apple: 0xE5483A; case .broccoli, .cheesytrees: 0x3E8A3E
        case .popcorn, .starpopcorn: 0xFFF3C4; case .berrymochi: 0xFFD3E0; case .fluffycocoa, .smore: 0x6B3F2A; case .carrotcake: 0xF58B3C
        case .pancake, .cookie, .fishcake, .honeypancakes, .applecrumble, .fishnoodles: 0xD9954A; default: nil
        }
    }
    /// 14 x 14, like every other snack. The outline goes on afterwards.
    static func food(_ f: Food, _ c: PixelCanvas) {
        let leaf: RGB = 0x66B155, choc: RGB = 0x5A3420, cream: RGB = 0xFFFDF4, dough: RGB = 0xD9954A, gold: RGB = 0xE9B468, cheese: RGB = 0xFFD45C
        func dish(_ col: RGB) { c.rect(1, 7, 12, 2, mix(col, 0xFFFFFF, 0.25)); c.poly([(1, 9), (13, 9), (10, 13), (4, 13)], col) }
        func stack(_ top: Double) { c.ellipse(7, top + 4, 6, 2.2, 0xC98645); c.ellipse(7, top + 2, 6, 2.2, gold); c.ellipse(7, top, 6, 2.2, 0xF3C77E) }
        func fish(_ x: Double, _ y: Double, _ col: RGB) { c.ellipse(x, y, 3.4, 2.2, col); c.poly([(x + 2.5, y), (x + 5, y - 2.2), (x + 5, y + 2.2)], mix(col, choc, 0.2)); c.set(Int(x) - 2, Int(y) - 1, dark) }
        switch f {
        case .pancake: stack(7); c.rect(6, 5, 3, 2, 0xFFE98A)
        case .mochi: c.ellipse(7, 8.5, 5.5, 4.2, 0xFFF4F4); c.ellipse(7, 7.5, 4.3, 2.8, 0xFFFFFF); c.set(5, 7, dark); c.set(9, 7, dark); for (x, y) in [(5, 9), (6, 10), (7, 9), (8, 10), (9, 9)] { c.set(x, y, dark) }; c.set(3, 9, 0xF7A8C0); c.set(11, 9, 0xF7A8C0) // a little :3
        case .cheese: c.poly([(1, 8), (13, 4), (13, 12), (1, 12)], cheese); c.poly([(1, 8), (13, 4), (13, 6), (1, 9.5)], 0xFFE89A); c.ellipse(5, 10.5, 1.2, 1, 0xE5B23A); c.ellipse(10, 9, 1.4, 1.2, 0xE5B23A); c.set(8, 11, 0xE5B23A)
        case .apple: c.ellipse(7, 8.5, 5.2, 4.8, 0xE5483A); c.ellipse(5, 7, 1.4, 1.6, 0xFF9B8A); c.rect(7, 2, 1, 3, 0x7A5638); c.ellipse(9.5, 3, 2, 1.1, leaf)
        case .cookie: c.ellipse(7, 7.5, 5.8, 5.5, dough); c.ellipse(5, 5, 1.5, 1, gold); for (x, y) in [(4, 6), (8, 4), (9, 8), (5, 10), (7, 7)] { c.rect(x, y, 2, 1, choc) }
        case .popcorn: c.poly([(3, 6), (11, 6), (10, 13), (4, 13)], cream); c.rect(5, 6, 1, 7, 0xE5483A); c.rect(8, 6, 1, 7, 0xE5483A); for (x, y) in [(4.0, 4.5), (7, 3.5), (10, 4.5), (5.5, 2), (8.5, 2)] { c.ellipse(x, y, 1.8, 1.6, 0xFFF3C4) }; c.set(7, 3, 0xFFE08A)
        case .fishcake: c.ellipse(6, 7.5, 5, 3.6, dough); c.poly([(9.5, 7.5), (13, 3.5), (13, 11.5)], 0xC98645); c.set(3, 6, dark); c.line(2, 10, 8, 10, gold); for (x, y) in [(6, 6), (8, 8), (6, 9), (9, 6)] { c.set(x, y, 0xB97A3A) }
        case .lemon: c.ellipse(7, 8, 5.5, 4, 0xFFE14D); c.rect(1, 8, 1, 1, 0xFFE14D); c.rect(12, 7, 1, 1, 0xFFE14D); c.ellipse(5, 6.5, 1.6, 0.9, 0xFFF7B0); c.ellipse(9, 3.5, 2, 1, leaf)
        case .broccoli: c.rect(6, 8, 3, 5, 0x8FC46A); for (x, y) in [(4.0, 6.0), (7, 4.5), (10, 6), (7, 7)] { c.ellipse(x, y, 2.8, 2.6, 0x3E8A3E) }; c.set(6, 3, leaf); c.set(3, 5, leaf); c.set(10, 5, leaf)
        case .marshmallow: c.rect(3, 5, 8, 7, 0xFFF6FA); c.ellipse(7, 5, 4, 1.6, 0xFFFFFF); c.ellipse(7, 12, 4, 1.2, 0xF7D9E6); c.rect(9, 6, 2, 5, 0xF7E4EC)
        case .honeypancakes: c.rect(1, 12, 12, 1, 0xDDE3F2); stack(6); c.ellipse(7, 5, 4, 1.4, 0xF2B43C); c.rect(3, 6, 1, 3, 0xF2B43C); c.rect(10, 6, 1, 2, 0xF2B43C); c.rect(6, 3, 3, 2, 0xFFE98A)
        case .berrymochi: c.ellipse(7, 9, 5.5, 3.8, 0xFFD3E0); c.ellipse(7, 8.2, 4.4, 2.6, 0xFFE4EC); c.ellipse(7, 4.5, 2.2, 2.2, 0x5765D8); c.set(6, 3, 0xC6CEFF); c.rect(7, 1, 2, 1, 0x77BF63)
        case .cheesytoast: c.rect(2, 4, 10, 8, 0xC98645); c.ellipse(4.5, 4.5, 3, 2.5, 0xC98645); c.ellipse(9.5, 4.5, 3, 2.5, 0xC98645); c.rect(3, 5, 8, 4, cheese); c.rect(4, 9, 1, 2, cheese); c.rect(9, 9, 1, 3, cheese); c.set(6, 6, 0xFFE89A)
        case .applecrumble: dish(0xC9654B); c.ellipse(7, 6.5, 5.5, 2.4, gold); for (x, y) in [(4, 6), (8, 5), (10, 7)] { c.set(x, y, 0xC98645) }; c.set(6, 7, 0xE5483A); c.set(9, 6, 0xE5483A); c.set(5, 2, 0xEDE7DA); c.set(8, 1, 0xEDE7DA)
        case .starpopcorn: dish(0x3D4FA8); for (x, y) in [(4.0, 6.0), (7, 5), (10, 6), (5.5, 4), (8.5, 3.5)] { c.ellipse(x, y, 1.8, 1.6, 0xFFF3C4) }; c.poly([(10, 0), (11, 2), (13, 2), (11.5, 3.5), (12, 5), (10, 4), (8, 5), (8.5, 3.5), (7, 2), (9, 2)], 0xFFD74F)
        case .fishyriceball: c.poly([(7, 2), (13, 12), (1, 12)], 0xFFFDF4); c.rect(2, 11, 10, 1, 0xE2E0EC); c.rect(5, 9, 4, 3, 0x2D4438); fish(6, 5, 0xF2A56B)
        case .lemonade: c.poly([(3, 4), (11, 4), (10, 13), (4, 13)], 0xFFF3A0); c.rect(4, 4, 6, 1, 0xFFFFFF); c.line(6, 0, 7, 5, 0x52C7B8); c.ellipse(11, 4, 2, 2, 0xFFE14D); c.set(11, 4, 0xFFF7B0); c.set(6, 9, 0xFFFFFF); c.set(8, 11, 0xFFFFFF)
        case .cheesytrees: dish(0x4A7C93); for (x, y) in [(4.0, 5.5), (7, 4.5), (10, 5.5)] { c.ellipse(x, y, 2.6, 2.4, 0x3E8A3E) }; c.ellipse(7, 7, 5, 1.4, cheese); c.set(5, 4, leaf); c.set(9, 3, leaf)
        case .fluffycocoa: c.rect(2, 6, 8, 7, 0x7FA0E0); c.frame(9, 7, 4, 4, 0x7FA0E0); c.rect(3, 5, 6, 2, 0x6B3F2A); c.rect(3, 2, 3, 3, 0xFFF6FA); c.rect(6, 3, 3, 3, 0xFFFFFF); c.set(4, 9, 0xFFFFFF)
        case .smore: c.rect(2, 9, 10, 3, dough); c.rect(2, 7, 10, 2, 0x6B3F2A); c.rect(3, 5, 8, 2, 0xFFF6FA); c.rect(1, 6, 2, 1, 0xFFF6FA); c.rect(2, 2, 10, 3, dough); c.set(4, 3, 0xB97A3A); c.set(9, 3, 0xB97A3A); c.set(6, 10, 0xB97A3A)
        case .carrotcake: c.poly([(2, 6), (12, 4), (12, 12), (2, 12)], dough); c.poly([(2, 6), (12, 4), (12, 6), (2, 8)], cream); c.line(2, 10, 12, 9, cream); c.poly([(6, 1), (9, 2), (7, 5)], 0xF58B3C); c.set(6, 1, leaf); c.set(5, 1, leaf)
        case .fishnoodles: c.ellipse(7, 6, 5.5, 2.5, 0xF6D27A); c.rect(2, 7, 11, 2, 0x4A7C93); c.poly([(2, 9), (13, 9), (10, 13), (4, 13)], 0x3A6478); fish(6, 4.5, 0xF2A56B); c.line(12, 0, 10, 5, 0xB98550)
        default: break
        }
    }
    /// One snack on its own, 40 x 40 and drawn round the middle like the other desktop sprites.
    static func held(_ f: Food) -> PixelCanvas { let c = PixelCanvas(40, 40); c.blit(SceneArt.icon(f), 13, 13); return c }
    /// The cooking pot, 40 x 40, sitting on about y 34. `stew` is what's in it, `boil` 0 to 1 how hard it's bubbling,
    /// `splash` 0 to 1 just after something lands in it, and when it's `done` it has a little happy face.
    static func pot(_ t: Double, stew: RGB?, boil: Double, splash: Double, done: Bool = false) -> PixelCanvas {
        let c = PixelCanvas(40, 40), body: RGB = 0x5B6C8F, lo: RGB = 0x45536F, rim: RGB = 0x8494B8
        if boil > 0 { for i in 0..<3 { let k = (t * 0.5 + Double(i) * 0.33).truncatingRemainder(dividingBy: 1), x = 14 + Double(i) * 6 + sin(t * 2 + Double(i) * 2) * 2
            c.ellipse(x, 16 - k * 14, 1.6 + k * 1.4, 1.2 + k, 0xE8E6F2, (1 - k) * 0.7 * boil) } } // steam
        c.ellipse(20, 27, 12, 7.5, body); c.rect(8, 21, 24, 6, body); c.ellipse(20, 31, 9, 3, lo); c.rect(6, 22, 3, 2, rim); c.rect(31, 22, 3, 2, rim)
        c.rect(7, 19, 26, 3, rim); c.rect(9, 19, 22, 1, 0xA9B7D6)
        if let s = stew { c.rect(9, 19, 22, 1, s); c.rect(10, 18, 20, 1, mix(s, 0xFFFFFF, 0.15))
            if boil > 0 { for i in 0..<4 { let k = (t * 2.2 + Double(i) * 0.27).truncatingRemainder(dividingBy: 1); if k < 0.6 * boil + 0.2 { c.set(11 + i * 5 + Int(sin(t + Double(i)) * 1.5), 17 - Int(k * 2), mix(s, 0xFFFFFF, 0.45)) } } } }
        if splash > 0 { for (dx, h) in [(-7.0, 1.0), (-2, 1.5), (4, 1.2), (8, 0.8)] { let y = 17 - splash * 7 * h + (1 - splash) * (1 - splash) * 3; c.ellipse(20 + dx * (1.4 - splash * 0.4), y, 1.1, 1.3, stew.map { mix($0, 0xFFFFFF, 0.3) } ?? 0xBFE6F5) } }
        if done { c.set(16, 25, dark); c.set(24, 25, dark); c.set(18, 27, dark); c.set(19, 28, dark); c.set(20, 27, dark); c.set(21, 28, dark); c.set(22, 27, dark); c.set(14, 27, 0xF29BB0); c.set(26, 27, 0xF29BB0) } // :3
        c.outline(dark); return c
    }
    /// The colour of a pot with these in it.
    static func stew(_ fs: [Food]) -> RGB? { guard let a = fs.first else { return nil }; return fs.dropFirst().reduce(SceneArt.crumb(a)) { mix($0, SceneArt.crumb($1), 0.5) } }
}
