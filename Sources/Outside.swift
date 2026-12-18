import Foundation

/// What the sky is doing where you live.
enum Sky: String { case clear, cloudy, fog, drizzle, rain, snow, storm }

/// One look out of the window: the sky, the temperature in °C, whether the sun's up, and the wind in km/h.
struct Outside: Equatable {
    var sky: Sky, temp: Double, day: Bool, wind: Double, at = Date()
    var cold: Bool { temp <= 3 }
    var hot: Bool { temp >= 29 }
    var windy: Bool { wind >= 32 }
    var wet: Bool { [.drizzle, .rain, .storm].contains(sky) }
    /// The lantern window's version of it. Clear summer nights still get fireflies.
    func scene(hour: Int, summer: Bool) -> Weather {
        switch sky { case .clear: hour >= 20 && summer ? .fireflies : .clear; case .cloudy: .cloudy; case .fog: .fog; case .drizzle, .rain: .rain; case .snow: .snow; case .storm: .storm }
    }
}

/// Asks Open-Meteo (free, no account, no key) about the weather, about every 20 minutes.
/// It needs a town: by default the city in your Mac's time zone, so nothing about you is looked up.
/// Finding the town sends its name; the forecast sends its rough position. Turn it off or pick a town in his menu.
enum Weatherman {
    nonisolated(unsafe) static var now: Outside?
    /// The latest look, if weather is on and it isn't stale.
    static var fresh: Outside? { guard on, let n = now, Date().timeIntervalSince(n.at) < 7200 else { return nil }; return n }
    static var on: Bool { get { UserDefaults.standard.object(forKey: "weatherOn") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "weatherOn"); if !newValue { now = nil } } }
    static var town: String {
        get { (UserDefaults.standard.string(forKey: "weatherTown") ?? guessTown()).trimmingCharacters(in: .whitespacesAndNewlines) }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "weatherTown"); now = nil }
    }
    /// "Europe/London" is London. "UTC" is nowhere in particular.
    static func guessTown(_ id: String = TimeZone.current.identifier) -> String { id.contains("/") ? String(id.split(separator: "/").last!).replacingOccurrences(of: "_", with: " ") : "" }
    /// South of the equator the seasons flip.
    static var south: Bool { (UserDefaults.standard.object(forKey: "weatherLat") as? Double).map { $0 < 0 } ?? southern(TimeZone.current.identifier) }
    static func southern(_ id: String) -> Bool { ["Australia/", "Antarctica/", "Pacific/Auckland", "Pacific/Chatham", "Pacific/Fiji", "Pacific/Tongatapu", "America/Argentina", "America/Sao_Paulo", "America/Santiago", "America/Montevideo", "America/Asuncion", "America/La_Paz", "America/Lima", "Africa/Johannesburg", "Africa/Maputo", "Africa/Harare", "Africa/Windhoek", "Africa/Lusaka", "Indian/Mauritius", "Indian/Reunion"].contains { id.hasPrefix($0) } }
    /// Fahrenheit where people use it.
    static func degrees(_ c: Double, us: Bool = Locale.current.measurementSystem == .us) -> String { "\(Int((us ? c * 9 / 5 + 32 : c).rounded()))°" }

    /// WMO weather codes, folded into the few skies he cares about.
    static func sky(code c: Int) -> Sky {
        switch c { case 0, 1: .clear; case 2, 3: .cloudy; case 45, 48: .fog; case 51...57: .drizzle; case 61...67, 80...82: .rain; case 71...77, 85, 86: .snow; case 95...99: .storm; default: .cloudy }
    }
    private static func num(_ v: Any?) -> Double? { (v as? NSNumber)?.doubleValue }
    static func parse(_ d: Data, at: Date = Date()) -> Outside? {
        guard let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], let c = j["current"] as? [String: Any], let code = num(c["weather_code"]), let t = num(c["temperature_2m"]) else { return nil }
        return Outside(sky: sky(code: Int(code)), temp: t, day: num(c["is_day"]).map { $0 != 0 } ?? true, wind: num(c["wind_speed_10m"]) ?? 0, at: at)
    }
    static func parsePlace(_ d: Data) -> (lat: Double, lon: Double)? {
        guard let j = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any], let r = (j["results"] as? [[String: Any]])?.first, let la = num(r["latitude"]), let lo = num(r["longitude"]) else { return nil }
        return (la, lo)
    }
    static func fetch() async -> Outside? {
        let ud = UserDefaults.standard, name = town
        guard on, !name.isEmpty else { return nil }
        if ud.string(forKey: "weatherFound") != name || ud.object(forKey: "weatherLat") == nil {
            var q = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!; q.queryItems = [.init(name: "name", value: name), .init(name: "count", value: "1"), .init(name: "format", value: "json")]
            guard let u = q.url, let (d, r) = try? await URLSession.shared.data(from: u), (r as? HTTPURLResponse)?.statusCode == 200, let p = parsePlace(d) else { return nil }
            ud.set(p.lat, forKey: "weatherLat"); ud.set(p.lon, forKey: "weatherLon"); ud.set(name, forKey: "weatherFound")
        }
        let la = ud.double(forKey: "weatherLat"), lo = ud.double(forKey: "weatherLon")
        guard let u = URL(string: String(format: "https://api.open-meteo.com/v1/forecast?latitude=%.2f&longitude=%.2f&current=temperature_2m,weather_code,is_day,wind_speed_10m", la, lo)),
              let (d, r) = try? await URLSession.shared.data(from: u), (r as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return parse(d)
    }
    /// "4° and raining", for the menu and his morning report.
    static func report(_ o: Outside) -> String {
        let word = switch o.sky { case .clear: o.day ? "sunny" : "clear"; case .cloudy: "cloudy"; case .fog: "foggy"; case .drizzle: "drizzly"; case .rain: "raining"; case .snow: "snowing"; case .storm: "stormy" }
        return "\(degrees(o.temp)) and \(word)"
    }
    /// Things to say about it.
    static func lines(_ o: Outside) -> [String] {
        var l: [String]
        switch o.sky {
        case .clear: l = o.day ? ["It's sunny out! Go touch some grass for me :3", "Nice day out there. I can tell. Lantern senses."] : ["Clear sky tonight. Good for stars.", "No clouds tonight. The moon can see us :3"]
        case .cloudy: l = ["Grey out there. Good thing I glow.", "Cloudy day. Cosy day."]
        case .fog: l = ["It's foggy out! I'd be the only light in it.", "Fog! Spooky. I love it."]
        case .drizzle: l = ["A little drizzle outside. Pitter patter :3", "It's spitting outside. Just a bit."]
        case .rain: l = ["It's raining! Perfect for staying in with me.", "Rain on the window... *sleepy blink*", "Rainy day. Blanket? Blanket."]
        case .snow: l = ["It's SNOWING out there! For real!", "Real snow outside! Can we go look? Please? :3"]
        case .storm: l = ["There's a storm out there. I'm not scared. You're scared.", "Thunder! *hides behind your Dock*"]
        }
        if o.cold { l += ["\(degrees(o.temp)) outside. My tail's a hand warmer if you need one.", "Brrr. It's cold out. Wear a scarf! I would."] }
        if o.hot { l += ["\(degrees(o.temp)) out there?! I'm melting. Lanterns aren't built for this.", "Too hot. I'm turning my glow down to save us both."] }
        if o.windy { l += ["So windy out! Perfect kite weather.", "That wind would blow me right away. Hold on to me."] }
        return l
    }
}

