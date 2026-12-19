import Foundation

// What Glim dreams about while he sleeps: his day, your music, his pals and things he still remembers.
// Shown as a little thought cloud over his head, mumbled about in his sleep, and told to you when he wakes.
// Foundation only, so the rule checks can run it. The part that runs it on screen is Dreamer.swift.

enum DreamScene: String, Codable, CaseIterable {
    case feast, song, flying, you, pal, trip, bath, moon, giant, snow, fishing, hats, sheep, coins, ancestor, ball, chase, dark
    /// The wobbly ones. A pat while he's having one turns it nice.
    var bad: Bool { self == .chase || self == .dark }
    var title: String {
        switch self {
        case .feast: "A snack storm"; case .song: "A sky concert"; case .flying: "Flying"; case .you: "You"; case .pal: "An old pal"; case .trip: "Going back"
        case .bath: "A bubble sea"; case .moon: "Sitting on the moon"; case .giant: "Being enormous"; case .snow: "Snow"; case .fishing: "Fishing for stars"; case .hats: "All the hats"
        case .sheep: "Counting sheep"; case .coins: "Swimming in coins"; case .ancestor: "Someone from before"; case .ball: "The biggest ball"; case .chase: "Being chased"; case .dark: "The dark"
        }
    }
}

/// One dream. `about` is the detail that makes it his: a food, a song, a pal, a place, a name.
struct Dream: Codable, Equatable {
    var scene: DreamScene, about = "", at = Date(), seed = 0.0
    /// A wobbly dream that a pat turned nice.
    var soothed = false
    init(_ scene: DreamScene, _ about: String = "", at: Date = Date(), seed: Double = .random(in: 0...1)) { self.scene = scene; self.about = about; self.at = at; self.seed = seed }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        scene = (try? c.decodeIfPresent(DreamScene.self, forKey: .scene)) ?? .moon; about = (try? c.decodeIfPresent(String.self, forKey: .about)) ?? ""
        at = (try? c.decodeIfPresent(Date.self, forKey: .at)) ?? Date(); seed = (try? c.decodeIfPresent(Double.self, forKey: .seed)) ?? 0.5; soothed = (try? c.decodeIfPresent(Bool.self, forKey: .soothed)) ?? false
    }
    var bad: Bool { scene.bad && !soothed }
    private func one(_ l: [String]) -> String { l[Int(seed * 997) % l.count] }

    /// A pal's name, for the stories.
    var pal: String { Dream.pals[about]?.name ?? "a little friend" }
    static let pals: [String: (name: String, line: String)] = [
        "kitty": ("the ginger kitty", "We napped in a sunbeam the size of a house."), "duckling": ("the duckling", "It taught me to swim. I taught it to glow. Fair trade."),
        "firefly": ("a firefly", "We blinked in Morse code all night. I don't know Morse code."), "bee": ("the busy bee", "It let me hold the honey. Then it wanted it back."),
        "jellyfish": ("a sky jellyfish", "We wobbled. Just wobbled. It was perfect."), "whale": ("the sky whale", "It let me ride on its head! Prepare for takeoff!"),
        "dustbunny": ("a dust bunny", "It was the size of a cloud. Very soft. Very rude."), "chicken": ("THAT chicken", "It was huge. It said bawk. I said no."),
        "bird": ("the bird", "It sat on my head again. I let it. Friends do that."), "snail": ("the snail", "We raced. It won. I let it. (I didn't let it.)"),
        "ghost": ("the ghost", "It said boo. I said boo back. Now we're pen pals."), "ufo": ("the UFO", "They beamed me up and gave me a snack. Ten out of ten."),
        "frog": ("a frog", "It hopped on every lily pad and I hopped after it. Hopping buddies."), "button": ("Button the snail", "Button finally arrived somewhere on time."),
        "fennel": ("Fennel the moth", "Fennel and I sat around a lamp and said nice things."), "puddle": ("Puddle", "Puddle splashed me and I splashed back. Twice."), "dot": ("Dot", "Dot showed me a dot. It was a very good dot."),
    ]

    /// What he tells you when he wakes up.
    var story: String {
        if scene.bad, soothed { return one(["I had a wobbly dream, then something warm patted it away. Was that you?", "There was a scary bit, but then it turned into hugs. Thank you.", "A bad dream tried to get me. You booped it. It didn't come back."]) }
        switch scene {
        case .feast: return one(["I dreamt it rained \(about.lowercased()). I just stood there with my mouth open.", "I had a dream about \(about.lowercased()). A really, really big one. I ate the whole thing.", "There was a \(about.lowercased()) mountain and I was the mountain climber. And the mountain eater."])
        case .song: return one(["I dreamt \(about) was playing in the sky and the stars danced. I danced too. Obviously.", "\(about) was in my dream! Turned all the way up. The clouds were bopping.", "I had \(about) stuck in my dream. Not complaining."])
        case .flying: return one(["I dreamt I could fly! Tiny wings. Big flaps.", "I was flying over the clouds and I wasn't even scared. Okay, a little.", "I flew to the top of the sky and waved at you. Did you see?"])
        case .you: return one(["I dreamt about you! You were a giant cursor and you booped me. Ten out of ten.", "You were in my dream. We just sat together. We didn't have to do anything.", "I dreamt you gave me SO many pats. Can we make that real?"])
        case .pal: return one(["I dreamt about \(pal)! \(Dream.pals[about]?.line ?? "We had the best time.")", "\(pal.prefix(1).uppercased() + pal.dropFirst()) was in my dream. \(Dream.pals[about]?.line ?? "It was lovely.")"])
        case .trip: return one(["I dreamt I was back in \(about). It smelled exactly right.", "I went to \(about) in my sleep! Didn't even need to pack.", "\(about) again, in my dream. I brought you a souvenir. It didn't make it out."])
        case .bath: return one(["I dreamt the whole world was a bubble bath. I was the cleanest I've ever been.", "I swam in a sea of bubbles. Pop pop pop.", "Bubbles. Everywhere. Best dream."])
        case .moon: return one(["I sat on the moon and dangled my feet. You could see your house from there.", "The moon let me borrow it for a bit. It's very bouncy up there.", "I dreamt I was on the moon counting stars. I got to eleven."])
        case .giant: return one(["I dreamt I was ENORMOUS. Your windows were tiny. I was gentle. Mostly.", "I was the size of your whole screen. I stepped on a tab. Sorry.", "Big Glim dream. Huge. I could see my house from there."])
        case .snow: return one(["I dreamt it snowed glitter. I made a snow-Glim. He was handsome.", "Snow dream! I caught a snowflake on my tongue and it tasted like toast.", "Everything was white and soft and I rolled around in it."])
        case .fishing: return one(["I went fishing off a cloud and caught a star. I threw it back. It looked worried.", "I fished in the sky all night. Caught a star, a sock, and a star.", "I caught a star in my dream! It was warm. Like me."])
        case .hats: return one(["I dreamt I wore every hat at once. I was very tall and very fancy.", "Hat dream! I changed hats every second. Fashion!", "I had a dream about my hats. They were all talking. The \(about.lowercased()) was the loudest."])
        case .sheep: return one(["I was counting sheep, then I fell asleep in my dream. Is that allowed?", "Sheep dream. I got to \(3 + Int(seed * 7)). Then they all wanted pats.", "The sheep jumped over a fence and then over me. Rude. Fluffy, though."])
        case .coins: return one(["I dreamt I swam in all my coins. Like a very small dragon.", "Coins! A whole pool of them! I did a cannonball.", "I was rich in my dream. I spent it all on snacks for you."])
        case .ancestor: return one(["I dreamt about \(about). They said I'm doing great.", "\(about) visited me in my sleep. Their glow was warm, like a hug.", "I met \(about) in a dream. They told me to look after you."])
        case .ball: return one(["I dreamt about a ball as big as a house. It wasn't a ball. It never is.", "The ball was huge and I was tiny and we rolled everywhere.", "Ball dream. It was the best ball. It never stopped bouncing."])
        case .chase: return one(["I had a wobbly dream. Something big was chasing me. Can I sit near you for a bit? :<", "A giant vacuum chased me in my dream. Vrrrr. I'm okay. I think.", "Bad dream. I was running and running. Hold my paw?"])
        case .dark: return one(["I dreamt it got really dark and I couldn't find you. Don't go anywhere, okay? :<", "My glow went tiny in my dream. Then I woke up and you were here. Phew.", "Everything was dark and quiet. I don't like that one."])
        }
    }
    /// What he mumbles while it's going on.
    var mumbles: [String] {
        switch scene {
        case .feast: ["mmm... more \(about.lowercased())...", "nom... nom...", "*chews in his sleep*"]
        case .song: ["*hums in his sleep*", "mm hm hmm... ♪", "*wiggles to the dream music*"]
        case .flying: ["wheee... zzz...", "*flaps*", "higher..."]
        case .you: ["mmm... you're here...", "*purrs in his sleep*", "pat... pat..."]
        case .pal: ["hi \(pal)...", "zzz... friend...", "*waves in his sleep*"]
        case .trip: ["\(about.lowercased())... zzz...", "*sniff sniff*", "mm... souvenir..."]
        case .bath: ["pop... pop...", "bubbles...", "*splashes*"]
        case .moon: ["moon... bouncy...", "*dangles feet*", "zzz... stars..."]
        case .giant: ["I'm... so big...", "*stomp*... sorry...", "zzz... wow..."]
        case .snow: ["snow...", "brrr... zzz...", "*catches a snowflake*"]
        case .fishing: ["got one... zzz...", "*reels in*", "star... shiny..."]
        case .hats: ["fancy... zzz...", "*adjusts hat in his sleep*", "one more hat..."]
        case .sheep: ["one... two... zzz...", "baa...", "\(2 + Int(seed * 5))... zzz..."]
        case .coins: ["mine... all mine...", "*jingle*", "coins... zzz..."]
        case .ancestor: ["\(about.lowercased())... hi...", "mm... warm...", "*smiles in his sleep*"]
        case .ball: ["boing... boing...", "ball...", "*kicks in his sleep*"]
        case .chase: ["nnn... no...", "go away... vrrr...", "*whimpers*"]
        case .dark: ["where'd you go...", "nnn... dark...", "*tiny whimper*"]
        }
    }
    /// A line for the journal.
    var diary: String {
        if scene.bad, soothed { return "Had a wobbly dream about \(scene == .chase ? "being chased" : "the dark"), and you patted it away." }
        switch scene {
        case .feast: return "Dreamt about \(about.lowercased())."; case .song: return "Dreamt \(about) was playing in the sky."; case .pal: return "Dreamt about \(pal)."
        case .trip: return "Dreamt about going back to \(about)."; case .ancestor: return "Dreamt about \(about)."; case .hats: return "Dreamt about wearing every hat."
        case .chase: return "Had a wobbly dream about being chased."; case .dark: return "Had a wobbly dream about the dark."
        default: return "Dreamt about \(scene.title.lowercased())."
        }
    }
}

