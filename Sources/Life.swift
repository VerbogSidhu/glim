import Foundation

// Everything Glim does beyond eating and sleeping: growing things, cooking them,
// wandering off, learning tricks, making wishes and having friends round.

enum Trick: String, Codable, CaseIterable, Identifiable {
    case spin, boing, tumble, dance, sparkle, backflip
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var length: Double { switch self { case .spin: 1.2; case .boing: 1.5; case .tumble: 1.6; case .dance: 3; case .sparkle: 2.2; case .backflip: 1.3 } }
    /// How much one practice teaches, easiest first.
    var ease: Double { switch self { case .spin: 25; case .boing: 22; case .tumble: 18; case .dance: 15; case .sparkle: 12; case .backflip: 9 } }
}

enum Place: String, Codable, CaseIterable, Identifiable {
    case mosswood, tinharbor, cloudorchard, sunkenlibrary, quietmoon
    var id: String { rawValue }
    var title: String { switch self { case .mosswood: "Mosswood"; case .tinharbor: "Tin Harbor"; case .cloudorchard: "Cloud Orchard"; case .sunkenlibrary: "Sunken Library"; case .quietmoon: "Quiet Moon" } }
    var minutes: Int { switch self { case .mosswood: 15; case .tinharbor: 45; case .cloudorchard: 120; case .sunkenlibrary: 240; case .quietmoon: 480 } }
    var span: String { minutes < 60 ? "\(minutes) min" : "\(minutes / 60) hr" }
    var blurb: String {
        switch self {
        case .mosswood: "Soft ground and nosy mushrooms."
        case .tinharbor: "Little boats made from old cans."
        case .cloudorchard: "The apples float. Bring a net."
        case .sunkenlibrary: "Every book is slightly damp."
        case .quietmoon: "Nobody there. Very good echo."
        }
    }
    var story: String {
        switch self {
        case .mosswood: "followed a beetle for an hour and calls it a friend."
        case .tinharbor: "was made captain of a soup can for one afternoon."
        case .cloudorchard: "fell off a cloud, landed on another, and did it again on purpose."
        case .sunkenlibrary: "read a whole book to a fish, who asked for the next one."
        case .quietmoon: "shouted hello and is sure somebody whispered it back."
        }
    }
    var finds: [Find] { Find.allCases.filter { $0.place == self } }
}

enum Find: String, Codable, CaseIterable, Identifiable {
    case acorn, beetlebutton, mosscushion, tinwhistle, bottleboat, seaglass, floatapple, cloudjar, windfeather, pearlbookmark, inkshell, drownedclock, moonpebble, echobell, starthread
    var id: String { rawValue }
    var place: Place { Place.allCases[Find.allCases.firstIndex(of: self)! / 3] }
    var title: String {
        switch self {
        case .acorn: "Polite acorn"
        case .beetlebutton: "Beetle button"
        case .mosscushion: "Moss cushion"
        case .tinwhistle: "Tin whistle"
        case .bottleboat: "Bottle boat"
        case .seaglass: "Sea glass"
        case .floatapple: "Floating apple"
        case .cloudjar: "Jar of cloud"
        case .windfeather: "Wind feather"
        case .pearlbookmark: "Pearl bookmark"
        case .inkshell: "Ink shell"
        case .drownedclock: "Drowned clock"
        case .moonpebble: "Moon pebble"
        case .echobell: "Echo bell"
        case .starthread: "Star thread"
        }
    }
}

enum Visitor: String, Codable, CaseIterable {
    case button, fennel, puddle, dot
    var title: String { rawValue.capitalized }
    var hello: String {
        switch self {
        case .button: "Button the snail set off on Tuesday and has just arrived."
        case .fennel: "Fennel the moth came for your light and stayed for the company."
        case .puddle: "Puddle the frog is dripping on the rug."
        case .dot: "Dot the ladybird has nine spots and will tell you about all of them."
        }
    }
}

struct Plot: Codable { var crop: Food?; var grown = 0.0; var water = 0.0 }
struct Postcard: Codable, Identifiable { var id = UUID(); var place: Place; var date: Date; var form: Form; var coat: Coat; var hat: Hat?; var worn: [Hat]? = nil
    var outfit: [Hat] { worn ?? hat.map { [$0] } ?? [] } }

