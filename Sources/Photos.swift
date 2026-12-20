import Foundation

// His photo album. Whenever something worth remembering happens (a whale in the sky, a new friend at the door,
// growing up, a new hat) Glim snaps a little polaroid and writes on it in his own words. Photos are kept as what was
// in them, not as pixels, so the save stays small and each one develops the same way every time :3

/// What a photo is of.
enum Shot: Hashable {
    case happening(Happening), visitor(Visitor), hatched, grew(Form), outfit(Hat), birthday(Int), days(Int), trip(Find), trick(Trick), cosy, you
    var key: String {
        switch self {
        case .happening(let h): "h.\(h.rawValue)"; case .visitor(let v): "v.\(v.rawValue)"; case .hatched: "hatched"; case .grew(let f): "grew.\(f.rawValue)"; case .outfit(let h): "hat.\(h.rawValue)"
        case .birthday(let n): "bday.\(n)"; case .days(let n): "days.\(n)"; case .trip(let f): "trip.\(f.rawValue)"; case .trick(let k): "trick.\(k.rawValue)"; case .cosy: "cosy"; case .you: "you"
        }
    }
    init?(key: String) {
        let bits = key.split(separator: ".", maxSplits: 1).map(String.init), b = bits.count > 1 ? bits[1] : ""
        switch bits.first ?? "" {
        case "h": guard let h = Happening(rawValue: b) else { return nil }; self = .happening(h)
        case "v": guard let v = Visitor(rawValue: b) else { return nil }; self = .visitor(v)
        case "hatched": self = .hatched; case "cosy": self = .cosy; case "you": self = .you
        case "grew": guard let f = Form(rawValue: b) else { return nil }; self = .grew(f)
        case "hat": guard let h = Hat(rawValue: b) else { return nil }; self = .outfit(h)
        case "bday": guard let n = Int(b) else { return nil }; self = .birthday(n)
        case "days": guard let n = Int(b) else { return nil }; self = .days(n)
        case "trip": guard let f = Find(rawValue: b) else { return nil }; self = .trip(f)
        case "trick": guard let k = Trick(rawValue: b) else { return nil }; self = .trick(k)
        default: return nil
        }
    }
    /// Happenings worth a photo. Antics mostly aren't, except the cutest two.
    static func worthIt(_ h: Happening) -> Bool { h.kind != .antic || h == .loaf || h == .faces }
    /// Always worth a photo, however many he has: rare things, and the big days of his life.
    var always: Bool { switch self { case .happening(let h): h.kind == .rare || h == .awaken; case .hatched, .grew, .birthday, .days, .you: true; default: false } }
    /// Now and then worth another one after the first.
    var again: Bool { switch self { case .visitor: true; case .happening(let h): [.visitor, .moment, .adventure].contains(h.kind); default: false } }
    /// The photo's name in the album.
    var title: String {
        switch self {
        case .happening(let h): Entry.happening(h).title
        case .visitor(let v): Entry.visitor(v).title
        case .hatched: "Hatch day"; case .grew(let f): "A \(f.title.lowercased()) now"; case .outfit(let h): "New \(h.title.lowercased())"; case .birthday(let n): "Birthday number \(n)"
        case .days(let n): "\(n) days together"; case .trip(let f): "Home with a \(f.title.lowercased())"; case .trick(let k): "Nailed the \(k.title.lowercased())"; case .cosy: "Just a nice day"; case .you: "You took this one"
        }
    }
    /// What he writes on it. Only letters, numbers and simple marks, so it prints in pixel type.
    func captions(_ name: String) -> [String] {
        switch self {
        case .happening(let h): Shot.notes[h] ?? ["Saw a thing! Took a photo.", "Something happened! I was there! Proof."]
        case .visitor(let v): ["\(v.title) came to visit! Big day.", "Me and \(v.title). We both said cheese.", "\(v.title) dropped by! I made them pose. Twice."]
        case .hatched: ["My very first photo! I am SO small. Hi.", "Brand new and a bit eggy. Hello world!", "Day one! Squeak!"]
        case .grew(let f): ["I'm a \(f.title.lowercased()) now! I feel taller!", "New me! Same snuggles.", "Grew up a bit. Still fits on a window."]
        case .outfit(let h): ["Look at my \(h.title.lowercased())! I put it together myself.", "New \(h.title.lowercased())! Do I look cool? Say yes.", "Dressed up for the camera. Rate me 10/10."]
        case .birthday(let n): ["My birthday! \(n) whole year\(n == 1 ? "" : "s") of me! Cake please.", "Birthday \(name)! Make a wish. Mine is snacks.", "Another year of glowing! Thanks for every day."]
        case .days(let n): ["\(n) days together! Here's to \(n) more. And more.", "Day \(n)! Still my favourite person.", "\(n) days of you and me. Best days <3"]
        case .trip(let f): ["Back from my trip with a \(f.title.lowercased())! Souvenir selfie.", "Look what I brought home! It's for the shelf. And you. Mostly the shelf."]
        case .trick(let k): ["Nailed my \(k.title.lowercased())! First try. Okay, not first try.", "Proof I did a \(k.title.lowercased()). Nobody saw. Now they will."]
        case .cosy: ["Nothing happened today. It was perfect.", "Just a nice day. Wanted to keep it.", "Me, being cosy. That's the whole photo."]
        case .you: ["You took this one! Did I blink?", "Say cheese! ...I said cheese.", "My good side. All sides are my good side."]
        }
    }
    private static let notes: [Happening: [String]] = [
        .whale: ["A WHALE. In the SKY. This is the least blurry one.", "Me and the sky whale. Best friends now. It doesn't know yet."],
        .meteors: ["Shooty stars! I wished on every single one.", "So many wishes. Most of them were snacks."],
        .rainbow: ["Found the end of the rainbow. It was me all along.", "Rainbow! I tried to climb it. Ran out of desktop."],
        .aurora: ["The sky did a glow! Copying me, obviously.", "Northern lights! I held my breath the whole time."],
        .jellyfish: ["Sky jelly! Very wobbly. Did NOT lick it. Thought about it.", "A jellyfish in the sky. It wobbled at me."],
        .golden: ["Everything went gold! I stayed super still so it'd last.", "Golden me. Shiniest I've ever been."],
        .firefly: ["Tiny lantern friend! We blinked hello.", "A firefly! Glow buddies."],
        .duckling: ["Me and my duckling. I'm a mum now, apparently.", "Parade of two! I'm in charge."],
        .kitty: ["Kitty booped me right before this. Look at my face.", "Me and the kitty. She's the boss. I let her."],
        .bee: ["Bzz! Very busy bee. Didn't stay for tea.", "Said hi to a bee. The bee said bzz."],
        .mouse: ["Caught the snack thief! On camera! He got the crumb though.", "Tiny thief, tiny crime. I forgive him."],
        .feather: ["Floaty feather! Tickled myself with it right after.", "Found a feather. It's mine now. Hehe."],
        .yarn: ["NOT a toy. (A toy.)", "Me vs the yarn. I won. Mostly."],
        .button: ["Seconds before I pressed it. I regret nothing.", "Big red button. I did NOT press it. (I pressed it.)"],
        .clover: ["Four leaves! I counted. Twice.", "Lucky clover. Sharing the luck with you."],
        .pebble: ["Shiny pebble. Mine. That's the photo.", "Look how shiny! Like me."],
        .bubblewrap: ["Pop pop pop. Peak happiness.", "Bubble wrap day. Best day."],
        .bubble: ["A bubble as big as me! It popped right after :(", "Me in a bubble! Almost."],
        .fortune: ["My fortune said good things are coming. It was right. Snacks.", "Fortune cookie! I ate the fortune too. Oops."],
        .treasure: ["X marked the spot! I'm rich. In vibes.", "Treasure hunter, reporting for snacks."],
        .dustbunny: ["Dust bunny caught mid zoom. Rare footage.", "Speedy fluff! So rude. So cute."],
        .gang: ["The whole dust bunny gang! One more!", "Gang photo! Everyone say fluff."],
        .loaf: ["Loaf mode. Do not disturb.", "I am bread now."],
        .faces: ["Practising my faces. This is my best one.", "Face number 7. Very serious."],
        .puddle: ["SPLOOSH. I'm all puddle now.", "Puddle jumping champion."],
        .snowangel: ["Snow angel! I'm the angel. Obviously.", "Cold paws, warm wick."],
        .breeze: ["The wind tried to steal me. Nice try, wind.", "Windy! My ears went everywhere."],
        .sunbeam: ["Sunbeam nap spot. Reserved.", "Warm warm warm. Five more minutes."],
        .icecream: ["Ice cream! Brain freeze happened 2 seconds later.", "Three scoops. Too full. So round."],
        .cocoa: ["Cocoa with a marshmallow. Cosy.", "Hot cocoa weather. My favourite weather."],
        .sunrise: ["Good morning photo! My bedhead is iconic.", "Up with the sun! Well. Near it."],
        .lunch: ["Lunch o'clock! My tummy rumbled in this one.", "Snack portrait."],
        .latenight: ["Up past bedtime. Don't tell anyone.", "Late night club. Members: us."],
        .weekend: ["Weekend! No plans. Perfect plans.", "Saturday face."],
        .howl: ["Awoooo! The moon said hi back.", "Full moon! I howled. Very scary. Very cute."],
        .doodle: ["I drew this. Please don't wipe it.", "Art by me. Priceless."],
        .cloudshapes: ["That cloud looks like me! Kinda!", "Cloud watching. I saw a fish, a boot and you."],
        .paperheart: ["Made you a heart. It's a bit wonky. Like me <3", "For you! It's a paper heart. Folding is hard."],
        .hiddenhour: ["The green hour. Everything felt very... green.", "Midnight, but different. I wasn't scared."],
        .tarot: ["Pulled a card. It said I'm a star. I knew that.", "The cards know things. Like that I'm cute."],
        .bluedoor: ["Found a blue door. Didn't go in. Yet.", "A door to somewhere. I knocked. Nobody home."],
        .telly: ["The telly was on at midnight. Spooky. Cosy?", "Midnight telly. I saw myself in it!"],
        .awaken: ["Something answered when I called. I'm not scared. A bit scared.", "I called and the light called back."],
        .bondup: ["Us! We're closer now. Look at my face.", "Closer than ever. That's you and me <3"],
        .stargaze: ["Counting stars. I got to 41. This is 41.", "Clear night. Me and the sky. Mostly sky."],
        .raindrops: ["Counting raindrops. Lost count. Kept the photo.", "Rain on the window. Me, not on the window. Dry."],
        .snowflakes: ["Tongue out. Caught one right after this.", "Snowflakes! Every one different. I checked four."],
        .foghorn: ["Lighthouse duty. The boats were very grateful. Probably.", "Me, being a foghorn. Very loud. You can tell."],
        .shiver: ["So cold my wick went small. Still cute.", "Brr. Photo taken mid-shiver. That's why it's blurry."],
        .heatwave: ["A puddle. It's me. Too hot.", "Melting. Still glowing, though."],
        .elevenses: ["Elevenses. Small tea, big occasion.", "Tea at eleven. Very civilised of us."],
        .bedtime: ["Bedtime glow. I'm the night light now.", "Very sleepy. Took this before I forgot."],
        .friday: ["Friday dance, mid-wiggle.", "Friday afternoon! Proof I was there."],
        .monday: ["Monday morning. I'm doing my best face.", "We did Monday. Here's the evidence."],
    ]
}

