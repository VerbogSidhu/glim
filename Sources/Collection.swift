import Foundation

// Long-term things to work toward: a book of every friend he's met and everything he's found, stickers for
// little milestones, and a shop of room decor he has strong opinions about :3

/// One thing that can go in the book.
enum Entry: Hashable {
    case happening(Happening), visitor(Visitor), souvenir(Find)
    enum Page: Int, CaseIterable { case pals, finds, sky
        var title: String { ["Pals", "Finds", "Sky"][rawValue] }
        var hint: String { ["Someone might wander by. Keep him company and see.", "He picks things up out on the desktop and on his trips.", "Some things only show up at night. Some barely at all."][rawValue] }
    }
    /// Everything there is to find, page by page. Happenings join by kind, so new ones turn up here on their own.
    static let all: [Entry] = Visitor.allCases.map { .visitor($0) } + Happening.allCases.filter { $0.kind == .visitor || $0 == .dustbunny }.map { .happening($0) }
        + Happening.allCases.filter { $0.kind == .find || $0 == .treasure }.map { .happening($0) } + Find.allCases.map { .souvenir($0) }
        + Happening.allCases.filter { $0.kind == .rare }.map { .happening($0) }
    static func on(_ p: Page) -> [Entry] { all.filter { $0.page == p } }
    var key: String { switch self { case .happening(let h): "h.\(h.rawValue)"; case .visitor(let v): "v.\(v.rawValue)"; case .souvenir(let f): "f.\(f.rawValue)" } }
    var page: Page {
        switch self { case .visitor: .pals; case .souvenir: .finds; case .happening(let h): h.kind == .rare ? .sky : h.kind == .visitor || h == .dustbunny ? .pals : .finds }
    }
    var title: String {
        switch self {
        case .visitor(let v): "\(v.title) the \(["button": "snail", "fennel": "moth", "puddle": "frog", "dot": "ladybird"][v.rawValue] ?? "pal")"
        case .souvenir(let f): f.title
        case .happening(let h): h.title.replacingOccurrences(of: "A ", with: "", options: .anchored).replacingOccurrences(of: "The ", with: "", options: .anchored).capitalizedFirst
        }
    }
    /// What he wrote next to it, in his own words.
    var note: String {
        switch self {
        case .visitor(.button): "Slowest friend, best friend. Took all week to say hi :3"
        case .visitor(.fennel): "Likes my light. I like Fennel. Fair trade."
        case .visitor(.puddle): "Damp and proud of it. Ribbit means hello, I checked."
        case .visitor(.dot): "Nine spots. I've heard about all nine. Twice."
        case .souvenir(let f): "Brought home from \(f.place.title). It lives on my shelf now :3"
        case .happening(let h): Entry.notes[h] ?? "Saw this once. Wrote it down so I'd never forget :3"
        }
    }
    private static let notes: [Happening: String] = [
        .firefly: "A tiny glowy, like me!! We blinked at each other for ages.", .duckling: "Thought I was its mum. I didn't correct it :3",
        .kitty: "She booped me first. I booped back. We're even.", .bee: "Bzz. Very busy. Didn't stay for tea.", .dustbunny: "Lives under things. Fast. Fluffy. A bit rude.",
        .feather: "Floaty. I tickled myself with it. Worth it.", .yarn: "Not a toy. Absolutely a toy.", .button: "I pressed it. I would press it again :3",
        .clover: "Four leaves! I'm keeping all the luck. Okay, some for you.", .pebble: "Shiny. Mine. That's the whole note.", .bubblewrap: "Pop. Pop. Pop. Best day of my life.",
        .treasure: "X marked the spot. I marked it back.", .golden: "Everything went gold for a bit. I held very still so it would stay.",
        .whale: "A WHALE. In the SKY. It smiled at me, I'm sure of it.", .meteors: "Made a wish on every single one. You're in most of them.",
        .rainbow: "Tried to find the end of it. Ran out of desktop.", .aurora: "The sky did a glow. Like me, but enormous :3", .jellyfish: "Wobbly sky jelly. Did not try to eat it. Thought about it.",
    ]
}

private extension String { var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() } }

/// When he first and last saw something, and how many times.
struct Sighting: Codable { var count = 0, first = Date(), last = Date() }

/// The book, plus his decor. Lives in the save as `book`.
struct Book: Codable {
    var seen: [String: Sighting] = [:]
    /// Decor he owns, and which of it is out in the room (one per spot).
    var decor: [String] = [], placed: [String] = []
    var spent = 0, pokes = 0
    init() {}
    /// Anything missing takes its default, so saves from before or after this keep loading.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        seen = (try? c.decodeIfPresent([String: Sighting].self, forKey: .seen)) ?? [:]
        decor = (try? c.decodeIfPresent([String].self, forKey: .decor)) ?? []; placed = (try? c.decodeIfPresent([String].self, forKey: .placed)) ?? []
        spent = (try? c.decodeIfPresent(Int.self, forKey: .spent)) ?? 0; pokes = (try? c.decodeIfPresent(Int.self, forKey: .pokes)) ?? 0
    }
    var out: [Decor] { placed.compactMap(Decor.init(rawValue:)) }
}