/// Every dream he's had lately. Lives in the save as `dreams`.
struct DreamDiary: Codable {
    var log: [Dream] = []
    var count = 0, wobbly = 0, soothed = 0
    init() {}
    /// Anything missing takes its default, so saves from before or after this keep loading.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        log = (try? c.decodeIfPresent([Dream].self, forKey: .log)) ?? []; count = (try? c.decodeIfPresent(Int.self, forKey: .count)) ?? 0
        wobbly = (try? c.decodeIfPresent(Int.self, forKey: .wobbly)) ?? 0; soothed = (try? c.decodeIfPresent(Int.self, forKey: .soothed)) ?? 0
    }
    mutating func keep(_ d: Dream) { log.insert(d, at: 0); if log.count > 40 { log.removeLast(log.count - 40) }; count += 1; if d.scene.bad { wobbly += 1 }; if d.soothed { soothed += 1 } }
    var last: Dream? { log.first }
}

extension Dream {
    static let stickers: [Achievement] = [
        .init(id: "dream1", title: "Sweet dreams", detail: "Hear about Glim's first dream", reward: 20),
        .init(id: "dream25", title: "Dream diary", detail: "Glim has dreamt 25 dreams", reward: 60),
        .init(id: "soothe", title: "Night light", detail: "Pat away a wobbly dream", reward: 40),
    ]