/// One photo.
struct Snap: Codable, Identifiable, Equatable {
    var id = UUID(); var date: Date; var key: String; var caption: String; var form: Form; var coat: Coat; var worn: [Hat] = []; var seed = 0; var kept = false
    var shot: Shot? { Shot(key: key) }
    init(date: Date, key: String, caption: String, form: Form, coat: Coat, worn: [Hat], seed: Int) { self.date = date; self.key = key; self.caption = caption; self.form = form; self.coat = coat; self.worn = worn; self.seed = seed }
    /// Missing bits take a default; a hat from a newer version is left off rather than losing the photo.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID(); date = try c.decode(Date.self, forKey: .date); key = try c.decode(String.self, forKey: .key)
        caption = (try? c.decode(String.self, forKey: .caption)) ?? ""; form = try c.decode(Form.self, forKey: .form); coat = try c.decode(Coat.self, forKey: .coat)
        worn = ((try? c.decode([String].self, forKey: .worn)) ?? []).compactMap(Hat.init(rawValue:)); seed = (try? c.decode(Int.self, forKey: .seed)) ?? 0; kept = (try? c.decode(Bool.self, forKey: .kept)) ?? false
    }
}

/// The album, in the save as `photos`.
struct Album: Codable {
    /// Newest first.
    var snaps: [Snap] = []
    /// Everything he's ever had a photo of, so firsts stay firsts after old photos make room.
    var taken: [String] = []
    /// Taken but not told about yet.
    var fresh: [UUID] = []
    var total = 0, saved = 0
    var lastAuto: Date?
    /// What he had on, and since when, so a new outfit gets a photo once he's settled in it.
    var outfit: [Hat] = [], outfitSince: Date?
    /// How many it holds. Favourites always stay; the oldest of the rest make room.
    static let room = 60
    /// Shows a camera flash, wherever he is. Set by the app.
    @MainActor static var flash: @MainActor (Snap) -> Void = { _ in }
    init() {}
    /// Anything missing takes its default, and a photo that can't be read is skipped, so older or newer saves keep loading.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        snaps = ((try? c.decode([Maybe<Snap>].self, forKey: .snaps)) ?? []).compactMap(\.value); taken = (try? c.decode([String].self, forKey: .taken)) ?? []
        fresh = (try? c.decode([UUID].self, forKey: .fresh)) ?? []; total = (try? c.decode(Int.self, forKey: .total)) ?? snaps.count; saved = (try? c.decode(Int.self, forKey: .saved)) ?? 0
        lastAuto = try? c.decode(Date.self, forKey: .lastAuto); outfit = ((try? c.decode([String].self, forKey: .outfit)) ?? []).compactMap(Hat.init(rawValue:)); outfitSince = try? c.decode(Date.self, forKey: .outfitSince)
    }
    private struct Maybe<T: Decodable>: Decodable { var value: T?; init(from d: Decoder) throws { value = try? T(from: d) } }
}

