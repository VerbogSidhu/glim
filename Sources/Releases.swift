import Foundation

// Jane Remover and brakence, by the calendar. When each record came out, so Glim can mark the day it turns another year
// older, and which era a song belongs to, so he can wear a little something for it while it plays. The props are his own
// (a map pin, a stalk of grass, a sword on fire, a pinned heart, a studded collar, a thermometer, a bone clip), drawn on
// top of him like a hat. His body and colours never change. Dates were checked against Wikipedia, The Fader, Stereogum and
// the artists' pages; anything only one shaky source agreed on (FifthEnigma, fwb) is left out.
// Foundation only, so the rule checks can run it.

/// An album's look, worn while its songs play.
enum Era: String, CaseIterable {
    case frailty, census, revengeseekerz, heart, punk2, hypochondriac, marrow

    var fan: SongTalk.Fan { switch self { case .frailty, .census, .revengeseekerz, .heart: .jane; case .punk2, .hypochondriac, .marrow: .brakence } }
    var album: String {
        switch self {
        case .frailty: "Frailty"; case .census: "Census Designated"; case .revengeseekerz: "Revengeseekerz"; case .heart: "the Heart EP"
        case .punk2: "punk2"; case .hypochondriac: "hypochondriac"; case .marrow: "marroW"
        }
    }
    /// What he wears, and why.
    var prop: String {
        switch self {
        case .frailty: "a little map pin over his head (the cover's a grainy Street View grab of a house)"
        case .census: "a stalk of field grass behind his ear (the cover's a field and an old house at dusk)"
        case .revengeseekerz: "a tiny katana on his back, tip on fire (the cover's a burning katana)"
        case .heart: "a pinned ♡ (the EP's whole title)"
        case .punk2: "a studded collar (punk, 2)"
        case .hypochondriac: "a thermometer in his mouth (he feels fine, he thinks)"
        case .marrow: "a little bone clip (marrow lives in bones)"
        }
    }
    /// The hat slot the prop takes. Whatever he's wearing there comes off while it's on. Nil: it fits with anything.
    var slot: Hat.Slot? {
        switch self {
        case .frailty: .head; case .census, .heart, .marrow: .clip; case .revengeseekerz, .punk2: .neck; case .hypochondriac: nil
        }
    }
    /// What he says as he puts it on.
    var donning: [String] {
        switch self {
        case .frailty: ["*pops a little map pin on his head* Frailty. You are here.", "Frailty. *pin on* Now I'm a landmark. Grainy, though."]
        case .census: ["*tucks a stalk of grass behind his ear* Census Designated. Big field. Small lantern.", "Census Designated. *grass behind ear* I'm standing in a field now. Facing away. Moody."]
        case .revengeseekerz: ["*straps on a tiny sword* Revengeseekerz. It's on fire. That's normal for this album.", "Revengeseekerz. *sword on* Don't worry. It's a very small fire."]
        case .heart: ["*pins on a little heart* For the Heart EP.", "The Heart EP. *pins a ♡ on* There. Now I've got two."]
        case .punk2: ["*puts on a studded collar* punk2. I'm very punk now. Don't touch the spikes.", "punk2. *collar on* Rebellious. I stayed up past ten once."]
        case .hypochondriac: ["*pops a thermometer in* Mmf. hypochondriac. I'm fine. Probably.", "hypochondriac. *thermometer in* Thirty-seven degrees. I think. Mmf."]
        case .marrow: ["*clips a little bone on* marroW. It's a bone. For the marrow. I thought about it.", "marroW. *bone clip on* Very new. Very bony."]
        }
    }

    /// Which era a song's from: by its album first, then, for a single that came out on its own, by the song.
    static func of(artist: String, album: String, song: String) -> Era? {
        guard let fan = SongTalk.fan(artist) else { return nil }
        let a = SongTalk.plain(album), s = SongTalk.plain(song)
        if !a.isEmpty {
            let byAlbum: [(String, Era)] = fan == .jane ? [("revengeseekerz", .revengeseekerz), ("census designated", .census), ("frailty", .frailty)] : [("hypochondriac", .hypochondriac), ("punk2", .punk2), ("marrow", .marrow)]
            if let e = byAlbum.first(where: { a.contains($0.0) })?.1 { return e }
            if fan == .jane, ["♡", "heart", "heart ep"].contains(a) { return .heart }
        }
        return (fan == .jane ? janeSingles : brakenceSingles)[s]
    }
    private static let janeSingles: [String: Era] = [
        "how to lie": .frailty, "pretender": .frailty, "search party": .frailty,
        "royal blue walls": .census, "cage girl": .census, "cage girl / camgirl": .census, "cage girl/camgirl": .census, "contingency song": .census, "lips": .census, "census designated": .census,
        "flash in the pan": .heart, "magic i want u": .heart, "how to teleport": .heart,
        "jrjrjr": .revengeseekerz, "dancing with your eyes closed": .revengeseekerz,
    ]
    private static let brakenceSingles: [String: Era] = [
        "argyle": .hypochondriac, "cbd": .hypochondriac, "venus fly trap": .hypochondriac, "caffeine": .hypochondriac, "bugging!": .hypochondriac, "bugging": .hypochondriac,
        "rosier": .punk2, "rosier/punk2": .punk2, "rosier / punk2": .punk2, "fuckboy": .punk2, "fckboy": .punk2, "f*ckboy": .punk2, "dropout": .punk2, "sauceintherough": .punk2, "fwb": .punk2,
        "ready or not": .marrow, "crystallized": .marrow, "death roll": .marrow,
    ]