    /// How likely each dream is tonight, from his day, your music and what he remembers. Pure, so it can be checked.
    @MainActor static func odds(_ s: Save, now: Date = Date(), song: String? = nil) -> [(Dream, Double)] {
        let today = PetStore.stamp(now), counts = s.life.day == today ? s.life.counts : [:], mem = s.life.memories, fresh = mem.filter { $0.value.day == today }
        func n(_ k: String) -> Double { Double(counts[k] ?? 0) }
        let feel = s.heart.feeling, nature = s.nature, recent = s.dreams.log.prefix(3).map(\.scene)
        var o: [(Dream, Double)] = []
        func add(_ sc: DreamScene, _ about: String, _ w: Double) { if w > 0 { o.append((Dream(sc, about, at: now), w * (recent.contains(sc) ? 0.15 : 1))) } }

        let snack = s.knowsFavourite || s.food < 30 ? s.favourite : Food.basics[Int(now.timeIntervalSince1970 / 86400) % Food.basics.count]
        add(.feast, snack.title, 1 + min(3, n("meal") * 0.7) + (s.food < 30 ? 2 : 0) + (nature == .gluttonous ? 1.5 : 0))
        let artist = mem.filter { $0.key.hasPrefix("artist:") && $0.value.day == today && !$0.value.note.isEmpty }.max { $0.value.today < $1.value.today }
        if let song, !song.isEmpty { add(.song, "\u{201C}\(song)\u{201D}", 9) }
        else if let a = artist { add(.song, a.value.note, 2.5 + min(3, Double(a.value.today) * 0.3) + (nature == .musical ? 1.5 : 0)) }
        else if let t = s.heart.topSong { add(.song, "\u{201C}\(t.name)\u{201D}", 0.7 + (nature == .musical ? 1 : 0)) }
        add(.flying, "", 1.1 + (feel == .dreamy || nature == .dreamy ? 1.5 : 0) + (nature == .brave ? 0.8 : 0))
        add(.you, "", 0.8 + min(3, n("pet") * 0.12 + n("talk") * 0.3) + s.bond / 50 + (feel == .cuddly || nature == .cuddly ? 1.2 : 0))
        // Pals: whoever he met today counts most, then anyone from the last few days, then old friends.
        var pals: [(String, Double)] = []
        for (k, m) in mem where isPal(k) { pals.append((k, m.day == today ? 3 : now.timeIntervalSince(m.last) < 3 * 86400 ? 1 : 0.3)) }
        for (k, v) in s.book.seen { let raw = String(k.split(separator: ".").last ?? ""); if isPal(raw), !pals.contains(where: { $0.0 == raw }) { pals.append((raw, now.timeIntervalSince(v.last) < 86400 ? 2.5 : 0.4)) } }
        if let v = s.life.visitor { pals.append((v.rawValue, 1.5)) }
        if let best = pals.max(by: { $0.1 < $1.1 || $0.1 == $1.1 && $0.0 > $1.0 }) { add(.pal, best.0, best.1) }
        if let p = s.life.postcards.first?.place { add(.trip, p.title, n("trip") > 0 ? 3 : 0.6) }
        add(.bath, "", n("bath") * 1.6 + (n("bath") > 0 ? 0.5 : 0.2))
        add(.moon, "", 1.2 + (abs(Days.moon(now) - 0.5) < 0.06 ? 1.5 : 0))
        add(.giant, "", feel == .cheeky || feel == .smug || nature == .cheeky ? 1.6 : 0.4)
        add(.snow, "", Days.season(now) == .winter ? 1.8 : 0.1)
        add(.fishing, "", 0.7 + (mem["fishing"]?.day == today ? 1 : 0))
        if s.hats.count >= 2 { add(.hats, (s.worn.first ?? s.hats[Int(now.timeIntervalSince1970) % s.hats.count]).title, 0.6 + min(1.2, Double(s.hats.count) * 0.1)) }
        add(.sheep, "", 0.8)
        if s.coins >= 300 { add(.coins, "", 0.5 + min(1.5, Double(s.coins) / 1500)) }
        if let a = s.album.first { add(.ancestor, a.name, 0.5) }
        add(.ball, "", n("ball") > 0 ? 1 + min(1.5, n("ball") * 0.05) : 0.25)
        // Wobbly ones come after a rough day, rarely otherwise.
        let rough = (s.heart.kindness < 35 ? 1.5 : 0) + (fresh["bomb"] != nil ? 1.2 : 0) + (fresh["chicken"] != nil ? 0.6 : 0) + (feel == .grumpy || feel == .pouty ? 0.8 : 0)
        add(.chase, "", 0.12 + rough)
        add(.dark, "", 0.08 + (s.joy < 30 ? 1.2 : 0) + min(1.5, s.heart.neglect / 40) + (nature == .shy ? 0.3 : 0))
        return o
    }
    private static func isPal(_ k: String) -> Bool { Dream.pals[k] != nil }