extension Achievement {
    /// Stickers for the album. Added to `all`.
    static let photographing: [Achievement] = [
        .init(id: "snap1", title: "Say cheese!", detail: "Get a photo in the album", reward: 15),
        .init(id: "snap10", title: "Photogenic", detail: "Take 10 photos together", reward: 40),
        .init(id: "snap40", title: "Paparazzi", detail: "Take 40 photos together", reward: 120),
        .init(id: "snapsky", title: "Caught on camera", detail: "Get a photo of something rare in the sky", reward: 60),
        .init(id: "snapkeep", title: "Favourites", detail: "Keep 5 favourite photos", reward: 25),
        .init(id: "snapsave", title: "On the fridge", detail: "Save a photo to your Mac", reward: 15),
    ]
}

extension PetStore {
    /// Takes a photo if this one's worth it: big things always, everything else the first time and now and then after.
    @discardableResult func snap(_ shot: Shot, roll: Double = .random(in: 0..<1)) -> Snap? {
        if case .happening(let h) = shot, !Shot.worthIt(h) { return nil }
        guard s.form != .egg, !s.dim, !away, Feature.photos.on || shot == .you else { return nil } // a photo you take yourself always comes out
        let t = now(), first = !s.photos.taken.contains(shot.key), rested = s.photos.lastAuto.map { t.timeIntervalSince($0) > 1800 } ?? true
        let recent = s.photos.snaps.contains { $0.key == shot.key && t.timeIntervalSince($0.date) < 86400 * 20 }
        switch shot {
        case .you: break
        case _ where shot.always: guard !recent || shot.key.hasPrefix("h.") else { return nil }
        case _ where first: break
        default: guard shot.again, rested, roll < 0.15 else { return nil }
        }
        let seed = Int.random(in: 0..<1_000_000), pool = shot.captions(s.name)
        let p = Snap(date: t, key: shot.key, caption: pool[seed % pool.count], form: s.form, coat: s.coat, worn: s.worn, seed: seed)
        s.photos.snaps.insert(p, at: 0); s.photos.total += 1
        if first { s.photos.taken.append(shot.key) }
        if shot != .you { s.photos.fresh.append(p.id); s.photos.lastAuto = t }
        while s.photos.snaps.count > Album.room, let i = s.photos.snaps.lastIndex(where: { !$0.kept }) { s.photos.fresh.removeAll { $0 == s.photos.snaps[i].id }; s.photos.snaps.remove(at: i) }
        if first, shot != .you { note("Took a photo for the album: \(shot.title.lowercased()).") }
        unlock("snap1"); if s.photos.total >= 10 { unlock("snap10") }; if s.photos.total >= 40 { unlock("snap40") }
        if case .happening(let h) = shot, h.kind == .rare { unlock("snapsky") }
        Album.flash(p); return p
    }
    /// The big moments in what happens to him.
    func snapped(_ e: PetEvent) {
        switch e {
        case .hatched: snap(.hatched); case .evolved(let f): snap(.grew(f)); case .knock(let v): snap(.visitor(v)); case .returned(.some(let f)): snap(.trip(f))
        case .trick(let k, let nailed): if nailed { snap(.trick(k)) }
        default: break
        }
    }
    /// Notices things worth a photo that aren't events: a new outfit he's settled into, his birthday, a round number of days, a lovely ordinary day.
    func lookAround(_ roll: Double = .random(in: 0..<1)) {
        guard s.form != .egg, !s.dim, !s.asleep, !away else { return }
        let t = now(), a = s.photos
        if Set(a.outfit) != Set(s.worn) { s.photos.outfit = s.worn; s.photos.outfitSince = t }
        else if let since = a.outfitSince, t.timeIntervalSince(since) > 120, let h = Hat.dressed(s.worn).last(where: { !a.taken.contains(Shot.outfit($0).key) }) { snap(.outfit(h)) }
        if let n = Days.birthday(s.born, t) { snap(.birthday(n)) }
        if let n = Days.together(s.born, t) { snap(.days(n)) }
        if mood == .radiant, roll < 0.06, !s.photos.snaps.contains(where: { $0.key == "cosy" && t.timeIntervalSince($0.date) < 86400 * 3 }) { s.photos.taken.removeAll { $0 == "cosy" }; snap(.cosy) }
    }
    /// Now and then instead of his usual chatter: a photo he just took, or an old one he came across.
    func photoNews(_ roll: Double = .random(in: 0..<1)) -> String? {
        lookAround(roll); let a = s.photos
        guard s.form != .egg, !s.dim else { return nil }
        let new = a.fresh.compactMap { id in a.snaps.first { $0.id == id } }
        if !new.isEmpty {
            s.photos.fresh = []
            if new.count > 1 { return ["I took \(new.count) new photos! They're in my album. Very artistic.", "\(new.count) new photos in the album! Go look, go look!"][Int(roll * 2) % 2] }
            let t = new[0].shot?.title.lowercased() ?? "a thing"
            return ["*click* New photo in my album: \(t). I look great in it.", "I took a photo! \(t.prefix(1).uppercased() + t.dropFirst()). It's in my album now.", "Got a photo of \(t)! Album, under Finds. Go look."][Int(roll * 3) % 3]
        }
        guard roll < 0.07, let old = a.snaps.dropFirst(2).randomElement(), let shot = old.shot else { return nil }
        let when = old.date.formatted(.dateTime.month(.wide).day())
        return ["Found my photo from \(when): \(shot.title.lowercased()). I wrote \"\(old.caption)\"", "Remember \(shot.title.lowercased())? I've got a photo! \(when).", "I keep looking at the \(shot.title.lowercased()) photo. I think about it a lot."][Int(roll * 100) % 3]
    }
    /// Keeps it, or stops keeping it. Kept photos never make room for new ones.
    func keep(_ id: UUID) {
        guard let i = s.photos.snaps.firstIndex(where: { $0.id == id }) else { return }
        s.photos.snaps[i].kept.toggle(); if s.photos.snaps.filter(\.kept).count >= 5 { unlock("snapkeep") }
    }
    /// One saved to your Mac.
    func exported() { s.photos.saved += 1; unlock("snapsave") }
    /// A file name for it.
    func fileName(_ p: Snap) -> String { "\(s.name) - \(p.shot?.title ?? "photo") - \(p.date.formatted(.iso8601.year().month().day()))".replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-") + ".png" }
}

// MARK: Developing

/// Draws the photos. The picture is 96 x 72; a polaroid puts a border around it, with the date (and on the saved
/// copy, his note) written along the bottom.
enum PhotoArt {
    static let w = 96, h = 72, ground = 64
    private static var cache: [String: PixelCanvas] = [:]

