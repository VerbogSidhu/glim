import Foundation

// Glim's doodles. Now and then, when he's got nothing on, he gets out a crayon and draws whatever's on his mind: the
// song that's playing, the weather where you are, the time, something he noticed you doing, the snail. He leaves it on
// the desktop for a while, and it goes on his doodle stack, where you can flip through them and save one as a PNG.
// Kept as what was drawn, not as pixels, so the save stays small and each doodle draws the same way every time.
// His notes on them are in his old voice: short, dry, a bit proud, always counting.

/// What a doodle is of.
enum Sketch: String, CaseIterable, Codable {
    // what's playing
    case song, headphones
    // outside
    case sun, rain, snow, storm, fog, clouds, wind, hot, cold
    // the time
    case morning, lunch, moon, stars, clock, monday, friday
    // the time of year
    case leaf, flower, tree, pumpkin, heart, fireworks
    // things he noticed you doing
    case calculator, capsLock, typing, scroll, drive, screens, offline, battery, windows
    // pals, and the two of you
    case snail, chicken, ghost, kitty, you, me

    var title: String {
        switch self {
        case .song: "The song that was on"; case .headphones: "Headphones"
        case .sun: "The sun"; case .rain: "Rain"; case .snow: "A snowman"; case .storm: "Lightning"; case .fog: "Fog"; case .clouds: "Clouds"; case .wind: "The wind"; case .hot: "A melting lolly"; case .cold: "Him in a scarf"
        case .morning: "A cup of coffee"; case .lunch: "A sandwich"; case .moon: "The moon"; case .stars: "Nine stars"; case .clock: "The time"; case .monday: "Monday"; case .friday: "A small party"
        case .leaf: "A leaf"; case .flower: "A flower"; case .tree: "A Christmas tree"; case .pumpkin: "A pumpkin"; case .heart: "A heart"; case .fireworks: "Fireworks"
        case .calculator: "Your calculator"; case .capsLock: "A big A"; case .typing: "You, typing"; case .scroll: "A very long scroll"; case .drive: "Your drive"; case .screens: "Two screens"
        case .offline: "The internet"; case .battery: "A tired battery"; case .windows: "All your windows"
        case .snail: "The snail"; case .chicken: "The chicken"; case .ghost: "A friendly ghost"; case .kitty: "A cat"; case .you: "You"; case .me: "Self portrait"
        }
    }

    /// What he notices that's worth drawing, from the things Noticer writes down.
    static func noticed(_ q: Quirk) -> Sketch? {
        switch q {
        case .calculator: .calculator
        case .capsLock: .capsLock
        case .essay, .lateTyping, .fridayLate: .typing
        case .scrolling: .scroll
        case .driveIn: .drive
        case .screenAdded: .screens
        case .offline: .offline
        case .lowPower, .halfBattery: .battery
        case .appHopping, .appHoard, .longHaul: .windows
        default: nil
        }
    }