    /// Tonight's dream. `roll` is from 0 to 1.
    @MainActor static func pick(_ s: Save, now: Date = Date(), song: String? = nil, roll: Double = .random(in: 0..<1)) -> Dream {
        let o = odds(s, now: now, song: song), total = o.reduce(0) { $0 + $1.1 }
        var r = roll * total
        for (d, w) in o { r -= w; if r < 0 { var d = d; d.seed = (roll * 7919).truncatingRemainder(dividingBy: 1); return d } }
        return o.last?.0 ?? Dream(.moon, at: now)
    }
}

// MARK: Pictures

/// The thought cloud, and what's playing inside it. Glim is drawn as himself, never recoloured.
enum DreamArt {
    static let w = 46, h = 32
    private static var minis: [String: PixelCanvas] = [:]

    /// A small Glim for inside the cloud: his real sprite at half size, in his own colours.
    static func mini(_ s: Save, eyes: Eyes = .happy, mouth: Mouth = .grin, wear: [Hat]? = nil, custom: PixelCanvas? = nil) -> PixelCanvas {
        let worn = wear ?? s.worn, key = "\(s.form)\(s.coat)\(worn)\(eyes)\(mouth)\(custom != nil)"
        if let m = minis[key] { return m }
        var p = Pose(); p.eyes = eyes; p.mouth = mouth; p.blush = true
        let big = GlimArt.draw(s.form, s.coat, wear: s.form == .egg ? [] : worn, p, custom: custom), m = half(big).trimmed()
        if minis.count > 40 { minis = [:] }; minis[key] = m; return m
    }
    /// Halves a sprite, keeping its outline: each new pixel takes the darkest solid pixel of its four if any of them is outline, else the top-left solid one.
    static func half(_ c: PixelCanvas) -> PixelCanvas {
        let o = PixelCanvas(c.w / 2, c.h / 2)
        for y in 0..<o.h { for x in 0..<o.w {
            let four = [c.px[(y * 2) * c.w + x * 2], c.px[(y * 2) * c.w + x * 2 + 1], c.px[(y * 2 + 1) * c.w + x * 2], c.px[(y * 2 + 1) * c.w + x * 2 + 1]].filter { $0 >> 24 > 128 }
            guard four.count >= 2 else { continue }
            func lum(_ p: UInt32) -> UInt32 { (p >> 16 & 255) + (p >> 8 & 255) + (p & 255) }
            let dark = four.min { lum($0) < lum($1) }!
            o.px[y * o.w + x] = four.count < 4 || lum(dark) < 150 ? dark : four[0]
        } }
        return o
    }
    private static func I(_ v: Double) -> Int { Int(v.rounded()) }
    private static func heart(_ c: PixelCanvas, _ x: Int, _ y: Int, _ a: Double = 1) { for (i, row) in [0b01010, 0b11111, 0b11111, 0b01110, 0b00100].enumerated() { for b in 0..<5 where row & (16 >> b) != 0 { c.set(x + b - 2, y + i - 2, i == 0 ? 0xFF9DB4 : 0xF2527D, a) } } }
    private static func star(_ c: PixelCanvas, _ x: Int, _ y: Int, _ col: RGB, _ a: Double = 1) { c.set(x, y, 0xFFFFFF, a); for d in [(1, 0), (-1, 0), (0, 1), (0, -1)] { c.set(x + d.0, y + d.1, col, a * 0.8) } }
    private static func note(_ c: PixelCanvas, _ x: Int, _ y: Int, _ col: RGB) { c.rect(x, y, 1, 5, col); c.rect(x, y, 3, 1, col); c.rect(x - 2, y + 4, 3, 2, col) }
    private static func cloud(_ c: PixelCanvas, _ x: Double, _ y: Double, _ k: Double, _ col: RGB, _ a: Double = 1) { c.ellipse(x, y, 6 * k, 3 * k, col, a); c.ellipse(x - 4 * k, y + 1, 4 * k, 2.4 * k, col, a); c.ellipse(x + 4 * k, y + 1, 4.4 * k, 2.4 * k, col, a); c.ellipse(x - 1, y - 2 * k, 3.6 * k, 2.6 * k, col, a) }
    private static func sky(_ c: PixelCanvas, _ top: RGB, _ bottom: RGB) { for y in 0..<c.h { c.rect(0, y, c.w, 1, mix(top, bottom, Double(y) / Double(c.h - 1))) } }
    private static func stars(_ c: PixelCanvas, _ t: Double, _ n: Int = 7) { for k in 0..<n where sin(t * 1.7 + Double(k) * 2.3) > -0.3 { c.set(I(SceneArt.noise(k) * 44) + 1, I(SceneArt.noise(k + 9) * 18) + 1, 0xFFF3B0, 0.7 + sin(t * 2 + Double(k)) * 0.3) } }
    private static func put(_ c: PixelCanvas, _ s: PixelCanvas, _ cx: Double, _ by: Double, flip: Bool = false, _ a: Double = 1) { c.blit(s, I(cx) - s.w / 2, I(by) - s.h, alpha: a, flip: flip) }