    /// The polaroid. With `caption` his note goes underneath, in pixel type, for saving.
    static func polaroid(_ p: Snap, custom: PixelCanvas? = nil, caption: Bool = false) -> PixelCanvas {
        let k = "\(p.id)\(custom == nil ? "" : "c")\(caption)"; if let c = cache[k] { return c }
        let lines = caption ? wrap(p.caption.uppercased(), 16) : [], foot = caption ? 14 + lines.count * 9 : 15
        let c = PixelCanvas(w + 10, h + 6 + foot), paper: RGB = 0xFBF7EE
        c.rect(0, 0, c.w, c.h, paper); c.frame(0, 0, c.w, c.h, 0xD8CFBF); c.blit(picture(p, custom: custom), 5, 5)
        c.frame(4, 4, w + 2, h + 2, 0xE9E1D2)
        let day = p.date.formatted(.dateTime.month(.abbreviated).day()).uppercased()
        c.text(day, 6, h + 9, 0x8F7E66); c.text(":3", c.w - 17, h + 9, 0xE5869E)
        for (i, l) in lines.enumerated() { c.text(l, 6, h + 20 + i * 9, Ink.dark) }
        cache[k] = c; return c
    }

    /// Words split into lines that fit, in pixel type 6 wide.
    static func wrap(_ text: String, _ chars: Int) -> [String] {
        var out: [String] = [], line = ""
        for var word in text.split(separator: " ").map(String.init) {
            while word.count > chars { if !line.isEmpty { out.append(line); line = "" }; out.append(String(word.prefix(chars))); word = String(word.dropFirst(chars)) }
            if line.isEmpty { line = word } else if line.count + 1 + word.count <= chars { line += " " + word } else { out.append(line); line = word }
        }
        if !line.isEmpty { out.append(line) }; return out
    }