struct Wish: Identifiable {
    let id: String, text: String, count: Int, coins: Int, grown: Bool
    static let all: [Wish] = [
        .init(id: "meal", text: "Share three snacks", count: 3, coins: 15, grown: false), .init(id: "pet", text: "Twenty head pats", count: 20, coins: 15, grown: false),
        .init(id: "game", text: "Play two games", count: 2, coins: 20, grown: false), .init(id: "bath", text: "Have a bath", count: 1, coins: 10, grown: false),
        .init(id: "talk", text: "Chat three times", count: 3, coins: 15, grown: false), .init(id: "harvest", text: "Pick something we grew", count: 1, coins: 25, grown: false),
        .init(id: "water", text: "Water the garden twice", count: 2, coins: 15, grown: false), .init(id: "cook", text: "Cook something together", count: 1, coins: 25, grown: false),
        .init(id: "ball", text: "Ten ball bumps", count: 10, coins: 20, grown: false), .init(id: "focus", text: "Finish a focus session", count: 1, coins: 30, grown: false),
        .init(id: "practice", text: "Practise a trick three times", count: 3, coins: 20, grown: true), .init(id: "trip", text: "Go on a trip", count: 1, coins: 25, grown: true),
    ]
}

struct Life: Codable {
    var seeds: [String: Int] = ["glowcap": 2, "sunroot": 1]
    var plots = [Plot(), Plot(), Plot(), Plot()]
    var recipes: [Food] = []
    var skill: [String: Double] = [:]
    var trip: Place?, tripStart = Date(), tripEnd = Date()
    var finds: [String: Int] = [:]
    var postcards: [Postcard] = []
    var day = "", wishes: [String] = [], counts: [String: Int] = [:], granted: [String] = []
    var visitor: Visitor?, visitorLeaves = Date(), visitorDue: Date?
    var harvests = 0, trips = 0, bumps = 0, dishes = 0
    /// Which odd balls have turned up so far.
    var jokes: [String] = []
    /// Everything odd that's happened to him, so he can bring it up later.
    var memories: [String: Memory] = [:]
}

/// One kind of thing that keeps happening to him.
struct Memory: Codable {
    var count = 0, last = Date.distantPast, day = "", today = 0
    /// A detail worth mentioning next time, like what colour the paint was.
    var note = ""
}

extension Food {
    static let basics: [Food] = [.moonberry, .toast, .riceball, .carrot, .dumpling, .noodles, .pudding, .honeymilk, .starcandy, .hotcocoa]
    static let crops: [Food] = [.glowcap, .sunroot, .dewmelon, .emberpepper, .moonbean]
    static let dishes: [Food] = [.berrypie, .sunroottoastie, .glowcapnoodles, .melonfloat, .emberdumplings, .moonbeanmousse, .cometcocoa, .goldensoup, .fireflysalad] + fancy + [.mysterymush]
    var growMinutes: Double { switch self { case .glowcap: 20; case .sunroot: 45; case .dewmelon: 90; case .emberpepper: 150; case .moonbean: 240; default: 0 } }
    var seedPrice: Int { switch self { case .glowcap: 5; case .sunroot: 7; case .dewmelon: 10; case .emberpepper: 14; case .moonbean: 18; default: 0 } }
    /// The two things that make a dish.
    var recipe: Set<Food>? {
        switch self {
        case .berrypie: [.moonberry, .toast]
        case .sunroottoastie: [.sunroot, .toast]
        case .glowcapnoodles: [.glowcap, .noodles]
        case .melonfloat: [.dewmelon, .honeymilk]
        case .emberdumplings: [.emberpepper, .dumpling]
        case .moonbeanmousse: [.moonbean, .pudding]
        case .cometcocoa: [.starcandy, .hotcocoa]
        case .goldensoup: [.carrot, .sunroot]
        case .fireflysalad: [.dewmelon, .emberpepper]
        default: Food.moreRecipes[self]
        }
    }
}

extension PetStore {
    var away: Bool { s.life.trip != nil }
    /// Old enough to travel and learn tricks.
    var canRoam: Bool { s.form != .egg && s.form != .spark }

    /// Called every tick, with the minutes since the last one.
    func live(_ minutes: Double) {
        for i in s.life.plots.indices {
            guard let crop = s.life.plots[i].crop else { continue }
            let wet = min(minutes, s.life.plots[i].water)
            s.life.plots[i].water -= wet
            s.life.plots[i].grown = min(crop.growMinutes, s.life.plots[i].grown + wet + (minutes - wet) * 0.35)
        }
        if away, now() >= s.life.tripEnd { comeHome() }
        callers()
        newDay()
    }

    // MARK: Garden