// MARK: Decor

enum Decor: String, Codable, CaseIterable, Identifiable {
    case fairylights, moonlantern, discoball, pennant, portrait, catclock, fishbowl, recordplayer, jellylamp, box, beanbag, whaleplush, heartrug, starrug, picnicrug
    var id: String { rawValue }
    /// Where it goes. One thing per spot.
    enum Spot: Int, CaseIterable { case ceiling, wall, left, right, rug
        var title: String { ["ceiling", "wall", "corner", "corner", "floor"][rawValue] }
    }
    var spot: Spot { Spot(rawValue: Decor.allCases.firstIndex(of: self)! / 3)! }
    var title: String {
        switch self {
        case .fairylights: "Fairy lights"; case .moonlantern: "Paper moon"; case .discoball: "Disco ball"; case .pennant: "Glim pennant"; case .portrait: "Portrait of me"; case .catclock: "Kitty clock"
        case .fishbowl: "Fish bowl"; case .recordplayer: "Record player"; case .jellylamp: "Jelly lamp"; case .box: "A box"; case .beanbag: "Beanbag"; case .whaleplush: "Whale plush"
        case .heartrug: "Heart rug"; case .starrug: "Star rug"; case .picnicrug: "Picnic rug"
        }
    }
    var price: Int { [.fairylights: 120, .moonlantern: 160, .discoball: 300, .pennant: 50, .portrait: 140, .catclock: 200, .fishbowl: 150, .recordplayer: 260, .jellylamp: 220, .box: 25, .beanbag: 180, .whaleplush: 350, .heartrug: 60, .starrug: 90, .picnicrug: 120][self]! }
    /// Some only go on sale once he's seen what they're based on.
    var needs: Entry? { switch self { case .catclock: .happening(.kitty); case .jellylamp: .happening(.jellyfish); case .whaleplush: .happening(.whale); default: nil } }
    var lockedHint: String { switch self { case .catclock: "Meet a kitty first"; case .jellylamp: "Spot a sky jellyfish first"; case .whaleplush: "See the sky whale first"; default: "" } }
    /// What he says when it arrives.
    var hello: String {
        switch self {
        case .fairylights: "Twinkly!! The whole room is twinkly now :3"; case .moonlantern: "A moon! For indoors! I'm in love."; case .discoball: "DISCO BALL. Put a song on. Please. Pleeease."
        case .pennant: "A flag with my face on it! Well. My :3"; case .portrait: "Is that... ME? I look amazing."; case .catclock: "Tick tock, says the kitty. Mrrp, says me."
        case .fishbowl: "A fish!! I'm calling him Fish."; case .recordplayer: "A record player! For vibes."; case .jellylamp: "A jelly in a jar! Like the sky one, but snuggly."
        case .box: "A BOX. Best present ever. Can I live in it?"; case .beanbag: "Squishy squishy flop :3"; case .whaleplush: "It's the sky whale!! A tiny one to hug!"
        case .heartrug: "A heart rug! The floor loves us."; case .starrug: "Stars on the floor! Now I can stand on the sky."; case .picnicrug: "Picnic time? Picnic time."
        }
    }
    /// When you poke it in the room.
    var pokes: [String] {
        switch self {
        case .fairylights: ["Blink blink. They're copying me.", "Don't tell them, but I'm brighter."]; case .moonlantern: ["Moon says hi. I said hi back.", "Like a tiny me, but rounder."]
        case .discoball: ["Sparkle sparkle.", "Works better with music. Hint hint :3", "*shimmy*"]; case .pennant: ["Team Glim! Go team!", "Rah rah! That's me!"]
        case .portrait: ["That's me! Hi, me!", "Good likeness. Could be shinier."]; case .catclock: ["Its eyes follow me. I respect that.", "Is it snack o'clock yet?"]
        case .fishbowl: ["Fish says blub.", "I would never eat Fish. Fish is family."]; case .recordplayer: ["Spin spin spin.", "I'd flip the record, but tiny paws."]
        case .jellylamp: ["Wobble.", "It's breathing. Is it breathing?"]; case .box: ["If I fits, I sits :3", "This is my box now. Sorry."]
        case .beanbag: ["*flop*", "It went pfff when I sat on it. Again!"]; case .whaleplush: ["*big hug*", "He remembers me. I think."]
        case .heartrug, .starrug, .picnicrug: ["Soft paws, soft floor.", "I'm standing on it right now :3"]
        }
    }
    /// Now and then, out of nowhere.
    var muse: String {
        switch self {
        case .fairylights: "Some of the fairy lights blink when I blink. Coincidence? :3"; case .moonlantern: "Two lanterns in one room. That's a lot of glow."
        case .discoball: "The disco ball is just waiting for a song. So am I."; case .pennant: "Every room needs a flag. Mine has a :3 on it."
        case .portrait: "I keep catching myself in that portrait. Hi again."; case .catclock: "The kitty clock says it's... kitty o'clock."
        case .fishbowl: "Fish and I had a staring contest. Fish won. Fish always wins."; case .recordplayer: "When the record spins I spin too. Solidarity."
        case .jellylamp: "Night light buddy. The jelly keeps watch :3"; case .box: "I sat in the box for an hour. Best hour."
        case .beanbag: "The beanbag still has my shape in it. Perfect."; case .whaleplush: "Do you think the real whale knows I have a tiny one?"
        case .heartrug: "The heart rug makes my toes happy."; case .starrug: "I'm standing on the stars. Very powerful."; case .picnicrug: "The picnic rug is ready whenever snacks are."
        }
    }
    /// Lights up or moves when music's on.
    var grooves: Bool { [.discoball, .recordplayer, .fairylights].contains(self) }
    /// Whether the room is hearing music. Set by the app, which knows what's playing.
    @MainActor static var hearing: @MainActor () -> Bool = { false }
}