    /// Where it was taken, near enough.
    enum Backdrop { case room, outside, desk, snow, rain, night }

    /// The picture itself.
    static func picture(_ p: Snap, custom: PixelCanvas? = nil) -> PixelCanvas {
        let c = PixelCanvas(w, h), shot = p.shot ?? .cosy
        var r = UInt64(truncatingIfNeeded: p.seed &* 2654435761 &+ 1)
        func roll() -> Double { r = r &* 6364136223846793005 &+ 1442695040888963407; return Double(r >> 33) / Double(1 << 31) }
        let hour = Calendar.current.component(.hour, from: p.date), dark = hour < 6 || hour >= 20
        var pose = Pose(t: roll() * 6, eyes: .happy, mouth: .smile, blush: true, glow: 0xFFC65C)
        var gx = 48.0, lift = 0.0, flip = false
        var back = Backdrop.room, behind: [(PixelCanvas, Int, Int)] = [], front: [(PixelCanvas, Int, Int)] = [], fx: [(PixelCanvas) -> Void] = []
        func face(_ options: [(Eyes, Mouth)]) { let f = options[Int(roll() * Double(options.count)) % options.count]; pose.eyes = f.0; pose.mouth = f.1 }
        /// A small 40 x 40 picture standing on the ground beside him (its feet are at y 29), or up in the air.
        func beside(_ a: PixelCanvas, air: Double = 0) { gx = 32; front.append((a, 64 - 20, Int(Double(ground - 29) - air))) }
        func sky(_ a: PixelCanvas, _ x: Int, _ y: Int) { behind.append((half(a), x, y)) }
        switch shot {
        case .happening(let h):
            switch h.kind { case .rare: back = .night; case .moment: back = .outside; case .nod: back = .night; case .antic: back = .room; default: back = .desk }
            switch h {
            case .whale: back = dark ? .night : .outside; sky(HappenArt.whale(0, left: true), 20, -14); face([(.wide, .gasp), (.sparkle, .grin)]); pose.lookY = -1
            case .rainbow: back = .outside; sky(HappenArt.rainbow(1), 16, -6); face([(.sparkle, .grin), (.happy, .smile)]); pose.lookY = -0.6
            case .aurora: sky(HappenArt.aurora(roll() * 5, alpha: 1), -1, -12); sky(HappenArt.aurora(roll() * 5, alpha: 1), 40, -14); face([(.wide, .gasp), (.sparkle, .smile)]); pose.lookY = -1
            case .jellyfish: front.append((HappenArt.jellyfish(0.4, alpha: 1), 52, -6)); gx = 34; face([(.wide, .small), (.sparkle, .smile)]); pose.lookY = -1
            case .meteors: fx.append { c in for _ in 0..<4 { let x = 30 + roll() * 60, y = 4 + roll() * 18, l = 8 + roll() * 8; c.line(x, y, x - l, y + l * 0.6, 0x8FA9FF); c.set(Int(x), Int(y), 0xFFFFFF) } }; face([(.sparkle, .grin), (.wide, .gasp)]); pose.paws = .cheer; pose.lookY = -1
            case .golden: back = .outside; fx.append { c in c.ellipse(48, 40, 46, 40, HappenArt.gold, 0.25); for _ in 0..<10 { c.set(Int(roll() * 96), Int(roll() * 60), 0xFFF6C8) } }; face([(.closed, .smile), (.sparkle, .smile)]); pose.glow = HappenArt.gold
            case .firefly: back = .night; beside(HappenArt.firefly(0.3, lit: 1), air: 18); face([(.happy, .smile), (.sparkle, .small)]); pose.lookY = -0.5
            case .duckling: beside(HappenArt.duckling(0, walking: false, left: false)); gx = 58; front[0].1 = 18; face([(.happy, .grin), (.sparkle, .smile)]); flip = true
            case .kitty: beside(HappenArt.kitty(0, pose: 1, left: true)); face([(.happy, .blep), (.wink, .smile), (.heart, .smile)])
            case .bee: back = .outside; beside(HappenArt.bee(0, left: true), air: 16); face([(.wide, .small), (.happy, .smile)])
            case .mouse: beside(HappenArt.mouse(0, left: true, crumb: true)); face([(.squint, .frown), (.wide, .gasp)]); pose.mark = .bang
            case .feather: beside(HappenArt.feather(0), air: 6); face([(.happy, .grin), (.closed, .smile)])
            case .yarn: beside(HappenArt.yarn(0.4)); face([(.wide, .blep), (.sparkle, .grin)]); pose.paws = .cheer
            case .button: beside(HappenArt.button(pressed: false)); face([(.smug, .fang), (.sparkle, .grin)])
            case .clover: back = .outside; beside(HappenArt.clover(0)); face([(.sparkle, .grin), (.happy, .smile)]); pose.paws = .cheer
            case .pebble: beside(HappenArt.pebble(0.6)); face([(.sparkle, .smile), (.smug, .smile)])
            case .bubblewrap: beside(HappenArt.bubblewrap(popped: 3)); face([(.closed, .grin), (.happy, .grin)])
            case .bubble: beside(HappenArt.bubble(0, r: 12), air: 8); face([(.wide, .small), (.sparkle, .smile)])
            case .fortune: beside(HappenArt.fortune(open: true)); face([(.wide, .small), (.happy, .smile)])
            case .treasure: back = .outside; beside(HappenArt.chest(open: true, t: 0.5)); face([(.sparkle, .grin), (.smug, .smile)]); pose.paws = .cheer
            case .dustbunny: beside(HappenArt.dustbunny(0, left: true)); face([(.wide, .gasp), (.squint, .smile)])
            case .gang: back = .desk; for (i, x) in [44, 56, 68].enumerated() { front.append((HappenArt.dustbunny(Double(i), left: true), x, ground - 29)) }; gx = 26; face([(.wide, .grin)])
            case .loaf: pose.squash = 4; face([(.closed, .smile), (.happy, .blep)])
            case .faces: face([(.squint, .fang), (.dots, .wobble), (.smug, .blep)])
            case .puddle: back = .rain; beside(HappenArt.puddle(0, splash: 0.6)); gx = 48; front[0].1 = 28; lift = 6; face([(.closed, .grin), (.happy, .grin)])
            case .snowangel: back = .snow; beside(HappenArt.snowangel()); face([(.happy, .smile), (.closed, .grin)])
            case .breeze: beside(HappenArt.leaf(0.3, 0xE59A3C), air: 20); face([(.squint, .gasp), (.wide, .wobble)]); pose.perk = -1
            case .sunbeam: back = .room; sky(HappenArt.sunbeam(1), 22, -2); face([(.closed, .smile)]); pose.squash = 2
            case .icecream: beside(HappenArt.icecream(1)); face([(.sparkle, .blep), (.happy, .chew)])
            case .cocoa: back = .snow; beside(HappenArt.cocoa(0.4)); face([(.closed, .smile), (.happy, .small)])
            case .sunrise: back = .outside; fx.append { c in c.ellipse(80, 50, 14, 14, 0xFFD27A, 0.5); c.ellipse(80, 50, 9, 9, 0xFFC04A) }; face([(.sleepy, .yawn), (.happy, .smile)])
            case .lunch: back = .room; beside(HappenArt.sandwich()); face([(.sparkle, .chew), (.happy, .grin)])
            case .latenight: back = .night; face([(.sleepy, .small), (.squint, .smile)])
            case .weekend: back = .outside; face([(.happy, .grin), (.sparkle, .grin)]); pose.paws = .cheer
            case .howl: back = .night; sky(HappenArt.moon(green: false), 44, -14); face([(.closed, .gasp)]); pose.lookY = -1
            case .doodle: back = .desk; beside(HappenArt.doodle(1), air: 20); face([(.smug, .smile), (.wink, .blep)])
            case .cloudshapes: back = .outside; sky(HappenArt.cloud(Int(roll() * 3), alpha: 1), 36, -10); face([(.happy, .small), (.sparkle, .smile)]); pose.lookY = -1
            case .paperheart: back = .room; beside(HappenArt.paperheart(0.4)); face([(.heart, .smile), (.happy, .smile)]); pose.paws = .hug
            case .hiddenhour: sky(HappenArt.moon(green: true), 44, -14); face([(.wide, .small)])
            case .tarot: beside(HappenArt.tarot(Int(roll() * 4), turn: 1), air: 10); face([(.wide, .small), (.sparkle, .smile)])
            case .bluedoor: beside(HappenArt.door(open: 0.3)); face([(.wide, .small)]); pose.mark = .what
            case .telly: back = .room; beside(HappenArt.telly(0.5, showing: 1)); fx.append { c in for y in 0..<PhotoArt.h { for x in 0..<PhotoArt.w where (x + y) % 2 == 0 { c.set(x, y, 0x101820, 0.35) } } }; face([(.wide, .small)])
            case .awaken: beside(HappenArt.spirit(0.5, alpha: 1), air: 6); face([(.wide, .gasp), (.sparkle, .small)]); pose.glow = 0x8FD3FF
            case .bondup: back = .room; beside(HappenArt.bondcard(3, t: 0.5), air: 10); face([(.heart, .smile), (.happy, .grin)]); pose.paws = .hug
            default: face([(.happy, .smile), (.sparkle, .grin)])
            }
        case .visitor(let v): back = .room; front.append((LifeArt.visitor(v, t: 0.6), 58, ground - 25)); gx = 34; face([(.happy, .grin), (.sparkle, .smile), (.wink, .smile)]); pose.paws = .wave
        case .hatched: back = .room; fx.append { c in c.ellipse(48, Double(ground) - 1, 18, 3, 0xF4EEDC); for (x, y) in [(28.0, 60.0), (66, 60), (70, 62)] { c.poly([(x, y), (x + 5, y - 4), (x + 8, y + 1), (x + 3, y + 3)], 0xF4EEDC) } }; face([(.wide, .small), (.sparkle, .gasp)])
        case .grew: back = .room; fx.append { c in for _ in 0..<26 { c.rect(Int(roll() * 96), Int(roll() * 56), 2, 2, [0xFF8FB0, 0xFFE27A, 0x7FE0CF, 0xA79BF0][Int(roll() * 4) % 4]) } }; face([(.sparkle, .grin), (.happy, .grin)]); pose.paws = .cheer
        case .outfit: back = .room; fx.append { c in c.ellipse(48, Double(ground), 20, 4, 0xFFF1B8, 0.7); for _ in 0..<6 { let x = 20 + roll() * 56, y = 8 + roll() * 30; c.line(x - 2, y, x + 2, y, 0xFFFFFF); c.line(x, y - 2, x, y + 2, 0xFFFFFF) } }; face([(.smug, .smile), (.sparkle, .smile), (.wink, .smile)]); pose.mark = .shine
        case .birthday(let n): back = .room; front.append((cake(n), 60, ground - 15)); gx = 34; fx.append { c in balloons(c) }; face([(.happy, .grin), (.sparkle, .grin)]); pose.paws = .cheer
        case .days(let n): back = .room; fx.append { c in banner(c, "\(n) DAYS") }; face([(.happy, .grin), (.heart, .smile)]); pose.paws = .hug
        case .trip(let f): back = .outside; front.append((LifeArt.find(f), 62, ground - 17)); gx = 36; face([(.sparkle, .grin), (.smug, .smile)])
        case .trick: back = .room; lift = 8; fx.append { c in for k in 0..<5 { let q = Double(k) * 1.25; c.line(48 + cos(q) * 22, 34 + sin(q) * 18, 48 + cos(q) * 27, 34 + sin(q) * 22, 0xFFFFFF, 0.8) } }; face([(.sparkle, .grin), (.closed, .grin)]); pose.paws = .cheer
        case .cosy: back = .room; beside(HappenArt.cocoa(0.4)); face([(.closed, .smile), (.happy, .small)])
        case .you: back = .room; face([(.wink, .smile), (.happy, .blep), (.sparkle, .grin)]); pose.paws = .wave
        }
        backdrop(c, back, dark: dark || back == .night, roll)
        for (a, x, y) in behind { c.blit(a, x, y) }
        for f in fx { f(c) }
        pose.flip = flip; pose.lift = lift
        let g = GlimArt.draw(p.form, p.coat, wear: p.worn, pose, custom: custom); c.blit(g, Int(gx) - GlimArt.size / 2, ground - GlimArt.footY)
        for (a, x, y) in front { c.blit(a, x, y) }
        // Now and then his own paw gets in the shot. He took it, after all.
        if roll() < 0.06 { c.ellipse(4, 70, 13, 11, p.coat.ramp.mid, 0.9); c.ellipse(2, 72, 9, 7, p.coat.ramp.hi, 0.5) }
        film(c, p.date); return c
    }