    func ripe(_ i: Int) -> Bool { s.life.plots[i].crop.map { s.life.plots[i].grown >= $0.growMinutes - 0.001 } ?? false }
    func buySeed(_ f: Food) -> Bool { guard buy(f.seedPrice) else { return false }; s.life.seeds[f.rawValue, default: 0] += 1; return true }
    func plant(_ i: Int, _ f: Food) -> Bool {
        guard s.life.plots[i].crop == nil, (s.life.seeds[f.rawValue] ?? 0) > 0 else { return false }
        s.life.seeds[f.rawValue]! -= 1; s.life.plots[i] = Plot(crop: f, grown: 0, water: 60); return true
    }
    func water(_ i: Int) { guard s.life.plots[i].crop != nil, s.life.plots[i].water < 100 else { return }; s.life.plots[i].water = 120; bump("water") }
    func harvest(_ i: Int) -> Int {
        guard ripe(i), let f = s.life.plots[i].crop else { return 0 }
        let n = Int.random(in: 2...3); s.pantry[f.rawValue, default: 0] += n; s.life.plots[i] = Plot()
        if Int.random(in: 0..<3) == 0 { s.life.seeds[f.rawValue, default: 0] += 1 }
        s.life.harvests += 1; bump("harvest"); unlock("green"); if s.life.harvests >= 25 { unlock("farm") }
        return n
    }

    // MARK: Cooking

    func cook(_ a: Food, _ b: Food) -> (Food, isNew: Bool)? {
        guard a != b, (s.pantry[a.rawValue] ?? 0) > 0, (s.pantry[b.rawValue] ?? 0) > 0 else { return nil }
        s.pantry[a.rawValue]! -= 1; s.pantry[b.rawValue]! -= 1
        let dish = Food.dishes.first { $0.recipe == [a, b] } ?? .mysterymush, fresh = !s.knows(dish)
        s.pantry[dish.rawValue, default: 0] += 1; s.life.dishes += 1; bump("cook")
        if fresh { if Food.fancy.contains(dish) { s.tastes.recipes.append(dish.rawValue) } else { s.life.recipes.append(dish) }; note(dish == .mysterymush ? "Invented Mystery mush. Nobody is proud." : "Worked out how to make \(dish.title.lowercased()).") }
        if dish == .mysterymush { unlock("mush") } else { unlock("chef") }
        if Food.dishes.allSatisfy(s.knows) { unlock("cookbook") }; if Food.fancy.allSatisfy(s.knows) { unlock("fancy") }
        return (dish, fresh)
    }

    // MARK: Trips

    var tripProblem: String? {
        if !canRoam { return "Too little to travel yet" }
        if s.dim || s.sick { return "Not well enough to travel" }
        if focusEnd != nil { return "Busy with a focus session" }
        return s.energy < 25 ? "Too sleepy to travel" : s.food < 20 ? "Too hungry to travel" : nil
    }
    func depart(_ p: Place) {
        guard !away, tripProblem == nil else { return }
        if s.asleep { wake() }
        s.life.trip = p; s.life.tripStart = now(); s.life.tripEnd = now().addingTimeInterval(Double(p.minutes) * 60)
        s.life.visitor = nil; note("\(s.name) set off for \(p.title)."); emit(.departed(p))
    }
    func callHome() { guard away else { return }; s.life.trip = nil; note("\(s.name) came home early."); emit(.returned(nil)) }
    private func comeHome() {
        guard let p = s.life.trip else { return }
        s.life.trip = nil
        // Something new most of the time, so collecting never drags.
        let missing = p.finds.filter { s.life.finds[$0.rawValue] == nil }
        let find = (Double.random(in: 0...1) < 0.75 ? missing.randomElement() : nil) ?? p.finds.randomElement()!
        s.life.finds[find.rawValue, default: 0] += 1; s.life.trips += 1
        s.coins += 8 + p.minutes / 8; s.joy = min(100, s.joy + 25); s.bond = min(100, s.bond + 3); s.growth += Double(p.minutes) / 4
        let seed = Food.crops.randomElement()!; s.life.seeds[seed.rawValue, default: 0] += 1
        s.life.postcards.insert(Postcard(place: p, date: now(), form: s.form, coat: s.coat, hat: s.worn.first, worn: s.worn), at: 0)
        if s.life.postcards.count > 24 { s.life.postcards.removeLast() }
        note("Back from \(p.title) with a \(find.title.lowercased()). \(s.name) \(p.story)")
        bump("trip"); unlock("trip"); if p == .quietmoon { unlock("moon") }
        if Find.allCases.allSatisfy({ s.life.finds[$0.rawValue] != nil }) { unlock("museum") }
        emit(.returned(find))
    }

    // MARK: Tricks