    /// What he writes under it. Only letters, numbers and simple marks, so it prints in pixel type.
    func captions(_ n: DoodleNow) -> [String] {
        let tune = n.song.map(Doodles.tidy) ?? "", who = n.artist.map(Doodles.tidy) ?? ""
        switch self {
        case .song:
            var l = ["The song that was on. I drew the notes. Not all of them.", "Music. I gave it legs so it could dance. Is that how music works?"]
            if !tune.isEmpty { l += ["This is \(tune). It sounded orange to me.", "\(tune). I drew it while it was on. You can sort of hear it."] }
            if !who.isEmpty { l += ["A drawing of \(who). From memory. I've never seen \(who).", "\(who) again. I don't mind. I drew the notes bigger this time."] }
            return l
        case .headphones: return ["Headphones. For you. Pretend ones.", "Headphones. I can't wear them. No ear holes. Just ears."]
        case .sun: return ["The sun. I gave it sunglasses. It's very bright.", "It's sunny where you are. I checked. Here it's crayon."]
        case .rain: return ["Rain. I did 40 drops. Then I got bored.", "It's raining out there. In here it's dry. And yellow. That's me."]
        case .snow: return ["A snowman. He's called Gerald. He's cold.", "Snow! I drew a snowman. He's shorter than the real ones. So am I."]
        case .storm: return ["Lightning. I drew it fast so it couldn't move.", "A storm. I'm not scared. I'm drawing. That's different."]
        case .fog: return ["This is fog. It's very accurate.", "Fog. You can't see anything. That's the point. That's the art."]
        case .clouds: return ["Clouds. One of them looks like a boot. Can you find it?", "It's cloudy. I drew three. There were more."]
        case .wind: return ["The wind. I drew it sideways. That's how wind goes.", "Windy out. I drew a leaf being blown about. It's fine. It's a leaf."]
        case .hot: return ["An ice lolly. Melting. It's too warm for this.", "It's hot out there. The lolly didn't make it. Neither did my crayon."]
        case .cold:
            let t = n.temp.map { "It's \(Int($0.rounded())) degrees." } ?? "It's cold."
            return ["Me in a scarf. \(t) Brr.", "Cold out. I drew myself a scarf. I can't wear it. It's paper."]
        case .morning: return ["Coffee. You first. I don't drink coffee.", "Morning. I drew you a coffee. Did you eat breakfast?"]
        case .lunch: return ["A sandwich. Is it lunch yet? It feels like lunch.", "Lunch. It's a drawing of lunch. Please eat real lunch."]
        case .moon: return ["The moon. It's up. So are we.", "The moon. I did it from the window. It held very still for me."]
        case .stars: return ["Stars. I counted them. 9. So I drew 9.", "Nine stars. There were more. I ran out of yellow."]
        case .clock:
            let h = n.hour % 12 == 0 ? 12 : n.hour % 12
            return ["The time. It was \(h) o'clock. Now it's a bit later.", "A clock. It says \(h). I drew the hands myself.", "It's \(h)ish. I drew it so we wouldn't forget."]
        case .monday: return ["Monday. I gave it a face. It's a grumpy face.", "Monday again. We'll get through it. Here's a drawing of us getting through it."]
        case .friday: return ["Friday! I drew a little party. It's very small.", "It's Friday. Party hat. Balloon. That's the whole party."]
        case .leaf: return ["A leaf. It fell off a tree. I caught it. On paper.", "Autumn. I did the leaf orange. Some of them are orange."]
        case .flower: return ["A flower. I grew it with crayon. It's quicker.", "Spring. Flower. I counted the petals. 5. Same as the real one."]
        case .tree: return ["A Christmas tree. I'm the star on top. Obviously.", "Tree. Lights. Presents. One of them is for you. It's a drawing of a present."]
        case .pumpkin: return ["A pumpkin. Boo. Did it work?", "Spooky pumpkin. I gave it a friendly face. Just in case."]
        case .heart: return ["A heart. It's for you. Don't make it weird.", "It's a heart. It's a bit wonky. I did it with my paw."]
        case .fireworks: return ["Fireworks. Bang. I can't do the noise on paper.", "Fireworks! I did them in every colour. All 6."]
        case .calculator: return ["Your calculator. I did a sum on it. 2 + 2. It said 4. Good.", "The calculator. I saw you open it. Nobody opens it. I drew it to celebrate."]
        case .capsLock: return ["A big A. You had caps lock on. I noticed.", "THIS IS A DRAWING OF CAPS LOCK. Sorry. It's still on in my head."]
        case .typing: return ["You, typing. Lots of typing. I drew 3 keys. There are more.", "You at the keyboard. Tap tap tap. I did the sounds as lines."]
        case .scroll: return ["A very long scroll. It goes off the page. Like yours did.", "Scrolling. I drew it as a scroll. That's a joke. I'm proud of it."]
        case .drive: return ["That drive you plugged in. Hello, drive.", "A little drive. I don't know what's on it. I didn't look. I drew it."]
        case .screens: return ["Two screens. Twice the room. I've drawn us on both.", "Another screen! More places to walk. I drew a map."]
        case .offline: return ["The internet. Before it went. I miss it a bit.", "The wifi. I drew it with a cross. That's what it felt like."]
        case .battery: return ["A battery. It's a bit tired. I know the feeling.", "Low battery. I drew it a little bed."]
        case .windows: return ["All your windows. I ran out of paper.", "Your windows. I drew four. You have more. I counted."]
        case .snail: return ["The snail. He's very fast in this one. Artistic licence.", "Snail. From memory. He moved while I was drawing. Only a bit."]
        case .chicken: return ["The chicken. She was in the egg. I'm still not over it.", "Chicken. I gave her a hat. She didn't ask for one."]
        case .ghost: return ["A ghost. It's friendly. I asked.", "Ghost. I drew it at night. It felt right. Not scary. A bit scary."]
        case .kitty: return ["A cat. Pointy ears. Like mine, a bit.", "A cat. She'd hate this. She'd sit on it."]
        case .you: return ["This is you. I got your good side. Both sides.", "You, at the computer. That's most of the drawings of you. It's most of you."]
        case .me: return ["Self portrait. I'm very bright in it. Accurate.", "Me. I did my tail twice. It's a good tail.", "This is me. I'm the yellow bit. And the rest."]
        }
    }
}

/// What's going on, as far as his drawing goes. Built by Doodler.swift from the clock, the weather, the song and
/// what Noticer wrote down; tests make their own.
struct DoodleNow {
    var hour = 12, weekday = 0, sky: Sky? = nil, temp: Double? = nil, windy = false, season = Season.winter, day: Day? = nil
    var song: String? = nil, artist: String? = nil
    /// Little things he noticed lately, newest first.
    var noticed: [Quirk] = []
    var night: Bool { hour >= 21 || hour < 5 }
}