    private static func half(_ c: PixelCanvas) -> PixelCanvas { let o = PixelCanvas(c.w / 2, c.h / 2); for y in 0..<o.h { for x in 0..<o.w { o.px[y * o.w + x] = c.px[(y * 2) * c.w + x * 2] } }; return o }

    private static func backdrop(_ c: PixelCanvas, _ b: Backdrop, dark: Bool, _ roll: () -> Double) {
        func sky(_ top: RGB, _ bottom: RGB) { for y in 0..<ground { c.rect(0, y, w, 1, mix(top, bottom, Double(y) / Double(ground))) } }
        func stars() { for _ in 0..<14 { c.set(Int(roll() * 96), Int(roll() * 40), 0xFFF6C8, 0.5 + roll() * 0.5) } }
        switch b {
        case .room:
            c.rect(0, 0, w, ground, 0xF2D7B6); for x in stride(from: 3, to: w, by: 8) { c.rect(x, 0, 2, ground, 0xEBCBA6) }
            c.rect(62, 8, 24, 20, 0x8F6A52); c.rect(64, 10, 20, 16, dark ? 0x262B5C : 0x9FD3F5); c.rect(73, 10, 2, 16, 0x8F6A52); c.rect(64, 17, 20, 2, 0x8F6A52)
            if dark { c.set(67, 12, 0xFFF6C8); c.set(80, 21, 0xFFF6C8); c.ellipse(79, 13, 2, 2, 0xFFF4C8) } else { c.ellipse(68, 22, 4, 2, 0xFFFFFF, 0.8) }
            c.rect(8, 12, 14, 12, Ink.brassLo); c.rect(9, 13, 12, 10, 0xFFE6EE); c.text(":3", 10, 15, 0xE5869E) // a picture of him, on his wall
            c.rect(0, ground - 3, w, 3, 0x8F6A52); c.rect(0, ground, w, h - ground, 0xB98A5E); for y in stride(from: ground + 3, to: h, by: 4) { c.rect(0, y, w, 1, 0xA2754C) }
            if dark { c.rect(0, 0, w, h, 0x1E1838, 0.25) }
        case .outside, .night:
            if dark { sky(0x141433, 0x3A2F6B); stars() } else { sky(0x8FCBF2, 0xDDF1FF); c.ellipse(20, 14, 9, 4, 0xFFFFFF, 0.9); c.ellipse(26, 12, 6, 4, 0xFFFFFF, 0.9) }
            c.rect(0, ground, w, h - ground, dark ? 0x2F4A3A : 0x6DB56B); c.rect(0, ground, w, 1, dark ? 0x3F5E48 : 0x8FCF7A)
            for _ in 0..<6 { c.set(Int(roll() * 96), ground + 2 + Int(roll() * 6), dark ? 0x9C98AE : [0xFF8FB0, 0xFFE27A, 0xFFFFFF][Int(roll() * 3) % 3]) }
        case .desk:
            // His desktop: a dreamy wallpaper and your Dock along the bottom.
            if dark { sky(0x2A2350, 0x5B3F6E); stars() } else { sky(0xB9A8F0, 0xF7C6D9) }
            c.rect(0, ground, w, h - ground, dark ? 0x4A3A5C : 0xEFD3E4); c.rect(4, ground + 1, 51, 7, 0xFFFFFF, 0.45)
            for (i, col) in [0x5FA8F0, 0xFF6F61, 0xFFC94A, 0x6DCB7A, 0xB48CF2].enumerated() { c.rect(7 + i * 9, ground + 2, 6, 5, RGB(col)) }
        case .snow:
            sky(dark ? 0x232A4C : 0xBCD3EC, dark ? 0x4A5478 : 0xEAF2FB); c.rect(0, ground, w, h - ground, 0xF4F8FF); c.rect(0, ground, w, 1, 0xD8E6F8)
            for _ in 0..<22 { c.set(Int(roll() * 96), Int(roll() * 64), 0xFFFFFF, 0.9) }
        case .rain:
            sky(dark ? 0x1E2436 : 0x8C9BB0, dark ? 0x3A4256 : 0xC2CCDA); c.rect(0, ground, w, h - ground, dark ? 0x2E3E36 : 0x5E9460)
            for _ in 0..<26 { let x = roll() * 96, y = roll() * 60; c.line(x, y, x - 1, y + 3, 0xDDEEFF, 0.6) }
        }
    }