    func knows(_ t: Trick) -> Bool { (s.life.skill[t.rawValue] ?? 0) >= 100 }
    func practise(_ t: Trick) {
        guard canRoam, !s.dim, !away, s.energy >= 8 else { return }
        if s.asleep { wake() }
        let old = s.life.skill[t.rawValue] ?? 0
        if old >= 100 { s.joy = min(100, s.joy + 2); s.energy -= 1; emit(.trick(t, nailed: true)); return }
        let v = min(100, old + t.ease * Double.random(in: 0.8...1.2)); s.life.skill[t.rawValue] = v
        s.energy -= 4; s.joy = min(100, s.joy + 2); s.bond = min(100, s.bond + 0.6); s.playPoints += 1; s.growth += 2
        bump("practice"); emit(.trick(t, nailed: v >= 100 || Double.random(in: 0...100) < v))
        if v >= 100 { note("\(s.name) has mastered the \(t.title.lowercased())!"); unlock("trick1"); if Trick.allCases.allSatisfy(knows) { unlock("tricks") } }
    }

    // MARK: Wishes

    static func stamp(_ d: Date) -> String { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f.string(from: d) }
    func newDay() {
        let today = Self.stamp(now())
        guard s.life.day != today, s.form != .egg else { return }
        s.life.day = today; s.life.counts = [:]; s.life.granted = []
        s.life.wishes = Wish.all.filter { canRoam || !$0.grown }.shuffled().prefix(3).map(\.id)
    }
    var wishes: [Wish] { s.life.wishes.compactMap { id in Wish.all.first { $0.id == id } } }
    func bump(_ key: String) {
        newDay(); s.life.counts[key, default: 0] += 1; cared(key)
        if let w = wishes.first(where: { $0.id == key }), s.life.counts[key] == w.count { emit(.wishReady(w)) }
    }
    func isReady(_ w: Wish) -> Bool { (s.life.counts[w.id] ?? 0) >= w.count && !s.life.granted.contains(w.id) }
    func grant(_ w: Wish) {
        guard isReady(w) else { return }
        s.life.granted.append(w.id); s.coins += w.coins; s.bond = min(100, s.bond + 1); s.joy = min(100, s.joy + 5)
        if s.life.granted.count == s.life.wishes.count { s.coins += 30; let f = Food.crops.randomElement()!; s.life.seeds[f.rawValue, default: 0] += 1; note("Every wish came true today."); unlock("wishes") }
    }

    // MARK: Visitors

    private func callers() {
        let t = now()
        if s.life.visitor != nil { if t >= s.life.visitorLeaves { s.life.visitor = nil; s.life.visitorDue = t.addingTimeInterval(.random(in: 5400...14400)) }; return }
        guard s.form != .egg, !s.dim, !away, !s.asleep else { return }
        guard let due = s.life.visitorDue else { s.life.visitorDue = t.addingTimeInterval(.random(in: 240...900)); return }
        if t >= due { let v = Visitor.allCases.randomElement()!; s.life.visitor = v; s.life.visitorLeaves = t.addingTimeInterval(600); emit(.knock(v)) }
    }
    /// What the visitor gave you, in words.
    func greet() -> String? {
        guard let v = s.life.visitor else { return nil }
        s.life.visitor = nil; s.life.visitorDue = now().addingTimeInterval(.random(in: 5400...14400))
        s.joy = min(100, s.joy + 10); note(v.hello); unlock("guest")
        switch v {
        case .button: s.coins += 20; return "\(v.title) left 20 coins!"
        case .fennel: let f = Food.crops.randomElement()!; s.life.seeds[f.rawValue, default: 0] += 2; return "\(v.title) brought two \(f.title.lowercased()) seeds!"
        case .puddle: for i in s.life.plots.indices where s.life.plots[i].crop != nil { s.life.plots[i].water = 120 }; s.pantry["pudding", default: 0] += 1; return "\(v.title) watered the garden and left a pudding!"
        case .dot: let f = Food.basics.randomElement()!; s.pantry[f.rawValue, default: 0] += 2; return "\(v.title) shared \(f.title.lowercased()) for two!"
        }
    }

    func bumpedBall() { s.joy = min(100, s.joy + 1); s.energy = max(0, s.energy - 0.25); s.life.bumps += 1; bump("ball"); if s.life.bumps >= 50 { unlock("ball") } }
    func met(_ k: BallKind) { if k != .ball, !s.life.jokes.contains(k.rawValue) { s.life.jokes.append(k.rawValue); if s.life.jokes.count >= BallKind.jokes.count { unlock("jokes") } } }
}