/// Picking what to draw. Pure bookkeeping, so it can be tested without a desktop.
enum Doodles {
    /// Everything worth drawing right now, and how much he wants to.
    static func ideas(_ n: DoodleNow) -> [(Sketch, Double)] {
        var out: [(Sketch, Double)] = []
        func add(_ s: Sketch, _ w: Double) { out.append((s, w)) }
        if n.song != nil { add(.song, 4); add(.headphones, 1) }
        switch n.sky {
        case .clear?: if !n.night { add(.sun, 2.5) } else { add(.stars, 1) }
        case .cloudy?: add(.clouds, 2)
        case .fog?: add(.fog, 3)
        case .drizzle?, .rain?: add(.rain, 3)
        case .snow?: add(.snow, 4)
        case .storm?: add(.storm, 4)
        case nil: break
        }
        if n.windy { add(.wind, 2) }
        if let t = n.temp { if t >= 28 { add(.hot, 2.5) } else if t <= 2 { add(.cold, 2.5) } }
        if (6...10).contains(n.hour) { add(.morning, 2) }
        if (12...14).contains(n.hour) { add(.lunch, 2) }
        if n.night { add(.moon, 2); add(.stars, 1.5); add(.ghost, 1.2) } else { add(.ghost, 0.2) }
        add(.clock, 0.8)
        if n.weekday == 2, n.hour < 14 { add(.monday, 2) }
        if n.weekday == 6, n.hour >= 14 { add(.friday, 2.5) }
        switch n.season { case .autumn: add(.leaf, 1.5); case .spring: add(.flower, 1.5); case .summer: add(.sun, 0.5); case .winter: add(.tree, 0.3) }
        switch n.day {
        case .christmas?, .christmasEve?: add(.tree, 6)
        case .halloween?: add(.pumpkin, 6)
        case .valentine?: add(.heart, 6)
        case .newYear?, .newYearsEve?: add(.fireworks, 6)
        default: break
        }
        add(.heart, 0.3)
        for (i, q) in n.noticed.prefix(3).enumerated() { if let s = Sketch.noticed(q) { add(s, i == 0 ? 4 : 2) } }
        add(.snail, 1); add(.chicken, 0.7); add(.kitty, 0.6); add(.you, 1); add(.me, 1)
        // The same thing can come up twice (sun in summer). Add the weights together.
        var merged: [(Sketch, Double)] = []
        for (s, w) in out { if let i = merged.firstIndex(where: { $0.0 == s }) { merged[i].1 += w } else { merged.append((s, w)) } }
        return merged
    }
    /// One of them, by weight, leaving out what he drew lately (unless that's all there is).
    static func pick(_ n: DoodleNow, recent: [Sketch], roll: Double) -> Sketch {
        let all = ideas(n), fresh = all.filter { !recent.contains($0.0) }, pool = fresh.isEmpty ? all : fresh
        let total = pool.reduce(0) { $0 + $1.1 }; var r = max(0, min(0.999_999, roll)) * total
        for (s, w) in pool { if r < w { return s }; r -= w }
        return pool.last?.0 ?? .me
    }
    /// A song or artist name with anything pixel type can't print taken out.
    static func tidy(_ s: String) -> String {
        let plain = s.replacingOccurrences(of: "\u{2019}", with: "'").replacingOccurrences(of: "&", with: "and")
        let kept = String(plain.filter { let u = String($0).uppercased(); return u.count == 1 && PixelFont.glyphs[Character(u)] != nil })
        let squashed = kept.split(separator: " ").joined(separator: " ")
        return squashed.count > 28 ? String(squashed.prefix(27)) + "." : squashed
    }
    /// How long one stays on the desktop once he's finished it (the last bit fading out), and how many at once.
    static let stay = 5.0, fade = 1.5, most = 3
    /// The least time between two he draws by himself.
    static let rest = 20.0 * 60
}

/// One doodle.
struct Doodle: Codable, Identifiable, Equatable {
    var id = UUID(); var date: Date; var key: String; var caption: String; var coat: Coat; var seed = 0; var kept = false
    var sketch: Sketch { Sketch(rawValue: key) ?? .me }
    init(date: Date, sketch: Sketch, caption: String, coat: Coat, seed: Int) { self.date = date; key = sketch.rawValue; self.caption = caption; self.coat = coat; self.seed = seed }
    /// Anything missing takes a default, so older or newer saves keep loading.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID(); date = try c.decode(Date.self, forKey: .date); key = try c.decode(String.self, forKey: .key)
        caption = (try? c.decode(String.self, forKey: .caption)) ?? ""; coat = (try? c.decode(Coat.self, forKey: .coat)) ?? .dusk
        seed = (try? c.decode(Int.self, forKey: .seed)) ?? 0; kept = (try? c.decode(Bool.self, forKey: .kept)) ?? false
    }
}

/// The doodle stack, in the save as `doodles`.
struct Sketchbook: Codable {
    /// Newest first.
    var pages: [Doodle] = []
    /// Everything he's ever drawn, so firsts stay firsts after old ones make room.
    var drawn: [String] = []
    var total = 0, saved = 0
    var lastAuto: Date?
    /// How many it holds. Starred ones always stay; the oldest of the rest make room.
    static let room = 48
    init() {}
    /// Anything missing takes its default, and a doodle that can't be read (a newer kind, say) is skipped.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        pages = ((try? c.decode([Maybe<Doodle>].self, forKey: .pages)) ?? []).compactMap(\.value).filter { Sketch(rawValue: $0.key) != nil }
        drawn = (try? c.decode([String].self, forKey: .drawn)) ?? []; total = (try? c.decode(Int.self, forKey: .total)) ?? pages.count
        saved = (try? c.decode(Int.self, forKey: .saved)) ?? 0; lastAuto = try? c.decode(Date.self, forKey: .lastAuto)
    }
    private struct Maybe<T: Decodable>: Decodable { var value: T?; init(from d: Decoder) throws { value = try? T(from: d) } }
}

extension Achievement {
    /// Stickers for the doodle stack. Added to `all`.
    static let doodling: [Achievement] = [
        .init(id: "doodle1", title: "Fridge material", detail: "Glim draws his first doodle", reward: 15),
        .init(id: "doodle25", title: "A whole stack", detail: "Glim draws 25 doodles", reward: 60),
        .init(id: "doodle12", title: "Range", detail: "Glim draws 12 different things", reward: 80),
        .init(id: "doodlesave", title: "Framed", detail: "Save one of his doodles to your Mac", reward: 15),
    ]
}