    /// The scene, 46 x 32, before it's cut into a cloud. `t` is seconds into the dream.
    static func scene(_ d: Dream, _ s: Save, _ t: Double, custom: PixelCanvas? = nil) -> PixelCanvas {
        let c = PixelCanvas(w, h), g = { (e: Eyes, m: Mouth) in mini(s, eyes: e, mouth: m, custom: custom) }, bob = sin(t * 3) * 1.2
        switch d.bad ? d.scene : d.scene.bad ? .you : d.scene {
        case .feast:
            sky(c, 0xFFD9A8, 0xF6A6B8); let f = Food.allCases.first { $0.title == d.about } ?? .moonberry, icon = SceneArt.icon(f)
            for k in 0..<4 { let q = (t * 0.35 + Double(k) * 0.25).truncatingRemainder(dividingBy: 1); c.blit(icon, I(4 + SceneArt.noise(k) * 30), I(-14 + q * 40), alpha: 1 - q * 0.3) }
            put(c, g(.happy, Int(t * 2.5) % 2 == 0 ? .chew : .grin), 23, 32 + bob * 0.5)
        case .song:
            sky(c, 0x2B1E5C, 0x6A3C8C); stars(c, t); let beat = abs(sin(t * 4.2))
            c.ellipse(23, 31, 20, 4, 0x1B1533); c.ellipse(23, 31, 17, 3, 0x30284E); c.ellipse(23, 31, 3, 1, 0xF2527D)
            for k in 0..<4 { let q = (t * 0.4 + Double(k) * 0.25).truncatingRemainder(dividingBy: 1); note(c, I(4 + Double(k) * 11 + sin(q * 6) * 2), I(24 - q * 22), [0xFFE27A, 0x7FE0CF, 0xFF8FB0, 0xC9B8FF][k]) }
            put(c, g(.happy, beat > 0.5 ? .grin : .smile), 23 + sin(t * 2.1) * 3, 30 - beat * 2, flip: sin(t * 1.05) < 0)
        case .flying:
            sky(c, 0x8FD3FF, 0xDDF1FF); for k in 0..<3 { let x = (Double(k) * 19 - t * 8).truncatingRemainder(dividingBy: 60) + 60; cloud(c, x.truncatingRemainder(dividingBy: 60) - 6, 8 + Double(k) * 9, 1, 0xFFFFFF, 0.9) }
            let m = g(.happy, .grin), x = 23.0, y = 22 + sin(t * 2) * 3, flap = sin(t * 12) > 0
            let wings = PixelCanvas(w, h); for k in [-1.0, 1] { wings.poly([(x + k * 4, y - 9), (x + k * 15, y - (flap ? 16 : 7)), (x + k * 12, y - 4)], 0xFFFFFF) }; wings.outline(0x9C8CF0); c.blit(wings, 0, 0)
            put(c, m, x, y)
        case .you:
            sky(c, 0xFFE0EC, 0xFFC4D8); let boop = t.truncatingRemainder(dividingBy: 3) > 2.3
            for k in 0..<3 { heart(c, I(6 + Double(k) * 16 + sin(t + Double(k)) * 2), I(8 + sin(t * 1.6 + Double(k) * 2) * 3)) }
            put(c, g(boop ? .closed : .happy, boop ? .grin : .smile), 18, 32)
            let cx = boop ? 26.0 : 36 - sin(t) * 2, cy = boop ? 14.0 : 8 // a big friendly pointer
            c.poly([(cx, cy), (cx, cy + 13), (cx + 3, cy + 10), (cx + 6, cy + 15), (cx + 8, cy + 14), (cx + 5, cy + 9), (cx + 9, cy + 9)], 0xFFFFFF); c.outline(0x1B1533)
            if boop { heart(c, 25, 9) }
        case .pal:
            sky(c, 0xBDE8C8, 0xF3F7C9); c.rect(0, 27, w, 5, 0x8BC97A)
            let friend = palArt(d.about, t), m = g(.happy, .grin)
            put(c, m, 14, 30 + bob * 0.4); put(c, friend, 33, d.about == "whale" || d.about == "jellyfish" || d.about == "ufo" || d.about == "ghost" || d.about == "bird" || d.about == "firefly" || d.about == "bee" ? 22 + sin(t * 1.4) * 2 : 30)
            if Int(t) % 4 == 0 { heart(c, 23, 6) }
        case .trip:
            let p = Place.allCases.first { $0.title == d.about } ?? .mosswood, scene = LifeArt.place(p, t: t)
            c.blit(scene, (w - scene.w) / 2, h - scene.h)
            put(c, g(.happy, .smile), 12 + (t * 3).truncatingRemainder(dividingBy: 22), 31, flip: false)
        case .bath:
            sky(c, 0xA8E6FF, 0x5CB8E0); let m = g(.happy, .grin)
            put(c, m, 23, 30 + sin(t * 1.5) * 2); c.rect(0, 24, w, 8, 0x8FD3FF, 0.8)
            for k in 0..<9 { let q = (t * 0.25 + SceneArt.noise(k)).truncatingRemainder(dividingBy: 1), r = 2 + SceneArt.noise(k + 4) * 2.5, x = SceneArt.noise(k + 2) * 44 + 1, y = 30 - q * 30
                for i in 0..<16 { let a = Double(i) * 0.3927; c.set(I(x + cos(a) * r), I(y + sin(a) * r), i % 5 < 2 ? 0xFFD2EC : 0xFFFFFF, 1 - q * 0.5) } }
        case .moon:
            sky(c, 0x141238, 0x2E2A6B); stars(c, t, 10)
            c.ellipse(23, 40, 22, 14, 0xF3E9C0); c.ellipse(15, 30, 2.5, 1.4, 0xD8CB98); c.ellipse(31, 31, 3, 1.6, 0xD8CB98)
            put(c, g(.happy, .smile), 23, 28 + bob * 0.3)
            if (t * 0.4).truncatingRemainder(dividingBy: 1) < 0.25 { let q = (t * 0.4).truncatingRemainder(dividingBy: 1) * 4; c.line(40 - q * 30, 3 + q * 8, 44 - q * 30, 2 + q * 8, 0xFFF3B0) }
        case .giant:
            sky(c, 0xCFE3FF, 0xEAF2FF)
            for k in 0..<5 { let x = k * 10 - 2, hh = 6 + (k * 5) % 7; c.rect(x, 32 - hh, 8, hh, 0xFFFFFF); c.rect(x, 32 - hh, 8, 2, [0xF2527D, 0x7FE0CF, 0xFFD74F, 0x9C8CF0, 0x8BC97A][k]); c.frame(x, 32 - hh, 8, hh, 0x8E97AE) }
            let m = g(.wide, .grin), big = PixelCanvas(m.w * 2, m.h * 2); for y in 0..<big.h { for x in 0..<big.w { big.px[y * big.w + x] = m.px[(y / 2) * m.w + x / 2] } }
            put(c, big, 23 + sin(t * 0.8) * 4, 34 + abs(sin(t * 1.6)) * 2)
        case .snow:
            sky(c, 0x9FB6E0, 0xE4ECFA); c.ellipse(23, 34, 30, 7, 0xFFFFFF)
            c.ellipse(38, 27, 4, 3.6, 0xFFFFFF); c.ellipse(38, 21, 3, 2.8, 0xFFFFFF); c.set(37, 20, 0x1B1533); c.set(39, 20, 0x1B1533); c.outline(0xC9D6EE)
            put(c, g(.happy, .grin), 18, 30)
            for k in 0..<12 { let q = (t * 0.2 + SceneArt.noise(k + 5)).truncatingRemainder(dividingBy: 1); c.set(I(SceneArt.noise(k) * 46 + sin(q * 8 + Double(k)) * 2), I(q * 32), 0xFFFFFF) }
        case .fishing:
            sky(c, 0x1E1B4A, 0x3E3486); stars(c, t, 8); cloud(c, 14, 25, 1.4, 0xE8E6FF)
            put(c, g(.happy, .smile), 14, 25)
            let pull = (t * 0.3).truncatingRemainder(dividingBy: 1), sy = 30 - max(0, pull - 0.6) * 40
            c.line(19, 17, 31, 6, 0xB98550); c.line(31, 6, 31, sy, 0xFFF8E6, 0.8); star(c, 31, I(sy) + 2, 0xFFE27A); c.set(31, I(sy) + 2, 0xFFE27A)
        case .hats:
            sky(c, 0xF6D3FF, 0xD9C4FF); let hs = s.hats.isEmpty ? [Hat.party] : s.hats, i = Int(t / 1.4) % hs.count
            put(c, mini(s, eyes: .happy, mouth: .grin, wear: [hs[i]], custom: custom), 23, 31 + bob * 0.3)
            for k in 0..<3 { star(c, I(6 + Double(k) * 17), I(6 + sin(t * 2 + Double(k)) * 2), 0xFFE27A) }
        case .sheep:
            sky(c, 0x1E2452, 0x39407A); stars(c, t, 6); c.rect(0, 27, w, 5, 0x3F6E55)
            c.rect(20, 20, 1, 8, 0xB98550); c.rect(28, 20, 1, 8, 0xB98550); c.rect(19, 22, 11, 1, 0xB98550); c.rect(19, 25, 11, 1, 0xB98550)
            let q = (t * 0.5).truncatingRemainder(dividingBy: 1), x = -6 + q * 58, y = 25 - sin(q * .pi) * 14
            c.ellipse(x, y, 5, 3.6, 0xFFFFFF); c.ellipse(x + 4, y - 1, 2, 2, 0x4A4458); c.rect(I(x) - 3, I(y) + 3, 1, 2, 0x4A4458); c.rect(I(x) + 2, I(y) + 3, 1, 2, 0x4A4458)
            c.text("\(1 + Int(t * 0.5))", 2, 2, 0xFFF3B0)
            put(c, g(.sleepy, .smile), 40, 31)
        case .coins:
            sky(c, 0xFFE9A8, 0xFFD36B)
            for k in 0..<22 { let x = SceneArt.noise(k) * 46, y = 22 + SceneArt.noise(k + 30) * 10; c.ellipse(x, y, 2.6, 2, k % 3 == 0 ? 0xFFF1A6 : 0xE9B44C) }
            put(c, g(.sparkle, .grin), 23, 28 + sin(t * 2) * 2)
            for k in 0..<3 { let q = (t * 0.7 + Double(k) / 3).truncatingRemainder(dividingBy: 1); c.ellipse(12 + Double(k) * 11, 20 - sin(q * .pi) * 14, 2.2, 2 * abs(cos(t * 6 + Double(k))) + 0.4, 0xFFE27A) }
        case .ancestor:
            sky(c, 0x2A2456, 0x5B4A8C); stars(c, t, 6)
            // Someone from before, as warm light: a soft lantern glow in Glim's shape, not a new colour of him.
            let m = mini(s, eyes: .happy, mouth: .smile, wear: [], custom: custom), ghost = PixelCanvas(m.w, m.h)
            for i in 0..<m.px.count where m.px[i] >> 24 > 128 { ghost.px[i] = 0xFF000000 | mix(0xFFE9A8, 0xFFC65C, Double(i % m.w) / Double(m.w)) }
            c.glow(31, 20, 12, 0xFFC65C, 0.5); put(c, ghost, 31, 30 + sin(t * 1.2), 0.75 + sin(t * 1.5) * 0.15)
            put(c, g(.happy, .smile), 13, 30, flip: true); if Int(t * 0.7) % 3 == 1 { heart(c, 22, 8) }
        case .ball:
            sky(c, 0xC8F0D4, 0xFFF1C9); let r = 7.5, by = 32 - r, roll = t * 1.5
            c.ellipse(23, by, r, r, 0xE5483A); c.ellipse(23, by + sin(roll) * 2, r - 0.5, 1.4, 0xFFF1DC); c.ellipse(20.5, by - 3, 1.6, 1.2, 0xFFFFFF)
            put(c, g(.happy, .grin), 23, by - r + 1 - abs(sin(t * 3.2)) * 4)
        case .chase:
            sky(c, 0x2A1F3D, 0x45304F); let run = t * 9
            put(c, g(.wide, .gasp), 12 + sin(run) * 1.5, 31 - abs(sin(run)) * 2)
            let vx = 34 + sin(t * 1.3) * 3 // a very large vacuum, which is the scariest thing he can think of
            c.rect(I(vx) - 6, 18, 14, 12, 0x6B6F88); c.rect(I(vx) - 6, 18, 14, 2, 0x8E93AE); c.ellipse(vx + 1, 31, 3, 2, 0x2B2B3A); c.rect(I(vx) - 10, 28, 6, 3, 0x6B6F88); c.line(vx, 18, vx + 4, 4, 0x6B6F88, width: 2)
            c.ellipse(vx - 2, 23, 1.6, 1.6, 0xF2527D, 0.8 + sin(t * 8) * 0.2); c.ellipse(vx + 4, 23, 1.6, 1.6, 0xF2527D, 0.8 + sin(t * 8) * 0.2)
            for k in 0..<3 { c.line(vx - 13 - Double(k) * 3, 27 + Double(k), vx - 17 - Double(k) * 3, 27 + Double(k), 0xC9B8FF, 0.6) }
        case .dark:
            c.rect(0, 0, w, h, 0x0B0B1E); let m = g(.teary, .wobble), glow = 0.25 + abs(sin(t * 0.9)) * 0.25
            c.glow(23, 22, 9, 0xFFC65C, glow); put(c, m, 23, 31, 0.85)
            if Int(t * 2) % 3 == 0 { c.text("?", 33, 6, 0x6E6A9A) }
        }
        return c
    }