/// Most balls are balls.
enum BallKind: String, CaseIterable {
    case ball, bomb, whoopee, bowling, egg, jelly, runner, many, disco, magnet, paint, shrink, ice, gum
    static let jokes = Array(allCases.dropFirst())
    /// Bomb chances on offer, in percent. 1 unless you change it.
    static let bombChoices = [0, 1, 5, 10, 25, 50, 100]
    /// The bomb is `bomb` percent of throws. Each other joke is one and a half in a hundred, out of what's left.
    static func roll(_ x: Double = .random(in: 0..<1), bomb: Int = 1) -> BallKind {
        let p = Double(bomb) / 100
        if x < p { return .bomb }
        let i = Int((x - p) / 0.015), rest = jokes.filter { $0 != .bomb }
        return i < rest.count ? rest[i] : .ball
    }
    @MainActor private static var bag: [BallKind] = []
    /// Holding Option deals a joke every time, and every joke once before any repeats.
    @MainActor static func deal() -> BallKind { if bag.isEmpty { bag = jokes.shuffled() }; return bag.removeLast() }
}

// MARK: Remembering

extension PetStore {
    /// Records that `key` happened, and maybe returns something he'd say about it having happened before.
    /// `title` is how he'd name it ("bomb"), and `noted` is a line for the detail kept from last time, with {} where it goes.
    func recall(_ key: String, _ title: String, note: String = "", noted: String? = nil, chance: Double = 0.65) -> String? {
        var m = s.life.memories[key] ?? Memory(), lines: [String] = []
        let t = now(), today = PetStore.stamp(t), gap = t.timeIntervalSince(m.last), n = m.count + 1, plural = title.hasSuffix("s") ? title : title + "s"
        if m.count > 0 {
            if gap < 900 { lines += ["Not ANOTHER \(title)!", "Again?! I only just got over the last one.", "Is it \(title) day or something?", "Who keeps doing this?"] }
            else if m.day == today { lines += ["That's \(m.today + 1) \(plural) today. I'm counting.", "Another \(title)! Busy day."] }
            if gap > 3 * 86400 { lines += ["Haven't seen one of these in ages!", "Oh! It's been a while, \(title)."] }
            if [3, 5, 10, 25, 50, 100].contains(n) { lines += ["That's \(n) \(plural) now. I keep a list.", "\(title.capitalized) number \(n)! A milestone."] }
            if let noted, !m.note.isEmpty { lines.append(noted.replacingOccurrences(of: "{}", with: m.note)) }
        }
        m.today = m.day == today ? m.today + 1 : 1; m.day = today; m.count = n; m.last = t; if !note.isEmpty { m.note = note }
        s.life.memories[key] = m; jolted(key)
        return lines.isEmpty || Double.random(in: 0...1) > chance ? nil : lines.randomElement()
    }
    /// Something he says out of nowhere about a thing that happened once.
    func musing() -> String? {
        let said: [String: [String]] = [
            "bomb": ["I still smell a bit like smoke.", "That smiley ball. I think about it a lot."], "chicken": ["I dream about that chicken.", "If you see a chicken, I'm not here."],
            "bowling": ["My toe remembers.", "I won against a bowling ball once. Ask me how."], "whoopee": ["Remember the farting balloon? Hehehe.", "Pfffbbbt. Sorry. Remembering."],
            "jelly": ["I could go for some lime jelly.", "Do balls come in other flavours?"], "paint": ["Being {} was nice, actually.", "I still find {} paint in my ears."],
            "shrink": ["Being tiny was SO weird.", "Everything was huge that day."], "ice": ["Still a bit chilly from that ice.", "Brrr. Just remembered the ice."],
            "magnet": ["My nose is still a bit magnetic.", "Your pointer and I have history."], "ufo": ["They're watching. The lights in the sky.", "I've been up there, you know. Briefly."],
            "ghost": ["I wasn't scared of the ghost. For the record.", "Is the ghost still around?"], "bird": ["A bird sat on me once. Big day.", "I hope the bird comes back."],
            "coin": ["Pennies everywhere if you look.", "I have a lucky coin collection now."], "snail": ["I wonder how the snail is doing.", "That snail had places to be."],
            "disco": ["I can still feel the bass.", "Disco ball. Best night of my life."], "gum": ["There's still gum on my foot. A bit."],
        ]
        let known = s.life.memories.filter { said[$0.key] != nil && $0.value.count > 0 }
        guard let (k, m) = known.randomElement(), let line = said[k]?.randomElement() else { return nil }
        if line.contains("{}") { return m.note.isEmpty ? nil : line.replacingOccurrences(of: "{}", with: m.note) }
        return line
    }
}