enum Season: String { case spring, summer, autumn, winter }

/// Special days. Fixed ones, Easter (worked out), and a few nerdy ones.
enum Day: String, CaseIterable { case newYear, valentine, leapDay, piDay, stPatrick, aprilFools, easter, mayFourth, longestDay, longestNight, halloween, christmasEve, christmas, newYearsEve, friday13 }

/// The calendar, as a lantern sees it.
enum Days {
    static func season(_ d: Date, south: Bool = Weatherman.south) -> Season {
        let m = Calendar.current.component(.month, from: d), n = [12, 1, 2].contains(m) ? 0 : (3...5).contains(m) ? 1 : (6...8).contains(m) ? 2 : 3
        return [Season.winter, .spring, .summer, .autumn][(n + (south ? 2 : 0)) % 4]
    }
    /// Easter Sunday (Gregorian), by the anonymous algorithm.
    static func easter(_ y: Int) -> (month: Int, day: Int) {
        let a = y % 19, b = y / 100, c = y % 100, d = b / 4, e = b % 4, f = (b + 8) / 25, g = (b - f + 1) / 3, h = (19 * a + b - d - g + 15) % 30
        let i = c / 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = (a + 11 * h + 22 * l) / 451, n = h + l - 7 * m + 114
        return (n / 31, n % 31 + 1)
    }
    static func holiday(_ d: Date, south: Bool = Weatherman.south) -> Day? {
        let c = Calendar.current.dateComponents([.year, .month, .day, .weekday], from: d), m = c.month!, day = c.day!, e = easter(c.year!)
        switch (m, day) {
        case (1, 1): return .newYear
        case (2, 14): return .valentine
        case (2, 29): return .leapDay
        case (3, 14): return .piDay
        case (3, 17): return .stPatrick
        case (4, 1): return .aprilFools
        case (e.month, e.day): return .easter
        case (5, 4): return .mayFourth
        case (6, 21): return south ? .longestNight : .longestDay
        case (10, 31): return .halloween
        case (12, 21): return south ? .longestDay : .longestNight
        case (12, 24): return .christmasEve
        case (12, 25): return .christmas
        case (12, 31): return .newYearsEve
        default: return day == 13 && c.weekday == 6 ? .friday13 : nil
        }
    }
    /// What he shouts when he first notices the day.
    static func greeting(_ h: Day) -> String {
        switch h {
        case .newYear: "Happy new year!! I stayed up. Mostly. :3"
        case .valentine: "Happy Valentine's! I made you a card. It's me. I'm the card :3"
        case .leapDay: "Bonus day!! February 29th only happens every four years. Let's do something weird."
        case .piDay: "Happy Pi Day! 3.14159... I ate the rest."
        case .stPatrick: "Happy St Patrick's Day! I'm glowing green on the inside."
        case .aprilFools: "Your Mac is upside down! ...April fools :3"
        case .easter: "Happy Easter! I hid an egg somewhere. It's me. I used to be an egg."
        case .mayFourth: "May the Fourth be with you. *lightsaber noises with tail*"
        case .longestDay: "Longest day of the year! Maximum sun. I'll try to keep up."
        case .longestNight: "Longest night of the year. My time to shine :3"
        case .halloween: "Happy Halloween!! Trick or treat? I'll take both."
        case .christmasEve: "It's Christmas Eve! I can't sleep. Can you hear sleigh bells?"
        case .christmas: "Merry Christmas!! I'm so full of glow I might pop :3"
        case .newYearsEve: "Last day of the year! Let's stay up for midnight. I'll try. I'll really try."
        case .friday13: "Friday the 13th... I'm keeping my light on all day. Just in case."
        }
    }
    /// The moon's age: 0 is new, 0.5 is full. Good to about half a day, which is plenty for howling.
    static func moon(_ d: Date) -> Double {
        let p = ((d.timeIntervalSince1970 - 947_182_440) / (29.530588853 * 86400)).truncatingRemainder(dividingBy: 1)
        return p < 0 ? p + 1 : p
    }
    /// His age in years, on the anniversary of hatching.
    static func birthday(_ born: Date, _ d: Date) -> Int? {
        let cal = Calendar.current, a = cal.dateComponents([.month, .day], from: born), b = cal.dateComponents([.month, .day], from: d), years = cal.dateComponents([.year], from: born, to: d).year ?? 0
        return years >= 1 && a.month == b.month && a.day == b.day ? years : nil
    }
    /// Days together, on round numbers.
    static func together(_ born: Date, _ d: Date) -> Int? {
        let n = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: born), to: Calendar.current.startOfDay(for: d)).day ?? 0
        return [50, 100, 200, 365, 500, 1000, 1500, 2000].contains(n) ? n : nil
    }
    /// Things he might say about today: the holiday, the season, the moon, the day of the week.
    static func lines(_ d: Date, born: Date? = nil, south: Bool = Weatherman.south) -> [String] {
        let c = Calendar.current, h = c.component(.hour, from: d), wd = c.component(.weekday, from: d)
        var l: [String] = []
        if let born, let n = birthday(born, d) { l += ["It's my birthday! I'm \(n)! Did you get me a snack? :3", "Birthday glow! \(n) whole year\(n == 1 ? "" : "s") of me."] }
        if let born, let n = together(born, d) { l.append("We've been together \(n) days today. That's a lot of days :3") }
        if let x = holiday(d, south: south) {
            l.append(greeting(x))
            switch x {
            case .valentine: l += ["You're my favourite human. Obviously.", "Roses are red, my light is yellow, you're pretty great, for a big fellow."]
            case .halloween: l += ["I'm dressed as a ghost. (I'm under a tissue.)", "Spooky glow activated. Ooooo :3"]
            case .christmas, .christmasEve: l += ["Is there a present for me? Is it snacks? Please be snacks.", "Fa la la la la. That's all the words I know."]
            case .aprilFools: l.append("I'm not pranking you today. *suspiciously innocent glow*")
            case .newYearsEve: l.append("My resolution: more naps, more snacks, more you.")
            case .friday13: l.append("Did a black cat just walk past? Oh, it's my shadow.")
            default: break
            }
        }
        switch season(d, south: south) {
        case .spring: l += ["Spring! Everything's blooming. Including me.", "It smells like flowers out there. Probably."]
        case .summer: l += ["Summer! Ice cream weather.", "Long evenings. More glowing time :3"]
        case .autumn: l += ["Crunchy leaf season! Best sound ever.", "Autumn. Blankets and soup time."]
        case .winter: l += ["Winter! Peak cosy season.", "Short days. I'll be your sun :3"]
        }
        if h >= 19 || h < 5 { let m = moon(d); if abs(m - 0.5) < 0.035 { l += ["Full moon tonight! I feel... wolfy. Awoo :3", "Big round moon. Like a giant me."] } else if m < 0.035 || m > 0.965 { l.append("No moon tonight. I'll be the moon.") } }
        if wd == 4 { l.append("Wednesday. Halfway there!") } else if wd == 5 { l.append("Thursday. Basically Friday, if you squint.") }
        return l
    }

    // MARK: Looks

    /// Seasonal touches for his room: hearts on Valentine's, balloons on his birthday, confetti at new year,
    /// leaves drifting in autumn and petals in spring.
    static func decorate(_ c: PixelCanvas, date: Date, t: Double, born: Date? = nil, south: Bool = Weatherman.south) {
        let day = holiday(date, south: south)
        if day == .valentine { for x in stride(from: 6, to: c.w, by: 16) { let y = 7 + sin(Double(x) * 0.4 + t * 1.5) * 1.5; heart(c, x, Int(y), x / 16 % 2 == 0 ? 0xF2527D : 0xFF9DB4) } }
        if let born, birthday(born, date) != nil {
            for (i, col) in [RGB(0xFF6B6B), 0xFFE27A, 0x7FE0CF].enumerated() {
                let x = 12 + Double(i) * 8, y = 30 + Double(i % 2) * 6 + sin(t * 1.3 + Double(i)) * 2
                c.line(x, y + 6, 18, 70, 0xE9DFC8); c.ellipse(x, y, 4, 5, col); c.set(Int(x) - 1, Int(y) - 2, 0xFFFFFF)
            }
        }
        if day == .newYear || day == .newYearsEve {
            for i in 0..<26 { let x = SceneArt.noise(i) * Double(c.w), y = (SceneArt.noise(i + 30) * 120 + t * (14 + SceneArt.noise(i + 7) * 10)).truncatingRemainder(dividingBy: 88); c.rect(Int(x + sin(t * 2 + Double(i)) * 2), Int(y), 2, 1, [RGB(0xFF6B6B), 0xFFE27A, 0x7FE0CF, 0xA79BF0][i % 4]) }
        }
        let s = season(date, south: south)
        if s == .autumn || s == .spring {
            for i in 0..<5 {
                let k = Double(i), x = (SceneArt.noise(i + 200) * Double(c.w) + t * (6 + k)).truncatingRemainder(dividingBy: Double(c.w + 10)) - 5, y = (SceneArt.noise(i + 210) * 80 + t * (5 + k * 1.5)).truncatingRemainder(dividingBy: 100) + sin(t * 1.7 + k) * 3
                let col: RGB = s == .autumn ? [0xE07B39, 0xD9A441, 0xB8502E][i % 3] : [0xFFC4D6, 0xFFFFFF, 0xF7A6C1][i % 3]
                c.rect(Int(x), Int(y), 2, 1, col, 0.85); c.set(Int(x) + (sin(t * 3 + k) > 0 ? 1 : 0), Int(y) + 1, col, 0.85)
            }
        }
    }
    private static func heart(_ c: PixelCanvas, _ x: Int, _ y: Int, _ col: RGB) {
        for (i, row) in [0b01010, 0b11111, 0b01110, 0b00100].enumerated() { for b in 0..<5 where row & (16 >> b) != 0 { c.set(x + b - 2, y + i - 2, col) } }
    }
}