extension PetStore {
    /// Draws something. By himself only now and then, and only with Drawing Doodles on; asked from his menu (`asked`), any time he's up.
    @discardableResult func doodle(_ n: DoodleNow, asked: Bool = false, roll: Double = .random(in: 0..<1)) -> Doodle? {
        guard s.form != .egg, !s.dim, !s.asleep, !away else { return nil }
        let t = now()
        if !asked { guard Feature.doodles.on, s.doodles.lastAuto.map({ t.timeIntervalSince($0) >= Doodles.rest }) ?? true else { return nil } }
        let recent = s.doodles.pages.prefix(6).map(\.sketch), sketch = Doodles.pick(n, recent: recent, roll: roll)
        let seed = Int.random(in: 0..<1_000_000), pool = sketch.captions(n)
        let d = Doodle(date: t, sketch: sketch, caption: pool[seed % pool.count], coat: s.coat, seed: seed)
        s.doodles.pages.insert(d, at: 0); s.doodles.total += 1
        if !asked { s.doodles.lastAuto = t }
        if !s.doodles.drawn.contains(sketch.rawValue) { s.doodles.drawn.append(sketch.rawValue); note("Drew \(sketch.title.lowercased()). It's on the stack.") }
        while s.doodles.pages.count > Sketchbook.room, let i = s.doodles.pages.lastIndex(where: { !$0.kept }) { s.doodles.pages.remove(at: i) }
        unlock("doodle1"); if s.doodles.total >= 25 { unlock("doodle25") }; if s.doodles.drawn.count >= 12 { unlock("doodle12") }
        return d
    }
    /// Stars it, or takes the star off. Starred doodles never make room for new ones.
    func keepDoodle(_ id: UUID) { if let i = s.doodles.pages.firstIndex(where: { $0.id == id }) { s.doodles.pages[i].kept.toggle() } }
    /// One saved to your Mac.
    func doodleSaved(_ n: Int = 1) { s.doodles.saved += n; unlock("doodlesave") }
    /// A file name for it.
    func fileName(_ d: Doodle) -> String { "\(s.name) - doodle - \(d.sketch.title) - \(d.date.formatted(.iso8601.year().month().day()))".replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-") + ".png" }
    /// Now and then instead of his usual chatter: an old doodle he came across on the stack.
    func doodleNews(_ roll: Double = .random(in: 0..<1)) -> String? {
        guard s.form != .egg, !s.dim, roll < 0.04, let old = s.doodles.pages.dropFirst(2).randomElement() else { return nil }
        let when = old.date.formatted(.dateTime.weekday(.wide)), what = old.sketch.title.lowercased()
        return ["Found my doodle of \(what). From \(when). Still good.", "I keep thinking about my drawing of \(what). I'd do the same again.", "There's a doodle of \(what) on my stack. It's one of my better ones. Top 3."][Int(roll * 75) % 3]
    }
}

// MARK: Drawing

/// Draws the doodles: crayon on a scrap of paper with a bit of tape at the top. The paper is 48 x 48, shown at twice
/// the size on the desktop. `drawn` goes from 0 to 1 while he's drawing it, one stroke at a time.
enum DoodleArt {
    static let w = 48, h = 48
    /// Crayons. His box has twelve.
    enum Ink {
        static let red: RGB = 0xE5483A, orange: RGB = 0xF08A3C, yellow: RGB = 0xF2C230, green: RGB = 0x5DAE4F, blue: RGB = 0x3F7FD0, sky: RGB = 0x7DC3EE
        static let purple: RGB = 0x8A63D2, pink: RGB = 0xEE7FA8, brown: RGB = 0x8A5A3B, grey: RGB = 0x8D8D99, pencil: RGB = 0x3A3A48, white: RGB = 0xFFFFFF
    }
    private static let paperInk: RGB = 0xFBF7EE, paperEdge: RGB = 0xDCD2C0, tape: RGB = 0xF3E7B0

    /// One crayon mark.
    enum Stroke {
        case path([(Double, Double)], RGB, Int)
        /// Scribbled in, the way you colour an oval with a crayon.
        case fill(Double, Double, Double, Double, RGB)
        case dot(Double, Double, RGB)
        case word(String, Int, Int, RGB)
    }

    /// The scrap of paper, with as much of the drawing as he's done.
    static func paper(_ d: Doodle, drawn: Double = 1, alpha: Double = 1) -> PixelCanvas {
        let c = PixelCanvas(w, h)
        var r = UInt64(truncatingIfNeeded: d.seed &* 2654435761 &+ 7)
        func roll() -> Double { r = r &* 6364136223846793005 &+ 1442695040888963407; return Double(r >> 33) / Double(1 << 31) }
        // Torn a bit at the corners, never quite square.
        let tilt = (roll() - 0.5) * 2
        for y in 2..<h - 1 { let shift = Int((Double(y) - 24) * tilt * 0.04); c.rect(3 + shift, y, w - 6, 1, paperInk, alpha) }
        for y in 2..<h - 1 { let shift = Int((Double(y) - 24) * tilt * 0.04); c.set(3 + shift, y, paperEdge, alpha); c.set(w - 4 + shift, y, paperEdge, alpha) }
        c.rect(3, 2, w - 6, 1, paperEdge, alpha); c.rect(3, h - 2, w - 6, 1, paperEdge, alpha)
        let art = PixelCanvas(w, h), all = strokes(d), shown = Double(all.count) * max(0, min(1, drawn))
        for (i, s) in all.enumerated() where Double(i) < shown { draw(s, on: art, part: min(1, shown - Double(i)), roll) }
        c.blit(art, 0, 0, alpha: alpha)
        // Tape, a bit crooked, on top of everything.
        let tx = 18 + Int(roll() * 8); c.rect(tx, 0, 12, 4, tape, 0.85 * alpha); c.rect(tx, 0, 12, 1, 0xFFF8D8, 0.6 * alpha)
        return c
    }

    /// The doodle with his note written underneath, for the stack and for saving.
    static func page(_ d: Doodle, caption: Bool = true) -> PixelCanvas {
        let lines = caption ? wrap(d.caption.uppercased(), 16) : [], foot = 13 + lines.count * 9
        let c = PixelCanvas(w * 2 + 10, h * 2 + 6 + foot)
        c.rect(0, 0, c.w, c.h, 0xFBF7EE); c.frame(0, 0, c.w, c.h, 0xD8CFBF)
        let big = paper(d).upscaled(2); c.blit(big, 5, 4)
        let day = d.date.formatted(.dateTime.month(.abbreviated).day()).uppercased()
        c.text(day, 6, h * 2 + 6, 0x8F7E66)
        for (i, l) in lines.enumerated() { c.text(l, 6, h * 2 + 17 + i * 9, 0x3A2E2A) }
        return c
    }