// MARK: Stickers

extension Achievement {
    /// Stickers for the book and the decor. Added to `all`, so they show with his other stars.
    static let collecting: [Achievement] = [
        .init(id: "pal1", title: "New friend!", detail: "Put a pal in the book", reward: 15),
        .init(id: "pals", title: "Everybody's buddy", detail: "Meet every pal in the book", reward: 150),
        .init(id: "find10", title: "Pockets full", detail: "Collect 10 different finds", reward: 60),
        .init(id: "sky1", title: "Look up!", detail: "See something rare in the sky", reward: 40),
        .init(id: "whale", title: "Big blue hello", detail: "See the sky whale", reward: 120),
        .init(id: "book50", title: "Halfway there", detail: "Fill half the book", reward: 100),
        .init(id: "book", title: "Every page :3", detail: "Fill the whole book", reward: 400),
        .init(id: "decor1", title: "Home sweet lantern", detail: "Put out your first decor", reward: 15),
        .init(id: "cosy", title: "Maximum cosy", detail: "Decorate every spot in the room", reward: 80),
        .init(id: "decor", title: "Interior designer", detail: "Own every piece of decor", reward: 250),
        .init(id: "spend500", title: "Treat yourself", detail: "Spend 500 coins on decor", reward: 50),
        .init(id: "poke25", title: "Show and tell", detail: "Poke his decor 25 times", reward: 30),
    ]
}

extension PetStore {
    // MARK: Book

    func count(_ e: Entry) -> Int { if case .souvenir(let f) = e { return s.life.finds[f.rawValue] ?? 0 }; return s.book.seen[e.key]?.count ?? 0 }
    func has(_ e: Entry) -> Bool { count(e) > 0 }
    func filled(_ p: Entry.Page? = nil) -> (got: Int, of: Int) { let l = p.map(Entry.on) ?? Entry.all; return (l.filter(has).count, l.count) }

    /// Writes down a happening, if it's one for the book. True the first time.
    @discardableResult func collect(_ h: Happening) -> Bool { let e = Entry.happening(h); guard Entry.all.contains(e) else { return false }; return jot(e) }
    @discardableResult func jot(_ e: Entry) -> Bool {
        let t = now(), first = s.book.seen[e.key] == nil
        s.book.seen[e.key, default: Sighting(count: 0, first: t, last: t)].count += 1; s.book.seen[e.key]!.last = t
        if first { note("New in the book: \(e.title.lowercased()).") }
        checkBook(); return first
    }
    /// Notices book-worthy things in what happens to him.
    func collected(_ e: PetEvent) {
        switch e { case .knock(let v): jot(.visitor(v)); case .returned(.some): checkBook(); default: break }
    }
    func checkBook() {
        let pals = filled(.pals), all = filled()
        if pals.got > 0 { unlock("pal1") }; if pals.got == pals.of { unlock("pals") }
        if filled(.finds).got >= 10 { unlock("find10") }
        if filled(.sky).got > 0 { unlock("sky1") }; if has(.happening(.whale)) { unlock("whale") }
        if all.got * 2 >= all.of { unlock("book50") }; if all.got == all.of { unlock("book") }
    }

    // MARK: Decor