    /// Pals and visitors, sized to sit next to mini Glim.
    static func palArt(_ k: String, _ t: Double) -> PixelCanvas {
        let a: PixelCanvas
        switch k {
        case "kitty": a = HappenArt.kitty(t, pose: 1, left: true); case "duckling": a = HappenArt.duckling(t, walking: false, left: true); case "firefly": a = HappenArt.firefly(t, lit: 0.8 + sin(t * 3) * 0.2)
        case "bee": a = HappenArt.bee(t, left: true); case "jellyfish": a = HappenArt.jellyfish(t, alpha: 1); case "whale": a = HappenArt.whale(t, left: true); case "dustbunny": a = HappenArt.dustbunny(t, left: true)
        case "bird": a = VisitArt.bird(t, flying: true, left: true); case "snail": a = VisitArt.snail(t, left: true); case "ghost": a = VisitArt.ghost(t, boo: false, wave: true, alpha: 0.9); case "ufo": a = VisitArt.ufo(t, beam: 0)
        case "frog": a = VisitArt.frog(t, hopping: false, left: true)
        case "button", "fennel", "puddle", "dot": a = LifeArt.visitor(Visitor(rawValue: k)!, t: t)
        case "chicken": let c = PixelCanvas(16, 16); c.ellipse(8, 10, 6, 5, 0xFFFFFF); c.ellipse(5, 5, 3.4, 3.4, 0xFFFFFF); c.rect(1, 5, 2, 1, 0xF2A33A); c.rect(4, 1, 2, 2, 0xE5483A); c.set(4, 4, 0x1B1533); c.outline(0x4A4458); a = c
        default: a = PixelCanvas(8, 8)
        }
        var tight = a.trimmed()
        while tight.w > 24 || tight.h > 22 { tight = half(tight).trimmed() }
        return tight
    }