    /// Words split into lines that fit, in pixel type 6 wide. Anything it can't print is left out.
    static func wrap(_ text: String, _ chars: Int) -> [String] {
        let printable = String(text.filter { PixelFont.glyphs[$0] != nil })
        var out: [String] = [], line = ""
        for var word in printable.split(separator: " ").map(String.init) {
            while word.count > chars { if !line.isEmpty { out.append(line); line = "" }; out.append(String(word.prefix(chars))); word = String(word.dropFirst(chars)) }
            if line.isEmpty { line = word } else if line.count + 1 + word.count <= chars { line += " " + word } else { out.append(line); line = word }
        }
        if !line.isEmpty { out.append(line) }; return out
    }

    private static func draw(_ s: Stroke, on c: PixelCanvas, part: Double, _ roll: () -> Double) {
        func j() -> Double { (roll() - 0.5) * 0.9 }
        switch s {
        case .path(let pts, let ink, let width):
            guard pts.count > 1 else { return }
            let wob = pts.map { ($0.0 + j(), $0.1 + j()) }, n = Int((Double(wob.count - 1) * part).rounded(.up))
            for k in 0..<min(n, wob.count - 1) { c.line(wob[k].0, wob[k].1, wob[k + 1].0, wob[k + 1].1, ink, 0.95, width: width) }
        case .fill(let cx, let cy, let rx, let ry, let ink):
            // Zig-zag hatching, a bit see-through and never quite to the edge.
            let rows = Int(ry * 2 / 1.5), upto = Int((Double(rows) * part).rounded(.up))
            for k in 0..<max(0, min(rows, upto)) {
                let y = cy - ry + 0.75 + Double(k) * 1.5, dy = (y - cy) / ry, half = rx * (1 - dy * dy).squareRoot() * 0.92
                guard half > 0.4 else { continue }
                let a = cx - half + j(), b = cx + half + j()
                c.line(k % 2 == 0 ? a : b, y, k % 2 == 0 ? b : a, y + 0.7, ink, 0.7)
            }
        case .dot(let x, let y, let ink): c.rect(Int(x.rounded()), Int(y.rounded()), 2, 2, ink)
        case .word(let t, let x, let y, let ink): c.text(String(t.prefix(Int((Double(t.count) * part).rounded(.up)))), x, y, ink)
        }
    }

    // MARK: What each one looks like

    /// A ring of points, for circles and ovals. `from` and `to` in turns, 0 at the right, going clockwise on screen.
    private static func ring(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, from: Double = 0, to: Double = 1, steps: Int = 16) -> [(Double, Double)] {
        (0...steps).map { k in let q = (from + (to - from) * Double(k) / Double(steps)) * 2 * .pi; return (cx + cos(q) * rx, cy + sin(q) * ry) }
    }
    private static func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> [(Double, Double)] { [(x, y), (x + w, y), (x + w, y + h), (x, y + h), (x, y)] }