    func owns(_ d: Decor) -> Bool { s.book.decor.contains(d.rawValue) }
    func isOut(_ d: Decor) -> Bool { s.book.placed.contains(d.rawValue) }
    /// Why it isn't for sale yet, if it isn't.
    func locked(_ d: Decor) -> String? { d.needs.flatMap { has($0) || owns(d) ? nil : d.lockedHint } }
    /// Buys it and puts it out, or puts it out or away if he has it. Nil if it can't be had yet or you're short of coins.
    func pick(_ d: Decor) -> String? {
        if owns(d) { if isOut(d) { s.book.placed.removeAll { $0 == d.rawValue }; return "Back in the cupboard. Bye for now." }; place(d); return d.pokes.randomElement()! }
        guard locked(d) == nil, buy(d.price) else { return nil }
        s.book.decor.append(d.rawValue); s.book.spent += d.price; place(d); note("Bought \(d.title.lowercased()) for the room.")
        if s.book.spent >= 500 { unlock("spend500") }; if Decor.allCases.allSatisfy(owns) { unlock("decor") }
        return d.hello
    }
    private func place(_ d: Decor) {
        s.book.placed.removeAll { Decor(rawValue: $0)?.spot == d.spot }; s.book.placed.append(d.rawValue)
        unlock("decor1"); if Set(s.book.out.map(\.spot)).count == Decor.Spot.allCases.count { unlock("cosy") }
    }
    /// What's already in the spot this would go, if it's something else.
    func clash(_ d: Decor) -> Decor? { s.book.out.first { $0.spot == d.spot && $0 != d } }
    /// Poking something in the room.
    func poke(_ d: Decor) -> String { s.book.pokes += 1; if s.book.pokes >= 25 { unlock("poke25") }; s.joy = min(100, s.joy + 1); return Brain.fresh(d.pokes) ?? d.pokes[0] }
    /// Something about his room, now and then, instead of his usual chatter.
    func decorMusing(_ roll: Double = .random(in: 0..<1)) -> String? {
        let out = s.book.out; guard !out.isEmpty, roll < 0.22 else { return nil }
        return Brain.fresh(out.map(\.muse) + (out.count >= 4 ? ["I love what we've done with the place :3", "Our lantern is the cosiest lantern."] : []))
    }
}

// MARK: Pictures

/// Little die-cut stickers, 24 x 24, one look per achievement.
enum StickerArt {
    private static let inks: [(RGB, RGB)] = [(0xFF8FB0, 0xE0607F), (0xFFE27A, 0xE0B03C), (0x7FE0CF, 0x3FAF9C), (0xA79BF0, 0x7466C8), (0xFFB46B, 0xE0803C), (0x9BD86B, 0x62A83C), (0x8FC8FF, 0x4F8FD6)]
    static func seed(_ id: String) -> Int { id.unicodeScalars.reduce(7) { ($0 &* 31 &+ Int($1.value)) & 0xFFFFF } }
    static func sticker(_ id: String, got: Bool) -> PixelCanvas {
        let c = PixelCanvas(24, 24), k = seed(id), (base, deep) = inks[k % inks.count], shape = k / 7 % 4, face = k / 28 % 4
        func fill(_ col: RGB, _ grow: Double) {
            switch shape {
            case 0: c.ellipse(12, 12, 8 + grow, 8 + grow, col)
            case 1: let pts = (0..<10).map { i -> (Double, Double) in let r = (i % 2 == 0 ? 10.5 : 5.5) + grow, q = Double(i) * .pi / 5 - .pi / 2; return (12 + cos(q) * r, 12.5 + sin(q) * r) }; c.poly(pts, col)
            case 2: c.ellipse(8, 9, 5 + grow, 5 + grow, col); c.ellipse(16, 9, 5 + grow, 5 + grow, col); c.poly([(2.5 - grow, 10.5), (21.5 + grow, 10.5), (12, 21 + grow)], col)
            default: for q in stride(from: 0.0, to: 2 * .pi, by: .pi / 3) { c.ellipse(12 + cos(q) * 5, 12 + sin(q) * 5, 4 + grow, 4 + grow, col) }; c.ellipse(12, 12, 5 + grow, 5 + grow, col)
            }
        }
        guard got else { fill(Ink.paperEdge, 1); fill(Ink.paperLo, 0); c.text("?", 10, 9, Ink.paperEdge); return c }
        fill(0xFFFFFF, 1.5); fill(deep, 0); fill(base, -1.2)
        c.set(8, 7, 0xFFFFFF, 0.8); c.set(9, 6, 0xFFFFFF, 0.6) // shine
        let y = shape == 2 ? 10 : 11
        func cat(_ y: Int) { for (i, x) in (10...14).enumerated() { c.set(x, y + i % 2, Ink.dark) } }
        switch face {
        case 0: c.rect(9, y, 1, 2, Ink.dark); c.rect(14, y, 1, 2, Ink.dark); cat(y + 3) // :3
        case 1: for x in [8, 13] { c.set(x, y + 1, Ink.dark); c.set(x + 1, y, Ink.dark); c.set(x + 2, y + 1, Ink.dark) }; c.rect(11, y + 3, 2, 1, Ink.dark) // ^^
        case 2: c.rect(9, y, 1, 2, Ink.dark); c.rect(14, y, 1, 2, Ink.dark); c.ellipse(12, Double(y) + 3.5, 1.4, 1.1, Ink.dark); c.set(8, y + 2, 0xFF6F91); c.set(15, y + 2, 0xFF6F91) // o
        default: c.rect(8, y + 1, 2, 1, Ink.dark); c.rect(14, y, 1, 2, Ink.dark); cat(y + 3) // wink :3
        }
        return c
    }
}