    /// A little film camera finish: soft corners and the orange date in the corner.
    private static func film(_ c: PixelCanvas, _ d: Date) {
        for y in 0..<h { for x in 0..<w { let dx = (Double(x) - 47.5) / 48, dy = (Double(y) - 35.5) / 36, e = dx * dx + dy * dy; if e > 0.75 { c.set(x, y, 0x1A1424, min(0.35, (e - 0.75) * 0.5)) } } }
        let k = Calendar.current.dateComponents([.year, .month, .day], from: d), stamp = String(format: "%d %d '%02d", k.month ?? 1, k.day ?? 1, (k.year ?? 2026) % 100)
        var x = w - stamp.count * 4 - 2
        for ch in stamp { if let rows = tiny[ch] { for (j, bits) in rows.enumerated() { for i in 0..<3 where bits & (4 >> i) != 0 { c.set(x + i, h - 8 + j, 0xFF9A3C, 0.9) } } }; x += ch == "'" ? 2 : 4 }
    }
    /// Little 3 x 5 numbers for the date stamp.
    private static let tiny: [Character: [Int]] = ["0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [7, 1, 7, 4, 7], "3": [7, 1, 3, 1, 7], "4": [5, 5, 7, 1, 1], "5": [7, 4, 7, 1, 7],
                                                  "6": [7, 4, 7, 5, 7], "7": [7, 1, 2, 2, 2], "8": [7, 5, 7, 5, 7], "9": [7, 5, 7, 1, 7], "'": [4, 4, 0, 0, 0]]
    private static func cake(_ n: Int) -> PixelCanvas {
        let c = PixelCanvas(26, 16); c.rect(3, 7, 20, 8, 0xF4E1C1); c.rect(3, 7, 20, 3, 0xFF8FB0); for x in stride(from: 4, to: 22, by: 4) { c.rect(x, 10, 2, 1, 0xFF8FB0) }
        for i in 0..<min(n, 4) { let x = 7 + i * 4; c.rect(x, 2, 1, 5, [0x7FE0CF, 0xFFE27A, 0xA79BF0, 0xFF8FB0][i]); c.set(x, 1, 0xFFB45A); c.set(x, 0, 0xFFE27A, 0.7) }
        c.outline(Ink.dark); return c
    }
    private static func balloons(_ c: PixelCanvas) {
        for (x, col) in [(10.0, RGB(0xFF8FB0)), (20, 0x7FE0CF), (86, 0xFFE27A)] { c.line(x, 22, x + 1, 40, 0x6B5849); c.ellipse(x, 16, 5, 6, col); c.set(Int(x) - 2, 13, 0xFFFFFF) }
    }
    private static func banner(_ c: PixelCanvas, _ text: String) {
        let tw = c.textWidth(text) + 10, x = (w - tw) / 2
        c.line(Double(x) - 6, 3, Double(x), 6, 0x6B5849); c.line(Double(x + tw), 6, Double(x + tw) + 6, 3, 0x6B5849)
        c.rect(x, 4, tw, 11, 0xFF8FB0); c.rect(x, 4, tw, 1, 0xFFB9CF); c.text(text, x + 5, 6, 0xFFFFFF)
    }
}