    /// The marks for one doodle, in the order he makes them.
    static func strokes(_ d: Doodle) -> [Stroke] {
        typealias I = Ink
        var out: [Stroke] = []
        func line(_ pts: [(Double, Double)], _ c: RGB, _ w: Int = 1) { out.append(.path(pts, c, w)) }
        func oval(_ x: Double, _ y: Double, _ rx: Double, _ ry: Double, _ c: RGB, fill: RGB? = nil) { if let f = fill { out.append(.fill(x, y, rx, ry, f)) }; line(ring(x, y, rx, ry), c) }
        func dot(_ x: Double, _ y: Double, _ c: RGB = I.pencil) { out.append(.dot(x, y, c)) }
        func smile(_ x: Double, _ y: Double, _ r: Double, _ c: RGB = I.pencil) { line(ring(x, y, r, r * 0.7, from: 0.05, to: 0.45, steps: 6), c) }
        func note(_ x: Double, _ y: Double, _ c: RGB) { line(ring(x, y, 2.2, 1.6, steps: 8), c); out.append(.dot(x - 1, y - 1, c)); line([(x + 2, y), (x + 2, y - 8)], c); line([(x + 2, y - 8), (x + 5, y - 6)], c) }
        func star(_ x: Double, _ y: Double, _ r: Double, _ c: RGB) { line((0...10).map { k in let q = Double(k) / 10 * 2 * .pi - .pi / 2, rr = k % 2 == 0 ? r : r * 0.45; return (x + cos(q) * rr, y + sin(q) * rr) }, c) }
        func glim(_ x: Double, _ y: Double, _ s: Double) {
            // Him, in crayon: pointy ears, a pale tummy, and his tail with the light on the end. Always his own colours.
            let r = d.coat.ramp
            out.append(.fill(x, y, 7 * s, 6 * s, r.hi)); line(ring(x, y, 7 * s, 6 * s), r.lo)
            line([(x - 6 * s, y - 2 * s), (x - 5 * s, y - 10 * s), (x - 1.5 * s, y - 5.5 * s)], r.lo); line([(x + 1.5 * s, y - 5.5 * s), (x + 5 * s, y - 10 * s), (x + 6 * s, y - 2 * s)], r.lo)
            out.append(.fill(x, y + 2.5 * s, 3.2 * s, 2.6 * s, I.white))
            dot(x - 3 * s, y - 1.5 * s); dot(x + 2 * s, y - 1.5 * s); smile(x, y + 0.5 * s, 1.5 * s)
            line([(x + 7 * s, y + 3 * s), (x + 11 * s, y + 1 * s), (x + 12 * s, y - 5 * s), (x + 10 * s, y - 9 * s)], r.lo)
            out.append(.fill(x + 10 * s, y - 10 * s, 2.4 * s, 2.4 * s, I.yellow)); line(ring(x + 10 * s, y - 10 * s, 2.4 * s, 2.4 * s, steps: 10), I.orange)
        }
        func person(_ x: Double, _ y: Double) { oval(x, y, 4, 4, I.pencil, fill: 0xF2C9A0); dot(x - 2, y - 1); dot(x + 1, y - 1); line([(x, y + 4), (x, y + 13)], I.pencil); line([(x - 5, y + 8), (x + 5, y + 8)], I.pencil); line([(x, y + 13), (x - 4, y + 19)], I.pencil); line([(x, y + 13), (x + 4, y + 19)], I.pencil) }
        switch d.sketch {
        case .song:
            line([(8, 34), (14, 30), (20, 34), (26, 30), (32, 34), (38, 30)], I.sky); note(15, 24, I.purple); note(27, 18, I.pink); note(36, 26, I.blue)
            line([(13, 26), (11, 31)], I.purple); line([(17, 26), (19, 31)], I.purple) // it has legs. It's dancing.
        case .headphones:
            line(ring(24, 26, 13, 13, from: 0.5, to: 1), I.pencil, 2); oval(11, 28, 4, 6, I.pencil, fill: I.red); oval(37, 28, 4, 6, I.pencil, fill: I.red); note(24, 34, I.purple)
        case .sun:
            oval(24, 24, 8, 8, I.orange, fill: I.yellow)
            for k in 0..<8 { let q = Double(k) / 8 * 2 * .pi; line([(24 + cos(q) * 11, 24 + sin(q) * 11), (24 + cos(q) * 16, 24 + sin(q) * 16)], I.orange) }
            line([(18, 22), (23, 22)], I.pencil, 2); line([(25, 22), (30, 22)], I.pencil, 2); line([(23, 22), (25, 22)], I.pencil); smile(24, 26, 3)
        case .rain:
            oval(18, 16, 7, 5, I.grey, fill: 0xC9CCD6); oval(28, 15, 8, 6, I.grey, fill: 0xC9CCD6)
            for k in 0..<7 { let x = 11 + Double(k) * 4.5, y = 25 + Double(k % 3) * 4; line([(x, y), (x - 1.5, y + 4)], I.blue) }
            glim(24, 40, 0.45)
        case .snow:
            oval(24, 34, 9, 8, I.sky, fill: I.white); oval(24, 20, 6, 6, I.sky, fill: I.white); dot(22, 18); dot(26, 18); line([(24, 21), (29, 22)], I.orange, 2)
            line([(15, 31), (9, 26)], I.brown); line([(33, 31), (39, 26)], I.brown); dot(24, 31); dot(24, 35)
            for (x, y) in [(8.0, 10.0), (38, 8), (40, 18), (6, 20), (30, 6)] { dot(x, y, I.sky) }
        case .storm:
            oval(17, 13, 8, 5, I.grey, fill: 0x9A9EAD); oval(29, 12, 9, 6, I.grey, fill: 0x9A9EAD)
            line([(26, 17), (20, 28), (26, 28), (19, 41)], I.yellow, 2)
        case .fog:
            for k in 0..<6 { let y = 12 + Double(k) * 5; line([(8, y), (16, y - 1), (24, y + 1), (32, y - 1), (40, y)], k % 2 == 0 ? I.grey : 0xB4B7C2) }
        case .clouds:
            oval(15, 15, 7, 4, I.sky, fill: I.white); oval(33, 22, 8, 5, I.sky, fill: I.white); oval(19, 33, 6, 4, I.sky, fill: I.white)
            line([(30, 30), (30, 35), (36, 35)], I.grey) // the boot
        case .wind:
            for k in 0..<3 { let y = 14 + Double(k) * 9; line([(6, y), (18, y - 2), (28, y), (34, y - 3)] + ring(34, y - 6, 3, 3, from: 0.25, to: 1.1, steps: 6), I.sky) }
            line([(30, 38), (34, 34), (38, 37), (34, 41), (30, 38)], I.orange); line([(30, 38), (27, 41)], I.brown)
        case .hot:
            line(box(19, 10, 10, 20), I.pink); out.append(.fill(24, 20, 5, 10, I.pink)); line([(24, 30), (24, 40)], I.brown, 2)
            for (x, y) in [(20.0, 33.0), (28, 35), (22, 39)] { line([(x, y - 2), (x, y + 1)], I.pink); dot(x - 0.5, y + 1, I.pink) }
            oval(40, 9, 4, 4, I.orange, fill: I.yellow)
        case .cold:
            glim(22, 26, 1); line([(13, 31), (31, 31)], I.red, 2); line([(27, 31), (29, 39)], I.red, 2)
            for (x, y) in [(6.0, 8.0), (40, 10), (38, 22), (8, 40)] { dot(x, y, I.sky) }
        case .morning:
            line(box(15, 20, 14, 16), I.brown); out.append(.fill(22, 28, 7, 7, 0xC08A5C)); line(ring(31, 28, 3, 4, from: -0.25, to: 0.25, steps: 6), I.brown)
            for x in [18.0, 22, 26] { line([(x, 17), (x + 1, 13), (x, 9)], I.grey) }
        case .lunch:
            line([(8, 30), (24, 22), (40, 30)], I.brown); line([(8, 30), (40, 30)], I.brown); line([(9, 31), (39, 31)], I.green, 2); line([(9, 33), (39, 33)], I.red); line([(8, 35), (40, 35)], I.brown)
            out.append(.fill(24, 27, 13, 3, 0xE7B57D))
        case .moon:
            line(ring(24, 22, 11, 11, from: 0.2, to: 0.8) + ring(30, 22, 8, 10, from: 0.7, to: 0.3, steps: 10), I.yellow)
            out.append(.fill(18, 22, 5, 9, 0xFFF0A8)); star(38, 10, 3, I.yellow); star(36, 36, 2, I.yellow)
        case .stars:
            for (x, y, r) in [(10.0, 10.0, 3.0), (24, 8, 4), (38, 12, 3), (16, 22, 3), (32, 24, 4), (8, 34, 3), (22, 36, 3), (38, 38, 3), (28, 16, 2)] { star(x, y, r, I.yellow) }
        case .clock:
            let k = Calendar.current.dateComponents([.hour, .minute], from: d.date), hr = Double((k.hour ?? 12) % 12) + Double(k.minute ?? 0) / 60, mn = Double(k.minute ?? 0)
            oval(24, 25, 15, 15, I.pencil, fill: 0xFFF6DA)
            for t in 0..<12 { let q = Double(t) / 12 * 2 * .pi; dot(24 + sin(q) * 12 - 0.5, 25 - cos(q) * 12 - 0.5, t % 3 == 0 ? I.red : I.grey) }
            let hq = hr / 12 * 2 * .pi, mq = mn / 60 * 2 * .pi
            line([(24, 25), (24 + sin(hq) * 7, 25 - cos(hq) * 7)], I.pencil, 2); line([(24, 25), (24 + sin(mq) * 11, 25 - cos(mq) * 11)], I.blue)
        case .monday:
            oval(24, 25, 14, 13, I.blue, fill: 0xBFD3EE); line([(16, 18), (21, 20)], I.pencil); line([(27, 20), (32, 18)], I.pencil); dot(18, 22); dot(29, 22)
            line(ring(24, 34, 6, 4, from: 0.55, to: 0.95, steps: 6), I.pencil)
            out.append(.word("MON", 15, 40, I.blue))
        case .friday:
            line([(14, 22), (20, 8), (26, 22), (14, 22)], I.purple); out.append(.fill(20, 17, 4, 4, I.pink)); dot(19, 6, I.yellow)
            oval(35, 13, 5, 6, I.red, fill: I.red); line([(35, 19), (33, 26), (36, 33)], I.pencil)
            for (x, y, c) in [(10.0, 32.0, I.green), (20, 36, I.yellow), (28, 38, I.blue), (40, 34, I.pink), (14, 40, I.orange)] { dot(x, y, c) }
        case .leaf:
            line(ring(24, 24, 9, 15, from: 0.25, to: 1.25, steps: 18), I.brown); out.append(.fill(24, 24, 8, 14, I.orange)); line([(24, 10), (24, 42)], I.brown)
            for k in 0..<4 { let y = 16 + Double(k) * 6; line([(24, y), (18, y - 3)], I.brown); line([(24, y), (30, y - 3)], I.brown) }
        case .flower:
            line([(24, 26), (25, 42)], I.green, 2); line([(25, 36), (31, 32), (26, 34)], I.green)
            for k in 0..<5 { let q = Double(k) / 5 * 2 * .pi - .pi / 2; oval(24 + cos(q) * 6, 19 + sin(q) * 6, 3.5, 3.5, I.pink, fill: 0xF9B9CF) }
            oval(24, 19, 3, 3, I.orange, fill: I.yellow)
        case .tree:
            line([(24, 6), (12, 22), (18, 22), (8, 36), (40, 36), (30, 22), (36, 22), (24, 6)], I.green); out.append(.fill(24, 22, 9, 12, 0x7CC46A)); out.append(.fill(24, 31, 13, 4, 0x7CC46A))
            line(box(21, 36, 6, 5), I.brown); star(24, 6, 3.5, I.yellow)
            for (x, y, c) in [(18.0, 28.0, I.red), (28, 30, I.blue), (24, 18, I.red), (14, 33, I.yellow), (33, 33, I.pink)] { dot(x, y, c) }
            line(box(32, 38, 7, 5), I.red); line([(35.5, 38), (35.5, 43)], I.yellow) // a present. It's for you. It's a drawing of a present.
        case .pumpkin:
            oval(24, 28, 13, 10, I.orange, fill: I.orange); line([(24, 18), (25, 13)], I.green, 2)
            line([(17, 25), (19, 22), (21, 25), (17, 25)], I.pencil); line([(27, 25), (29, 22), (31, 25), (27, 25)], I.pencil); smile(24, 30, 5)
        case .heart:
            line([(24, 40), (11, 25)] + ring(17, 19, 7, 7, from: 0.38, to: 0.9, steps: 8) + ring(31, 19, 7, 7, from: 0.6, to: 1.12, steps: 8) + [(37, 25), (24, 40)], I.red)
            out.append(.fill(24, 25, 10, 10, I.pink))
        case .fireworks:
            for (x, y, c) in [(15.0, 16.0, I.red), (33, 14, I.blue), (25, 30, I.yellow)] { for k in 0..<8 { let q = Double(k) / 8 * 2 * .pi; line([(x + cos(q) * 3, y + sin(q) * 3), (x + cos(q) * 8, y + sin(q) * 8)], c) } }
            line([(25, 44), (25, 38)], I.grey); dot(10, 36, I.green); dot(40, 32, I.pink)
        case .calculator:
            line(box(13, 8, 22, 32), I.pencil); out.append(.fill(24, 24, 10, 15, 0xD6D6DE)); line(box(16, 11, 16, 7), I.pencil)
            out.append(.word("4", 26, 11, I.green))
            for row in 0..<3 { for col in 0..<3 { dot(17 + Double(col) * 5.5, 22 + Double(row) * 5.5, col == 2 && row == 2 ? I.orange : I.grey) } }
        case .capsLock:
            line(box(10, 10, 28, 28), I.pencil); out.append(.word("A", 22, 16, I.red)); line([(17, 30), (31, 30)], I.green, 2); dot(33, 13, I.green)
        case .typing:
            person(24, 8); line(box(8, 32, 32, 10), I.pencil)
            for k in 0..<3 { dot(13 + Double(k) * 9, 36, [I.red, I.blue, I.yellow][k]) }
            line([(10, 28), (8, 25)], I.grey); line([(38, 28), (40, 25)], I.grey)
        case .scroll:
            line([(12, 4), (36, 4)], I.brown, 2); line([(13, 4), (13, 46)], I.pencil); line([(35, 4), (35, 46)], I.pencil)
            for k in 0..<8 { line([(16, 9 + Double(k) * 4.5), (Double(26 + (k * 7) % 7), 9 + Double(k) * 4.5)], I.grey) }
            line([(24, 40), (24, 46)], I.blue); line([(21, 43), (24, 46), (27, 43)], I.blue)
        case .drive:
            line(box(16, 16, 16, 22), I.pencil); out.append(.fill(24, 27, 7, 10, I.blue)); line(box(19, 10, 10, 6), I.grey); dot(21, 12, I.grey); dot(25, 12, I.grey)
            dot(21, 24); dot(26, 24); smile(23.5, 28, 3) // Hello, drive.
        case .screens:
            line(box(6, 12, 17, 14), I.pencil); line(box(25, 12, 17, 14), I.pencil); line([(14, 26), (14, 31)], I.pencil); line([(33, 26), (33, 31)], I.pencil); line([(10, 31), (38, 31)], I.pencil)
            glim(13, 21, 0.35); glim(32, 21, 0.35)
        case .offline:
            for k in 0..<3 { let r = 6 + Double(k) * 5; line(ring(24, 34, r, r, from: 0.62, to: 0.88, steps: 6), I.blue, 2) }
            dot(23, 33, I.blue); line([(12, 12), (36, 40)], I.red, 2); line([(36, 12), (12, 40)], I.red, 2)
        case .battery:
            line(box(10, 18, 26, 14), I.pencil); line(box(36, 22, 3, 6), I.pencil); out.append(.fill(14, 25, 3, 6, I.red))
            line(box(8, 36, 32, 6), I.brown); line(ring(14, 36, 4, 2, from: 0.5, to: 1, steps: 6), I.white) // and a little bed
        case .windows:
            for (x, y) in [(6.0, 7.0), (12, 13), (18, 19), (24, 25)] { line(box(x, y, 16, 12), I.pencil); out.append(.fill(x + 8, y + 1.5, 8, 1.2, I.sky)) }
        case .snail:
            oval(28, 28, 9, 9, I.brown, fill: 0xE7A07A); line(ring(28, 28, 5, 5, from: 0, to: 0.9, steps: 10), I.brown); line(ring(28, 28, 2, 2, from: 0, to: 0.9, steps: 6), I.brown)
            line([(6, 38), (36, 38), (38, 36)], I.green); line([(6, 38), (8, 30), (12, 30), (13, 37)], I.green)
            line([(9, 30), (7, 24)], I.green); line([(11, 30), (12, 24)], I.green); dot(6, 23); dot(11, 23)
            for k in 0..<3 { line([(39, 22 + Double(k) * 5), (43, 22 + Double(k) * 5)], I.grey) } // very fast
        case .chicken:
            oval(24, 28, 11, 9, I.pencil, fill: I.white); oval(30, 17, 5, 5, I.pencil, fill: I.white); line([(35, 17), (39, 18), (35, 19)], I.orange); dot(31, 16)
            line([(28, 12), (29, 10), (31, 12), (32, 10)], I.red, 2); line([(21, 37), (20, 42)], I.orange); line([(27, 37), (28, 42)], I.orange)
            line([(25, 12), (35, 12), (33, 6), (27, 6), (25, 12)], I.blue) // a hat. She didn't ask for one.
        case .ghost:
            line(ring(24, 22, 10, 11, from: 0.5, to: 1, steps: 10) + [(34, 38), (31, 35), (28, 38), (24, 35), (20, 38), (17, 35), (14, 38), (14, 22)], I.grey)
            out.append(.fill(24, 26, 9, 10, 0xF4F4FA)); dot(20, 21); dot(27, 21); oval(24, 28, 1.6, 2, I.pencil)
        case .kitty:
            oval(24, 30, 11, 9, I.orange, fill: 0xF6B26B); line([(15, 25), (16, 13), (21, 21)], I.orange); line([(27, 21), (32, 13), (33, 25)], I.orange)
            dot(19, 27); dot(28, 27); line([(22, 31), (24, 32), (26, 31)], I.pencil); line([(14, 30), (8, 29)], I.pencil); line([(34, 30), (40, 29)], I.pencil)
        case .you:
            person(18, 10); line(box(26, 20, 16, 12), I.pencil); out.append(.fill(34, 26, 7, 5, I.sky)); line([(34, 32), (34, 36)], I.pencil); line([(28, 36), (40, 36)], I.pencil)
            glim(36, 42, 0.3)
        case .me:
            glim(22, 28, 1.4); star(8, 10, 2, I.yellow); star(40, 38, 2, I.yellow)
        }
        return out
    }
}