/// Pictures for the book: what each entry looks like, trimmed to fit a small cell.
enum BookArt {
    private static var cache: [String: PixelCanvas] = [:]
    static func icon(_ e: Entry) -> PixelCanvas {
        if let c = cache[e.key] { return c }
        let c: PixelCanvas
        switch e {
        case .visitor(let v): c = LifeArt.visitor(v, t: 0.5)
        case .souvenir(let f): c = LifeArt.find(f)
        case .happening(let h): c = art[h]?() ?? sparkle()
        }
        let o = c.w > 60 ? shrink(c, 4) : c.trimmed(); cache[e.key] = o; return o
    }
    /// Just the outline in paper, for what he hasn't found yet.
    static func shadow(_ c: PixelCanvas) -> PixelCanvas { let o = PixelCanvas(c.w, c.h); for i in 0..<c.px.count where c.px[i] >> 24 > 0 { o.px[i] = 0xFF000000 | Ink.paperEdge }; return o }
    private static func shrink(_ c: PixelCanvas, _ k: Int) -> PixelCanvas { let o = PixelCanvas(c.w / k, c.h / k); for y in 0..<o.h { for x in 0..<o.w { o.px[y * o.w + x] = c.px[(y * k + k / 2) * c.w + x * k + k / 2] } }; return o.trimmed() }
    private static let art: [Happening: () -> PixelCanvas] = [
        .firefly: { HappenArt.firefly(0.3, lit: 1) }, .duckling: { HappenArt.duckling(0, walking: false, left: false) }, .kitty: { HappenArt.kitty(0, pose: 1, left: false) },
        .bee: { HappenArt.bee(0, left: false) }, .jellyfish: { HappenArt.jellyfish(0.4, alpha: 1) }, .feather: { HappenArt.feather(0) }, .yarn: { HappenArt.yarn(0.4) },
        .button: { HappenArt.button(pressed: false) }, .clover: { HappenArt.clover(0) }, .pebble: { HappenArt.pebble(0.6) }, .bubblewrap: { HappenArt.bubblewrap(popped: 3) },
        .whale: { HappenArt.whale(0, left: false) }, .rainbow: { HappenArt.rainbow(1) }, .aurora: { HappenArt.aurora(1, alpha: 1) }, .treasure: { HappenArt.map(0) },
        .dustbunny: { HappenArt.dustbunny(0, left: false) }, .golden: { golden() }, .meteors: { meteors() },
    ]
    private static func golden() -> PixelCanvas {
        let c = PixelCanvas(24, 24); c.ellipse(12, 12, 9, 9, HappenArt.gold, 0.25); c.ellipse(12, 12, 5, 5, HappenArt.gold, 0.6)
        for q in stride(from: 0.0, to: 2 * .pi, by: .pi / 4) { c.line(12 + cos(q) * 5, 12 + sin(q) * 5, 12 + cos(q) * 10, 12 + sin(q) * 10, HappenArt.gold) }
        c.ellipse(12, 12, 3, 3, 0xFFF6C8); return c
    }
    private static func meteors() -> PixelCanvas {
        let c = PixelCanvas(26, 22); c.rect(0, 0, 26, 22, 0x1E1A3C)
        for (x, y, l) in [(20.0, 3.0, 9.0), (13, 9, 7), (22, 13, 6)] { c.line(x, y, x - l, y + l * 0.6, 0x8FA9FF); c.set(Int(x), Int(y), 0xFFFFFF); c.set(Int(x) - 1, Int(y), 0xFFF6C8) }
        for (x, y) in [(3, 4), (6, 15), (17, 19), (9, 2)] { c.set(x, y, 0xE9E2FF) }; return c
    }
    private static func sparkle() -> PixelCanvas { let c = PixelCanvas(16, 16); c.line(8, 1, 8, 15, 0xFFE27A); c.line(1, 8, 15, 8, 0xFFE27A); c.ellipse(8, 8, 2.5, 2.5, 0xFFF6C8); return c }
}

/// His decor, drawn into the room. The room is 168 x 126 with the floor from y 88; he walks x 34 to 134.
enum DecorArt {
    /// Behind him: everything is, the rug included.
    static func room(_ c: PixelCanvas, _ out: [Decor], t: Double, music: Bool) { for d in out.sorted(by: { $0.spot.rawValue > $1.spot.rawValue }) { draw(c, d, t: t, music: music) } }
    /// Where each spot is in the room, for pokes. The rug isn't pokeable: he's standing on it.
    static func spot(_ s: Decor.Spot) -> (x: ClosedRange<Double>, y: ClosedRange<Double>)? {
        switch s { case .ceiling: (0...168, 0...30); case .wall: (2...30, 28...66); case .left: (0...32, 72...106); case .right: (136...168, 72...104); case .rug: nil }
    }
    static func hit(_ out: [Decor], _ x: Double, _ y: Double) -> Decor? { out.first { d in spot(d.spot).map { $0.x.contains(x) && $0.y.contains(y) } ?? false } }
    /// A shop picture: the thing on its own, trimmed.
    static func icon(_ d: Decor) -> PixelCanvas {
        let c = PixelCanvas(SceneArt.w, SceneArt.h); draw(c, d, t: 1.3, music: true, icon: true); let o = c.trimmed()
        guard o.w > 44 else { return o }
        let k = (o.w + 43) / 44, s = PixelCanvas(o.w / k, o.h / k); for y in 0..<s.h { for x in 0..<s.w { s.px[y * s.w + x] = o.px[(y * k) * o.w + x * k] } }; return s
    }