    /// What he actually wears: his own outfit, minus anything in the prop's slot, and a party hat on top on a release's birthday.
    static func outfit(_ worn: [Hat], era: Era?, party: Bool) -> (wear: [Hat], prop: Era?) {
        var w = worn, prop = era
        if party { w.removeAll { $0.slot == .head }; w.append(.party); if prop?.slot == .head { prop = nil } }
        if let s = prop?.slot { w.removeAll { $0.slot == s } }
        return (Hat.dressed(w), prop)
    }
}

/// When the records came out.
enum Releases {
    enum Kind: String { case album, ep, single }
    struct Release: Equatable {
        let fan: SongTalk.Fan, title: String, kind: Kind, year: Int, month: Int, day: Int, era: Era?
        /// Something true about it, for the day it turns a year older.
        var fact: String? = nil
        var artist: String { fan == .jane ? "Jane Remover" : "brakence" }
        /// How it's named out loud. Singles that share a name with their album say so.
        var called: String { kind == .single && title == "Census Designated" ? "the Census Designated single" : kind == .ep && title == "♡" ? "the Heart EP" : title }
        /// The same, at the start of a sentence. Lower-case titles like punk2 stay lower case; that's how they're spelt.
        var Called: String { called.hasPrefix("the ") ? "T" + called.dropFirst() : called }
    }

    static let all: [Release] = [
        // Jane Remover
        .init(fan: .jane, title: "Frailty", kind: .album, year: 2021, month: 11, day: 12, era: .frailty, fact: "Back when the front said dltzk."),
        .init(fan: .jane, title: "Royal Blue Walls", kind: .single, year: 2022, month: 6, day: 27, era: .census, fact: "Same day dltzk became Jane Remover."),
        .init(fan: .jane, title: "Cage Girl", kind: .single, year: 2022, month: 6, day: 27, era: .census),
        .init(fan: .jane, title: "Contingency Song", kind: .single, year: 2022, month: 11, day: 16, era: .census, fact: "No drums. Still none. I checked."),
        .init(fan: .jane, title: "Lips", kind: .single, year: 2023, month: 8, day: 23, era: .census, fact: "The first one from Census Designated."),
        .init(fan: .jane, title: "Census Designated", kind: .single, year: 2023, month: 9, day: 20, era: .census, fact: "Jane's first ever music video. Filmed on a road trip."),
        .init(fan: .jane, title: "Census Designated", kind: .album, year: 2023, month: 10, day: 20, era: .census, fact: "Dusk to dawn. And now a birthday."),
        .init(fan: .jane, title: "Flash in the Pan", kind: .single, year: 2024, month: 7, day: 31, era: .heart, fact: "Those guitars are Holding a Leech. Still."),
        .init(fan: .jane, title: "Magic I Want U", kind: .single, year: 2024, month: 9, day: 4, era: .heart, fact: "How to Teleport came out with it. I'm still learning."),
        .init(fan: .jane, title: "Dancing with Your Eyes Closed", kind: .single, year: 2025, month: 2, day: 26, era: .revengeseekerz),
        .init(fan: .jane, title: "Revengeseekerz", kind: .album, year: 2025, month: 4, day: 4, era: .revengeseekerz, fact: "No warning. It just appeared. Like me."),
        .init(fan: .jane, title: "♡", kind: .ep, year: 2025, month: 12, day: 5, era: .heart, fact: "Six songs. Out of nowhere."),
        // brakence
        .init(fan: .brakence, title: "Hypnagogia", kind: .ep, year: 2018, month: 4, day: 27, era: nil, fact: "Way back. Before punk2, even."),
        .init(fan: .brakence, title: "Bhavana", kind: .ep, year: 2019, month: 8, day: 7, era: nil),
        .init(fan: .brakence, title: "punk2", kind: .album, year: 2020, month: 3, day: 26, era: .punk2, fact: "Still over before my snack is."),
        .init(fan: .brakence, title: "Argyle", kind: .single, year: 2021, month: 10, day: 8, era: .hypochondriac, fact: "Where hypochondriac started."),
        .init(fan: .brakence, title: "CBD", kind: .single, year: 2022, month: 1, day: 21, era: .hypochondriac),
        .init(fan: .brakence, title: "Venus Fly Trap", kind: .single, year: 2022, month: 7, day: 8, era: .hypochondriac, fact: "Plants that bite. Still rude."),
        .init(fan: .brakence, title: "Caffeine", kind: .single, year: 2022, month: 9, day: 9, era: .hypochondriac, fact: "The video came out the same day."),
        .init(fan: .brakence, title: "Bugging!", kind: .single, year: 2022, month: 11, day: 18, era: .hypochondriac),
        .init(fan: .brakence, title: "hypochondriac", kind: .album, year: 2022, month: 12, day: 2, era: .hypochondriac, fact: "I feel fine. Thanks for asking."),
        .init(fan: .brakence, title: "ready or noT", kind: .single, year: 2026, month: 9, day: 25, era: .marrow, fact: "The one with the puppets."),
        .init(fan: .brakence, title: "crystallized", kind: .single, year: 2026, month: 10, day: 2, era: .marrow),
        .init(fan: .brakence, title: "death rolL", kind: .single, year: 2026, month: 10, day: 2, era: .marrow),
        .init(fan: .brakence, title: "marroW", kind: .album, year: 2026, month: 10, day: 23, era: .marrow, fact: "Eighteen songs. I've counted them again."),
    ]