    /// The cloud he dreams in, 54 x 40, with the scene inside. `fade` from 0 to 1.
    static func bubble(_ d: Dream, _ s: Save, _ t: Double, fade: Double, custom: PixelCanvas? = nil) -> PixelCanvas {
        let o = PixelCanvas(54, 40), inner = scene(d, s, t, custom: custom), mask = PixelCanvas(54, 40)
        let puffs: [(Double, Double, Double, Double)] = [(15, 15, 12, 10), (27, 11, 13, 9), (39, 15, 12, 10), (13, 25, 11, 9), (27, 27, 16, 10), (41, 25, 11, 9)]
        for (x, y, rx, ry) in puffs { mask.ellipse(x, y + sin(t * 1.3 + x) * 0.5, rx + 1, ry + 1, 0xFFFFFF) }
        let edge: RGB = d.bad ? 0x8C7FB0 : 0xE8E2FF
        for y in 0..<40 { for x in 0..<54 where mask.alpha(x, y) > 0 {
            let ix = x - 4, iy = y - 4, inside = [(2, 0), (-2, 0), (0, 2), (0, -2)].allSatisfy { d in let X = x + d.0, Y = y + d.1; return X >= 0 && Y >= 0 && X < 54 && Y < 40 && mask.alpha(X, Y) > 0 }
            if !inside || ix < 0 || iy < 0 || ix >= w || iy >= h { o.set(x, y, edge, fade) } else { let p = inner.px[iy * w + ix]; o.set(x, y, p >> 24 > 0 ? p & 0xFFFFFF : edge, fade) }
        } }
        o.outline(d.bad ? 0x3A2F5C : 0x9C8CF0)
        return o
    }
}