    static func draw(_ c: PixelCanvas, _ d: Decor, t: Double, music: Bool, icon: Bool = false) {
        let warm: RGB = 0xFFE27A
        switch d {
        case .fairylights:
            let cols: [RGB] = [0xFF8FB0, 0xFFE27A, 0x7FE0CF, 0xA79BF0, 0xFFB46B], end = icon ? 40.0 : 168
            for x in stride(from: 0.0, through: end, by: 1) { c.set(Int(x), Int(3 + sin(x / end * .pi * (icon ? 1 : 4)) * -3 + 3), 0x3B2F2A) }
            for (i, x) in stride(from: 5.0, to: end, by: 11).enumerated() {
                let y = 3 + sin(x / end * .pi * (icon ? 1 : 4)) * -3 + 5, on = music ? sin(t * 6 + Double(i) * 1.7) > -0.2 : sin(t * 1.4 + Double(i)) > -0.6, col = cols[i % cols.count]
                if on { c.ellipse(x, y + 1, 3, 3, col, 0.25) }; c.rect(Int(x), Int(y), 2, 3, on ? col : mix(col, 0x3B2F2A, 0.55))
            }
        case .moonlantern:
            let x = icon ? 10.0 : 30, sw = icon ? 0 : sin(t * 0.9) * 1.2
            c.line(x, 0, x + sw, 10, 0x3B2F2A); c.ellipse(x + sw, 18, 9, 9, warm, 0.18); c.ellipse(x + sw, 18, 7, 7, 0xFFF3CF)
            c.ellipse(x + sw + 2.5, 17, 5.5, 6.5, 0xF4DFA8); for k in [-4.0, 0, 4] { c.line(x + sw + k * 0.6, 11.5, x + sw + k, 24.5, 0xEAD39A) }; c.rect(Int(x + sw) - 2, 10, 4, 2, 0x8F6A52)
        case .discoball:
            let x = icon ? 10.0 : 140, spin = t * 3
            c.line(x, 0, x, 9, 0x6B5849); c.ellipse(x, 15, 6, 6, 0xB9C2CC)
            for gy in 0..<4 { for gx in 0..<4 { let lit = sin(spin + Double(gx * 3 + gy)) > 0.3; c.set(Int(x) - 3 + gx * 2, 11 + gy * 2, lit ? 0xFFFFFF : 0x8A93A0) } }
            c.outline(Ink.dark)
            if music, !icon { for i in 0..<14 { let q = Double(i) * 0.9 + spin * 0.6, r = 20 + Double(i % 5) * 18; let sx = x + cos(q) * r * 1.3, sy = 18 + abs(sin(q)) * r * 0.9; c.set(Int(sx), Int(sy), [0xFF8FB0, 0xFFE27A, 0x7FE0CF, 0xFFFFFF][i % 4], 0.85); c.set(Int(sx) + 1, Int(sy), 0xFFFFFF, 0.4) } }
        case .pennant:
            let x = icon ? 0 : 5, y = icon ? 0 : 40, w = sin(t * 1.8) * 0.8
            c.rect(x, y, 2, 3, 0x8F6A52); c.poly([(Double(x) + 2, Double(y)), (Double(x) + 23, Double(y) + 5 + w), (Double(x) + 2, Double(y) + 11)], 0xE5566D); c.poly([(Double(x) + 2, Double(y)), (Double(x) + 23, Double(y) + 5 + w), (Double(x) + 2, Double(y) + 2)], 0xFF8FB0)
            c.rect(x + 7, y + 4, 1, 1, 0xFFFFFF); c.rect(x + 7, y + 6, 1, 1, 0xFFFFFF); c.set(x + 10, y + 4, 0xFFFFFF); c.set(x + 11, y + 5, 0xFFFFFF); c.set(x + 10, y + 6, 0xFFFFFF) // :3, sideways
        case .portrait:
            let x = icon ? 0 : 6, y = icon ? 0 : 34
            c.rect(x, y, 20, 22, Ink.brassLo); c.rect(x + 1, y + 1, 18, 20, Ink.brass); c.rect(x + 3, y + 3, 14, 16, 0x3B3266)
            c.ellipse(Double(x) + 10, Double(y) + 12, 6, 6, 0xFFE27A, 0.3); c.ellipse(Double(x) + 10, Double(y) + 12, 4.5, 4.5, 0xFFD06B); c.poly([(Double(x) + 7, Double(y) + 8), (Double(x) + 10, Double(y) + 4), (Double(x) + 13, Double(y) + 8)], 0xFFB45A)
            c.set(x + 8, y + 11, Ink.dark); c.set(x + 12, y + 11, Ink.dark); for k in 0..<5 { c.set(x + 8 + k, y + 13 + k % 2, Ink.dark) } // :3
            c.set(x + 3, y + 3, Ink.brassHi)
        case .catclock:
            let x = icon ? 7.0 : 16, y = icon ? 0.0 : 30, sw = sin(t * 3)
            c.poly([(x - 6, y + 4), (x - 5, y - 1 + 1), (x - 2, y + 2)], 0x2B2030); c.poly([(x + 2, y + 2), (x + 5, y), (x + 6, y + 4)], 0x2B2030)
            c.ellipse(x, y + 7, 6.5, 5.5, 0x2B2030); c.rect(Int(x) - 5, Int(y) + 12, 11, 12, 0x2B2030); c.ellipse(x, y + 17, 4, 4, 0xF1E7CC)
            c.line(x, y + 17, x, y + 14.5, Ink.dark); c.line(x, y + 17, x + 2, y + 18, Ink.dark)
            for s in [-2.5, 2.5] { c.ellipse(x + s, y + 6, 1.6, 1.4, 0xFFFFFF); c.set(Int(x + s + sw), Int(y) + 6, Ink.dark) }
            c.set(Int(x) - 1, Int(y) + 9, 0xFFFFFF); c.set(Int(x), Int(y) + 10, 0xFFFFFF); c.set(Int(x) + 1, Int(y) + 9, 0xFFFFFF)
            c.line(x, y + 24, x + sw * 4, y + 31, 0x2B2030, width: 2)
        case .fishbowl:
            let x = icon ? 10.0 : 15, y = icon ? 0.0 : 80, fx = x + sin(t * 1.2) * 3.5, left = cos(t * 1.2) < 0
            if !icon { c.rect(Int(x) - 7, Int(y) + 15, 14, 3, 0x8F6A52); c.rect(Int(x) - 6, Int(y) + 18, 2, 8, 0x6E4A26); c.rect(Int(x) + 4, Int(y) + 18, 2, 8, 0x6E4A26) }
            c.ellipse(x, y + 8, 9, 8, 0xCFEFFF, 0.55); c.rect(Int(x) - 7, Int(y) + 5, 14, 1, 0xE9F8FF); c.ellipse(x, y + 10, 8, 5, 0x6FC3E8, 0.55)
            c.ellipse(fx, y + 10, 2.6, 1.6, 0xFF9A4A); c.poly(left ? [(fx + 2, y + 10), (fx + 4.5, y + 8), (fx + 4.5, y + 12)] : [(fx - 2, y + 10), (fx - 4.5, y + 8), (fx - 4.5, y + 12)], 0xFF7A3A); c.set(Int(fx + (left ? -1 : 1)), Int(y) + 9, Ink.dark)
            if sin(t * 2.3) > 0.7 { c.set(Int(x) + 2, Int(y) + 3, 0xFFFFFF, 0.8) }
            c.rect(Int(x) - 4, Int(y) + 15, 9, 1, 0x7FB06B)
        case .recordplayer:
            let x = icon ? 0.0 : 3, y = icon ? 0.0 : 86
            c.rect(Int(x), Int(y) + 8, 26, 12, 0xA9734E); c.rect(Int(x), Int(y) + 8, 26, 2, 0xC99A6E); c.rect(Int(x) + 2, Int(y) + 12, 22, 1, 0x8A5A3C); c.rect(Int(x) + 2, Int(y) + 16, 22, 1, 0x8A5A3C)
            c.rect(Int(x) + 1, Int(y) + 4, 24, 4, 0x6E4A26); c.ellipse(x + 11, y + 5, 8, 2.4, 0x1B1533); c.ellipse(x + 11, y + 5, 2.4, 0.9, 0xE5566D)
            if music { let q = t * 8; c.set(Int(x + 11 + cos(q) * 6), Int(y + 5 + sin(q) * 1.6), 0x8A8F9C) }
            c.line(x + 22, y + 2, x + 19, y + (music ? 5 : 3), 0xB9C2CC)
            if music, !icon { for i in 0..<2 { let p = (t * 0.6 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1); let nx = Int(x + 8 + Double(i) * 8 + sin(p * 6) * 2), ny = Int(y - p * 18), col: RGB = [0xFFE27A, 0x7FE0CF][i]; c.rect(nx, ny + 3, 2, 2, col, 1 - p); c.rect(nx + 1, ny, 1, 3, col, 1 - p); c.set(nx + 2, ny, col, 1 - p) } }
        case .jellylamp:
            let x = icon ? 7.0 : 16, y = icon ? 0.0 : 78, pulse = sin(t * 2.2), jy = y + 9 + sin(t * 1.1) * 1.5
            c.ellipse(x, y + 11, 11, 12, 0xF7A8E0, 0.12 + 0.06 * pulse)
            c.rect(Int(x) - 6, Int(y) + 2, 13, 18, 0xE9F2FF, 0.35); c.rect(Int(x) - 6, Int(y) + 2, 1, 18, 0xFFFFFF, 0.6); c.rect(Int(x) - 7, Int(y), 15, 2, 0x8F6A52); c.rect(Int(x) - 7, Int(y) + 20, 15, 4, 0x8F6A52)
            for yy in 0..<4 { let r = (3.6 + pulse * 0.5) * sqrt(1 - pow(Double(3 - yy) / 4, 2)); c.line(x - r, jy - 3 + Double(yy), x + r, jy - 3 + Double(yy), 0xF7A8E0) }
            for k in [-2.0, 0, 2] { for j in 0..<5 { c.set(Int(x + k + sin(t * 3 + Double(j) + k) * 0.8), Int(jy) + 1 + j, 0xE58CCB, 1 - Double(j) / 6) } }
            c.set(Int(x) - 1, Int(jy) - 2, 0xFFFFFF)
        case .box:
            let x = icon ? 0 : 140, y = icon ? 0 : 88
            c.rect(x, y + 4, 24, 14, 0xC9945A); c.rect(x, y + 4, 24, 2, 0xA9773F); c.rect(x + 11, y + 6, 2, 12, 0xE0B07A, 0.6)
            c.poly([(Double(x), Double(y) + 4), (Double(x) - 4, Double(y) - 1), (Double(x) + 6, Double(y) + 2)], 0xDDA86C); c.poly([(Double(x) + 24, Double(y) + 4), (Double(x) + 28, Double(y) - 1), (Double(x) + 18, Double(y) + 2)], 0xDDA86C)
            c.rect(x + 3, y + 10, 6, 1, 0xA9442E); c.rect(x + 15, y + 10, 6, 1, 0xA9442E); c.set(x + 5, y + 9, 0xA9442E); c.set(x + 17, y + 9, 0xA9442E) // this way up
            if !icon, sin(t * 0.4) > 0.85 { c.rect(x + 8, y + 5, 2, 2, Ink.dark); c.rect(x + 14, y + 5, 2, 2, Ink.dark) } // who's in there?
        case .beanbag:
            let x = icon ? 14.0 : 152, y = icon ? 9.0 : 96, sq = sin(t * 0.7) * 0.4
            c.ellipse(x, y + 1, 13 + sq, 8 - sq, 0x8E80D6); c.ellipse(x - 2, y - 2, 9, 5, 0xA79BF0); c.ellipse(x - 4, y - 4, 3, 1.5, 0xC9C0FF); c.line(x - 6, y + 3, x + 2, y + 5, 0x6F5FB8); c.outline(Ink.dark)
        case .whaleplush:
            let x = icon ? 13.0 : 151, y = icon ? 8.0 : 94
            c.poly([(x + 9, y), (x + 15, y - 5), (x + 13, y + 1), (x + 15, y + 5)], 0x4E6FA6); c.ellipse(x, y, 10, 6.5, 0x5B7FB8); c.ellipse(x - 1, y + 3, 8, 3, 0xC4DAF2)
            c.set(Int(x) - 6, Int(y) - 1, Ink.dark); c.ellipse(x - 7, y + 1.5, 1.4, 0.8, 0xF4A3B8); c.set(Int(x) - 9, Int(y) + 2, Ink.dark); c.set(Int(x) - 8, Int(y) + 3, Ink.dark)
            for k in 0..<3 { c.set(Int(x) - 2 + k * 2, Int(y) + 5, 0xE9DFC8) } // stitches
            c.outline(Ink.dark)
        case .heartrug:
            let x = icon ? 26.0 : 84, y = icon ? 9.0 : 110
            c.ellipse(x - 11, y - 2, 15, 7, 0xC94B78); c.ellipse(x + 11, y - 2, 15, 7, 0xC94B78); c.poly([(x - 26, y), (x + 26, y), (x, y + 9)], 0xC94B78)
            c.ellipse(x - 11, y - 2, 12, 5, 0xFF8FB0); c.ellipse(x + 11, y - 2, 12, 5, 0xFF8FB0); c.poly([(x - 22, y - 0.5), (x + 22, y - 0.5), (x, y + 6.5)], 0xFF8FB0)
        case .starrug:
            let x = icon ? 30.0 : 84, y = icon ? 9.0 : 110
            c.ellipse(x, y, 30, 9, 0x2A2F6A); c.ellipse(x, y, 27, 7.5, 0x3B4290)
            for (i, (dx, dy)) in [(-18.0, -2.0), (-6, 3), (8, -3), (19, 2), (-12, 5), (2, -5), (14, 5)].enumerated() { let tw = sin(t * 2 + Double(i)) > 0.4; c.set(Int(x + dx), Int(y + dy), 0xFFE27A); if tw { c.set(Int(x + dx) + 1, Int(y + dy), 0xFFF6C8, 0.7); c.set(Int(x + dx), Int(y + dy) - 1, 0xFFF6C8, 0.7) } }
        case .picnicrug:
            let x = icon ? 28.0 : 84, y = icon ? 8.0 : 110
            c.poly([(x - 24, y - 7), (x + 24, y - 7), (x + 30, y + 7), (x - 30, y + 7)], 0xFFFFFF)
            for row in 0..<4 { for col in 0..<8 where (row + col) % 2 == 0 { let fy = y - 7 + Double(row) * 3.5, spread = 24 + Double(row) * 1.6, fx = x - spread + Double(col) * spread / 4; c.rect(Int(fx), Int(fy), Int(spread / 4) + 1, 4, 0xE5566D) } }
            c.ellipse(x + 20, y - 6, 3, 1.5, 0xC9654B) // a crumb, or a cookie
        }
    }
}