    /// Releases turning a whole number of years old on this date. Not the day they came out.
    static func on(_ date: Date, cal: Calendar = .current) -> [Release] {
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return all.filter { $0.month == c.month && $0.day == c.day && $0.year < c.year ?? 0 }
    }
    static func age(_ r: Release, on date: Date, cal: Calendar = .current) -> Int { cal.component(.year, from: date) - r.year }

    /// The next few birthdays after today (today's not counted), soonest first, with how many days away.
    static func upcoming(after date: Date, count: Int = 5, cal: Calendar = .current) -> [(release: Release, date: Date, days: Int)] {
        let today = cal.startOfDay(for: date), y = cal.component(.year, from: date)
        var out: [(Release, Date, Int)] = []
        for r in all {
            for yy in [y, y + 1] where yy > r.year {
                guard let d = cal.date(from: DateComponents(year: yy, month: r.month, day: r.day)), d > today else { continue }
                out.append((r, d, cal.dateComponents([.day], from: today, to: d).day ?? 0)); break
            }
        }
        return Array(out.sorted { $0.2 != $1.2 ? $0.2 < $1.2 : $0.0.title < $1.0.title }.prefix(count)).map { (release: $0.0, date: $0.1, days: $0.2) }
    }

    /// The era of an album or EP whose birthday it is: he wears that all day.
    static func era(on date: Date, cal: Calendar = .current) -> Era? { on(date, cal: cal).first { $0.kind != .single }?.era }

    /// The release a song is, if today's its birthday: the album it's on, or the single itself.
    static func birthday(artist: String, album: String, song: String, on date: Date, cal: Calendar = .current) -> Release? {
        guard let fan = SongTalk.fan(artist) else { return nil }
        let a = SongTalk.plain(album), s = SongTalk.plain(song)
        return on(date, cal: cal).first { r in
            guard r.fan == fan else { return false }
            let t = r.title == "♡" ? "heart" : SongTalk.plain(r.title)
            return r.kind == .single ? s == t : a == t || (r.title == "♡" && a == "♡")
        }
    }

    static func years(_ n: Int) -> String {
        let w = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"]
        return (n < w.count ? w[n] : "\(n)") + (n == 1 ? " year" : " years")
    }

    /// What he says on the day. One release, or a few that share it.
    static func remarks(_ rs: [Release], on date: Date, cal: Calendar = .current) -> [String] {
        guard let r = rs.first else { return [] }
        let n = age(r, on: date, cal: cal), y = years(n), old = y.replacingOccurrences(of: n == 1 ? " year" : " years", with: "")
        if rs.count > 1 {
            let names = rs.map(\.called).joined(separator: " and ")
            return ["Two birthdays today. \(names). Both \(old). Twins.", "\(names) came out on the same day. \(y) ago today. I'm wishing them both happy birthday. Separately."]
        }
        let what = r.kind == .single && !r.called.hasPrefix("the ") ? "\(r.called) the single" : r.kind == .ep && r.title != "♡" ? "The \(r.title) EP" : r.Called
        var l = ["\(r.Called) came out \(y) ago today. I've marked it on my calendar. I don't have a calendar.",
                 "It's \(r.called)'s birthday. It's \(old) today. *puts on a tiny party hat*",
                 "On this day in \(r.year), \(r.artist) put out \(r.called). \(y) ago. I counted.",
                 "\(what) turns \(old) today. I'd bake a cake. I'm paper."]
        if let f = r.fact { l = l.map { "\($0) \(f)" } }
        return l
    }
    /// What he says if you play one on its birthday.
    static func onItsBirthday(_ r: Release) -> [String] {
        ["\(r.Called), on its birthday. Good timing.", "You put this on on its birthday. On purpose? I'm saying on purpose.", "Birthday song! For \(r.called). *tiny confetti*"]
    }
    /// For his menu: "23 Oct · marroW turns one".
    static func menuLine(_ r: Release, date: Date, days: Int, cal: Calendar = .current) -> String {
        let f = DateFormatter(); f.calendar = cal; f.timeZone = cal.timeZone; f.dateFormat = "d MMM"
        let n = cal.component(.year, from: date) - r.year, when = days == 1 ? "tomorrow" : "in \(days) days"
        return "\(f.string(from: date)) · \(r.Called) turns \(years(n).replacingOccurrences(of: n == 1 ? " year" : " years", with: "")) (\(when))"
    }
}

/// Drawing the props. Called by GlimArt after his hats, with the same measurements, so they sit on him like one.
enum EraArt {
    static func draw(_ c: PixelCanvas, _ e: Era, cx: Double, top: Double, headY: Double, hx: Double, hy: Double, neckY: Double, bodyY: Double, t: Double, look: Double = 0) {
        let ink: RGB = 0x1B1533, x = Int(cx), y = Int(top)
        switch e {
        case .frailty: // a map pin hovering over his head, a bit JPEG round the edges
            let bob = sin(t * 2) * 1.2, py = top - 11 + bob
            c.ellipse(cx + 1, py, 5, 5, ink); c.poly([(cx - 3, py + 2), (cx + 1, py + 10), (cx + 5, py + 2)], ink)
            c.ellipse(cx + 1, py, 4, 4, 0xD9443B); c.poly([(cx - 2, py + 2), (cx + 1, py + 8), (cx + 4, py + 2)], 0xD9443B)
            for (dx, dy) in [(-3, -2), (2, 1), (-1, 3), (3, -3)] { c.rect(x + 1 + dx, Int(py) + dy, 2, 1, 0xB8372F) }
            c.ellipse(cx + 1, py - 0.5, 1.6, 1.6, 0xFFF4EC); c.set(x - 1, Int(py) - 3, 0xFF8C82)
            c.ellipse(cx + 1, top + 1, 3, 1, ink, 0.25) // its shadow on his head
        case .census: // a stalk of field grass tucked behind his ear
            let bx = cx + hx * 0.55, by = top + 3, sway = sin(t * 1.3) * 0.8
            c.line(bx, by + 2, bx + 5 + sway, by - 11, ink, width: 3); c.line(bx, by + 2, bx + 5 + sway, by - 11, 0xE8C46A)
            for k in 0..<4 { let q = Double(k), sx = bx + 3.2 + sway * 0.8 + q * 0.6, sy = by - 5 - q * 2.2
                c.ellipse(sx - 1.4, sy, 1.6, 1.1, ink); c.ellipse(sx + 1.6, sy - 0.6, 1.6, 1.1, ink); c.rect(Int(sx - 2), Int(sy), 2, 1, 0xF6DE8E); c.rect(Int(sx + 1), Int(sy - 0.6), 2, 1, 0xF6DE8E) }
            c.ellipse(bx + 5.6 + sway, by - 12, 1.4, 1.8, ink); c.set(Int(bx + 5.6 + sway), Int(by - 12), 0xF2DC9A)
            c.line(bx - 3, by + 2, bx - 1, by - 5, ink, width: 3); c.line(bx - 3, by + 2, bx - 1, by - 5, 0x9CC266) // a blade of green with it
        case .revengeseekerz: // a katana slung across his back, the tip burning
            let l = PixelCanvas(c.w, c.h), a = (cx + hx + 5, top - 5), b = (cx - hx - 9, bodyY + 9)
            l.line(a.0, a.1, b.0, b.1, ink, width: 4); l.line(a.0, a.1, b.0, b.1, 0xD7DCE6, width: 2)
            l.line(a.0 - 1, a.1, b.0 - 1, b.1 + 1, 0xFFFFFF)
            let gx = a.0 - (a.0 - b.0) * 0.17, gy = a.1 + (b.1 - a.1) * 0.17
            l.line(a.0 + 1, a.1 - 2, gx, gy, ink, width: 5); l.line(a.0 + 1, a.1 - 2, gx, gy, 0x2A2440, width: 3)
            for k in 1...3 { let q = Double(k) / 4; l.set(Int(a.0 + 1 + (gx - a.0 - 1) * q), Int(a.1 - 2 + (gy - a.1 + 2) * q), 0xD8303F) }
            l.ellipse(gx, gy, 3, 2, ink); l.ellipse(gx, gy, 2, 1.2, 0xE9B44C)
            let f = sin(t * 11) * 1.2, fx = b.0 + 1, fy = b.1 - 1
            l.poly([(fx - 3, fy + 2), (fx - 1 + f, fy - 7), (fx + 1, fy - 2), (fx + 3, fy - 5 - f), (fx + 4, fy + 2)], 0xF2703D)
            l.poly([(fx - 1, fy + 2), (fx + f * 0.5, fy - 3), (fx + 2, fy + 2)], 0xFFCB5E)
            for i in 0..<c.px.count where c.px[i] >> 24 == 0 && l.px[i] >> 24 > 0 { c.px[i] = l.px[i] } // behind him
        case .heart: // a ♡ pinned on, hollow, like the title
            let hxp = Int(cx + hx * 0.55) - 4, hyp = y - 2
            let rows = [" ## ## ", "#######", "#######", " ##### ", "  ###  ", "   #   "], inner = ["       ", " #. .# ", " #...# ", "  #.#  ", "   #   ", "       "]
            for (j, row) in rows.enumerated() { for (i, ch) in row.enumerated() where ch == "#" { for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] { c.set(hxp + i + dx, hyp + j + dy, ink) } } }
            for (j, row) in rows.enumerated() { for (i, ch) in row.enumerated() where ch == "#" { c.set(hxp + i, hyp + j, 0xF2527D) } }
            for (j, row) in inner.enumerated() { for (i, ch) in row.enumerated() where ch == "." { c.set(hxp + i, hyp + j, 0xFFF4F7) } }
            c.set(hxp + 1, hyp + 1, 0xFF9DB8)
        case .punk2: // a studded collar
            let sy = Int(neckY) + 2, w = Int(hx * 0.72)
            c.rect(x - w - 1, sy - 2, w * 2 + 3, 5, ink); c.rect(x - w, sy - 1, w * 2 + 1, 3, 0x2E2B3A)
            for k in stride(from: -w + 2, through: w - 1, by: 4) { c.set(x + k, sy - 1, 0xF4F6FB); c.set(x + k, sy, 0xB9BECC); c.set(x + k, sy + 2, 0xB9BECC); c.set(x + k, sy + 3, ink) }
            c.rect(x + 2, sy + 2, 1, 3, 0xC8CCD8); c.rect(x + 2, sy + 5, 3, 1, 0xC8CCD8); c.rect(x + 4, sy + 3, 1, 2, 0xC8CCD8) // and a safety pin
        case .hypochondriac: // a thermometer sticking out of his mouth
            let mx = cx + 2 + look * 0.84, my = headY + 1.5 + 5
            c.line(mx + 1, my, mx + 10, my - 3, ink, width: 3); c.line(mx + 1, my, mx + 10, my - 3, 0xEEF2F8)
            c.line(mx + 3, my - 0.6, mx + 7, my - 2, 0xD8303F); c.ellipse(mx + 10, my - 3, 1.3, 1.3, 0x9AA3B8)
        case .marrow: // a little bone clip
            let bx = cx + hx * 0.5, by = top + 2
            for (dx, dy) in [(-4.0, -1.0), (-4, 2), (4, -2), (4, 1)] { c.ellipse(bx + dx, by + dy, 2.2, 2.2, ink) }
            c.line(bx - 4, by + 0.5, bx + 4, by - 0.5, ink, width: 4)
            for (dx, dy) in [(-4.0, -1.0), (-4, 2), (4, -2), (4, 1)] { c.ellipse(bx + dx, by + dy, 1.4, 1.4, 0xF4EEDC) }
            c.line(bx - 4, by + 0.5, bx + 4, by - 0.5, 0xF4EEDC, width: 2); c.set(Int(bx) - 1, Int(by) - 1, 0xFFFFFF); c.set(Int(bx) + 2, Int(by) + 1, 0xD6CBB0)
        }
    }
}
