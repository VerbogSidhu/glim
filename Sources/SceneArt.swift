import Foundation

enum Weather: String { case clear, cloudy, rain, snow, fireflies, fog, storm }

enum SceneArt {
    static let w = 168, h = 126, floorY = 88

    // MARK: Food

    static func crumb(_ f: Food) -> RGB {
        switch f {
        case .moonberry: 0x6E7BEA
        case .carrot: 0xF58B3C
        case .starcandy: 0xFFE27A
        case .hotcocoa, .pudding: 0x8A5233
        case .riceball, .honeymilk: 0xFFF8EA
        case .glowcap: 0x52C7B8
        case .sunroot, .goldensoup: 0xF2B43C
        case .dewmelon, .melonfloat, .fireflysalad: 0x7CC9A0
        case .emberpepper, .emberdumplings: 0xE5483A
        case .moonbean, .moonbeanmousse: 0xC9C6F2
        case .mysterymush: 0x8B8A55
        default: KitchenArt.crumb(f) ?? 0xE3B06B
        }
    }

    static func icon(_ f: Food) -> PixelCanvas {
        let c = PixelCanvas(14, 14)
        switch f {
        case .moonberry:
            for (x, y) in [(4.5, 8.0), (9.5, 8), (7, 10.5)] { c.ellipse(x, y, 2.8, 2.8, 0x5765D8); c.set(Int(x) - 1, Int(y) - 2, 0xC6CEFF) }
            c.line(7, 2, 5, 6, 0x4E8A4D); c.line(7, 2, 9, 6, 0x4E8A4D); c.ellipse(9, 2.5, 2, 1.2, 0x77BF63)
        case .toast:
            c.rect(2, 4, 10, 8, 0xC98645); c.ellipse(4.5, 4.5, 3, 2.5, 0xC98645); c.ellipse(9.5, 4.5, 3, 2.5, 0xC98645)
            c.rect(3, 5, 8, 6, 0xF3CF8E); c.rect(5, 6, 4, 3, 0xFFE98A)
        case .riceball: c.poly([(7, 1), (13, 12), (1, 12)], 0xFFFDF4); c.rect(2, 11, 10, 1, 0xE2E0EC); c.rect(5, 8, 4, 4, 0x2D4438)
        case .carrot: c.poly([(3, 5), (9, 3), (5, 13)], 0xF58B3C); c.line(4, 8, 6, 7, 0xC9652A); c.ellipse(9, 2.5, 2.5, 1.6, 0x66B155); c.ellipse(6, 2, 1.6, 2, 0x66B155)
        case .dumpling: c.ellipse(7, 8.5, 5.5, 3.8, 0xF7E6C8); c.rect(3, 9, 8, 2, 0xE2C69A); for x in [4, 6, 8, 10] { c.line(Double(x), 5, Double(x) - 1, 7, 0xC9A877) }
        case .noodles:
            c.ellipse(7, 6, 5.5, 2.5, 0xF6D27A); c.rect(2, 7, 11, 2, 0xD8484F); c.poly([(2, 9), (13, 9), (10, 13), (4, 13)], 0xB53642)
            c.rect(3, 5, 2, 2, 0x66B155); c.ellipse(9, 5, 1.8, 1.4, 0xFFFDF4); c.set(9, 5, 0xF2527D); c.line(10, 0, 8, 5, 0xB98550); c.line(12, 0, 10, 5, 0xB98550)
        case .pudding: c.poly([(4, 4), (10, 4), (12, 11), (2, 11)], 0xF7D070); c.rect(4, 3, 6, 2, 0x8A5233); c.set(4, 5, 0x8A5233); c.set(8, 5, 0x8A5233); c.rect(1, 11, 12, 1, 0xDDE3F2); c.rect(6, 1, 2, 2, 0xE5566D)
        case .honeymilk: c.rect(4, 3, 6, 9, 0xE7F0FA); c.rect(5, 5, 4, 6, 0xFFF3D2); c.rect(4, 2, 6, 1, 0xF2B45C); c.ellipse(7, 8, 1.6, 1.6, 0xF2B45C)
        case .starcandy: c.poly([(7, 1), (8.8, 5), (13, 5.4), (9.8, 8.2), (11, 12.6), (7, 10), (3, 12.6), (4.2, 8.2), (1, 5.4), (5.2, 5)], 0xFFD74F); c.rect(5, 5, 2, 2, 0xFFF7CF)
        case .hotcocoa: c.rect(2, 5, 8, 7, 0xE5566D); c.frame(9, 6, 4, 4, 0xE5566D); c.rect(3, 4, 6, 2, 0x6B3F2A); c.rect(4, 3, 2, 2, 0xFFFDF4); c.rect(7, 4, 2, 1, 0xFFFDF4)
        default: LifeArt.food(f, c)
        }
        c.outline(0x241C3A)
        return c
    }

    static func hatIcon(_ h: Hat) -> PixelCanvas {
        if h == .bandana { // there's no head here for it to wrap around
            let c = PixelCanvas(26, 14), blue: RGB = 0x2F7F9A
            c.rect(1, 4, 18, 7, blue); for y in 4..<11 { for x in 1..<19 where (x + y * 2) % 7 == 0 { c.set(x, y, 0xFFF1DC) } }
            c.poly([(18, 7), (25, 2), (24, 8)], blue); c.poly([(18, 7), (24, 8), (21, 13)], 0x23647A); c.outline(0x1B1533); return c
        }
        let c = PixelCanvas(34, 34), top: Double = h == .scarf || h == .shades || h == .halo || h == .specs || h == .mask || h == .cape ? 17 : 22
        GlimArt.drawHat(c, h, cx: 17, top: top, headY: h == .shades || h == .specs || h == .mask ? 16 : top + 4, hx: 12, hy: 10, neckY: 14)
        return c
    }

    // MARK: Sky

    static func weather(on date: Date) -> Weather {
        let cal = Calendar.current, d = cal.dateComponents([.year, .month, .day, .hour], from: date)
        if let o = Weatherman.fresh, abs(date.timeIntervalSinceNow) < 600 { return o.scene(hour: d.hour!, summer: Days.season(date) == .summer) } // the real sky, when he knows it
        var x = UInt64(d.year! * 372 + d.month! * 31 + d.day!) &* 0x9E37_79B9_7F4A_7C15 &+ UInt64(d.hour! / 4)
        x ^= x >> 31; x = x &* 0xBF58_476D_1CE4_E5B9; x ^= x >> 29
        let roll = x % 10, winter = [12, 1, 2].contains(d.month!)
        if roll < 4 { return d.hour! >= 20 && (5...9).contains(d.month!) ? .fireflies : .clear }
        if roll < 6 { return .cloudy }
        return winter ? .snow : roll < 9 ? .rain : .clear
    }

    static func skyColors(_ hour: Double) -> (RGB, RGB) {
        let keys: [(Double, RGB, RGB)] = [(0, 0x0E1038, 0x27265E), (5, 0x1B1B52, 0x4A3A78), (6.5, 0x5A5FB0, 0xF7A98B), (8.5, 0x6FBBEB, 0xD5F0F6),
                                          (16, 0x5FAEE6, 0xCDEBF2), (18, 0x6B5DB0, 0xFFA36B), (19.5, 0x2E2868, 0x9A5688), (21, 0x13143F, 0x302C68), (24, 0x0E1038, 0x27265E)]
        for i in 1..<keys.count where hour <= keys[i].0 {
            let a = keys[i - 1], b = keys[i], t = (hour - a.0) / (b.0 - a.0)
            return (mix(a.1, b.1, t), mix(a.2, b.2, t))
        }
        return (keys[0].1, keys[0].2)
    }

    static func noise(_ i: Int) -> Double { let v = sin(Double(i) * 127.1 + 3.7) * 43758.5453; return v - floor(v) }

    static func sky(_ c: PixelCanvas, _ x: Int, _ y: Int, _ w: Int, _ h: Int, hour: Double, weather: Weather, t: Double) {
        var (hi, lo) = skyColors(hour)
        if [.rain, .cloudy, .snow, .fog, .storm].contains(weather) { hi = mix(hi, 0x6A7390, 0.35); lo = mix(lo, 0x9AA3B8, 0.35) }
        let s = PixelCanvas(w, h)
        for yy in 0..<h { for xx in 0..<w {
            let band = (Double(yy) / Double(h) * 7 + ((xx + yy) & 1 == 0 ? 0.25 : -0.25)).rounded() / 7
            s.set(xx, yy, mix(hi, lo, band))
        } }
        let night = hour < 5.5 || hour > 19.5
        if night { for i in 0..<(w * h / 110) {
            let tw = sin(t * 1.5 + Double(i) * 2.1)
            s.set(Int(noise(i) * Double(w)), Int(noise(i + 500) * Double(h) * 0.85), tw > 0.6 ? 0xFFFFFF : 0xB9B6E8, tw > -0.5 ? 0.95 : 0.4)
        } }
        let arc = night ? ((hour + (hour < 12 ? 24 : 0)) - 19.5) / 10 : (hour - 5.5) / 14
        let ox = Double(w) * (0.1 + arc * 0.8), oy = Double(h) * (0.75 - sin(arc * .pi) * 0.5)
        if night { s.ellipse(ox, oy, 5, 5, 0xFFF4D2); s.ellipse(ox + 2.4, oy - 1.4, 4.2, 4.2, mix(hi, lo, 0.3)) } else { s.glow(ox, oy, 11, 0xFFF3B0, 0.6); s.ellipse(ox, oy, 4.5, 4.5, 0xFFF1A8) }
        if weather != .clear && weather != .fireflies {
            for i in 0..<4 {
                let cx = (noise(i + 40) * Double(w + 40) + t * (1.2 + Double(i) * 0.5)).truncatingRemainder(dividingBy: Double(w + 40)) - 20, cy = 5 + noise(i + 60) * Double(h) * 0.35
                let col = night ? RGB(0x555A80) : 0xF4F7FC
                s.ellipse(cx, cy, 8, 3.2, col, 0.9); s.ellipse(cx - 3, cy - 2.4, 4, 3, col, 0.9); s.ellipse(cx + 3, cy - 1.6, 3.4, 2.6, col, 0.9)
            }
        }
        switch weather {
        case .storm: for i in 0..<(w / 2) { let yy = (noise(i) * 60 + t * 95).truncatingRemainder(dividingBy: Double(h + 6)) - 3, xx = noise(i + 9) * Double(w); s.line(xx, yy, xx - 2, yy + 4, 0xBFE0FF, 0.8) }; if (t * 0.7).truncatingRemainder(dividingBy: 6) < 0.12 { s.rect(0, 0, w, h, 0xFFFFFF, 0.55) }
        case .fog: for i in 0..<5 { let yy = Double(h) * (0.25 + Double(i) * 0.17), dx = sin(t * 0.3 + Double(i)) * 6; s.rect(Int(dx) - 6, Int(yy), w + 12, 3 + i % 2, 0xD9DEE8, 0.35) }
        case .rain: for i in 0..<(w / 3) { let yy = (noise(i) * 60 + t * 75).truncatingRemainder(dividingBy: Double(h + 6)) - 3, xx = noise(i + 9) * Double(w); s.line(xx, yy, xx - 1, yy + 3, 0xBFE0FF, 0.8) }
        case .snow: for i in 0..<(w / 3) { let yy = (noise(i) * 90 + t * (7 + noise(i + 3) * 6)).truncatingRemainder(dividingBy: Double(h)); s.set(Int(noise(i + 9) * Double(w) + sin(t + Double(i)) * 2), Int(yy), 0xFFFFFF) }
        case .fireflies: for i in 0..<9 where sin(t * 2 + Double(i) * 1.9) > 0 { s.glow(noise(i + 80) * Double(w) + sin(t * 0.6 + Double(i)) * 5, Double(h) * (0.5 + noise(i + 90) * 0.45), 3, 0xE9FF8A, 0.9) }
        default: break
        }
        c.blit(s, x, y)
    }

    // MARK: Rooms

    private static func boards(_ c: PixelCanvas, _ a: RGB, _ b: RGB, plank: Int) {
        c.rect(0, floorY, w, h - floorY, a)
        var y = floorY, row = 0, gap = 5
        while y < h {
            c.rect(0, y, w, 1, b)
            var x = row % 2 == 0 ? plank / 2 : plank
            while x < w { c.rect(x, y, 1, gap, b); x += plank }
            y += gap; gap += 2; row += 1
        }
        c.rect(0, floorY, w, 1, mix(b, 0x000000, 0.35))
    }

    private static func plant(_ c: PixelCanvas, _ x: Double, _ y: Double, _ s: Double, _ t: Double, pot: RGB) {
        for i in 0..<7 {
            let a = -1.57 + (Double(i) - 3) * 0.42, sway = sin(t + Double(i)) * 0.05
            for k in 1...5 { let q = Double(k) / 5; c.ellipse(x + cos(a + sway) * 13 * s * q, y - 5 + sin(a + sway) * 17 * s * q, 2.4 * s, 2 * s, i % 2 == 0 ? 0x4F9A5B : 0x76BE63) }
        }
        c.poly([(x - 6 * s, y - 5), (x + 6 * s, y - 5), (x + 4 * s, y + 5), (x - 4 * s, y + 5)], pot); c.rect(Int(x - 7 * s), Int(y) - 7, Int(14 * s), 3, mix(pot, 0xFFFFFF, 0.2))
    }

    private static func pane(_ c: PixelCanvas, _ x: Int, _ y: Int, _ ww: Int, _ hh: Int, _ frame: RGB, hour: Double, _ we: Weather, _ t: Double, bars: Int = 1) {
        c.rect(x - 3, y - 3, ww + 6, hh + 6, mix(frame, 0x000000, 0.35)); c.rect(x - 2, y - 2, ww + 4, hh + 4, frame)
        sky(c, x, y, ww, hh, hour: hour, weather: we, t: t)
        for i in 0..<bars { c.rect(x + ww * (i + 1) / (bars + 1), y, 2, hh, frame) }
        c.rect(x - 5, y + hh + 2, ww + 10, 3, mix(frame, 0xFFFFFF, 0.18))
    }

    static func room(_ c: PixelCanvas, _ r: Room, date: Date, t: Double, weather we: Weather? = nil) {
        let cal = Calendar.current
        let hour = Double(cal.component(.hour, from: date)) + Double(cal.component(.minute, from: date)) / 60
        let we = we ?? weather(on: date), month = cal.component(.month, from: date)
        switch r {
        case .attic:
            c.rect(0, 0, w, floorY, 0x6A4E78)
            for x in stride(from: 4, to: w, by: 12) { c.rect(x, 0, 5, floorY, 0x73567F) }
            c.poly([(0, 0), (34, 0), (0, 46)], 0x4C3659); c.poly([(168, 0), (134, 0), (168, 46)], 0x4C3659)
            c.line(34, 0, 0, 46, 0x8F6A52, width: 4); c.line(134, 0, 168, 46, 0x8F6A52, width: 4)
            boards(c, 0xA9734E, 0x8A5A3C, plank: 34)
            pane(c, 62, 16, 44, 40, 0xC08C5C, hour: hour, we, t)
            c.rect(62, 35, 44, 2, 0xC08C5C)
            // Shelf of books, a bedside lamp and a round rug.
            c.rect(118, 52, 34, 3, 0x8F6A52)
            for (i, col) in [RGB(0xE5566D), 0xFFCB45, 0x4FC3D9, 0x77BF63, 0xE9E2FF, 0xF58B3C].enumerated() { let bh = 9 + Int(noise(i) * 5); c.rect(120 + i * 4, 52 - bh, 3, bh, col) }
            c.ellipse(147, 47, 3, 3, 0x9FD6E8); c.rect(146, 49, 3, 3, 0x9FD6E8)
            plant(c, 21, 82, 0.9, t, pot: 0xC9654B)
            c.ellipse(84, 110, 56, 11, 0x4B3F86); c.ellipse(84, 110, 50, 9, 0x6F5FB8); c.ellipse(84, 110, 36, 6, 0x8E80D6)
        case .greenhouse:
            sky(c, 0, 0, w, floorY, hour: hour, weather: we, t: t)
            for i in 0..<9 { c.ellipse(Double(i) * 22, 86, 16, 14 + noise(i) * 14, hour > 19 || hour < 6 ? 0x24504A : 0x5FA067) }
            for x in stride(from: 0, through: w, by: 28) { c.rect(x - 1, 0, 3, floorY, 0xE9F3EA) }
            c.rect(0, 28, w, 3, 0xE9F3EA); c.rect(0, 0, w, 3, 0xE9F3EA); c.rect(0, floorY - 8, w, 8, 0xC9D8C8)
            boards(c, 0xC78B63, 0xA86F4C, plank: 20)
            for x in [14.0, 40, 130, 154] { plant(c, x, 82, x == 14 || x == 154 ? 1.2 : 0.8, t + x, pot: x == 40 ? 0xE9B44C : 0xC9654B) }
            for i in 0..<5 { let x = Double(20 + i * 32); for k in 0..<5 { c.ellipse(x + sin(t + Double(k) * 0.5 + x) * 1.5, 4 + Double(k) * 4, 2.6, 2, k % 2 == 0 ? 0x4F9A5B : 0x76BE63) }; c.ellipse(x, 24, 2, 2, 0xFF9DB4) }
        case .seaside:
            c.rect(0, 0, w, floorY, 0xD9F0EC)
            for y in stride(from: 4, to: floorY, by: 9) { c.rect(0, y, w, 1, 0xBFE0DC) }
            pane(c, 30, 14, 108, 48, 0xFFFFFF, hour: hour, we, t, bars: 2)
            let dark = hour > 19.5 || hour < 6
            for y in 44..<62 { for x in 30..<138 where x != 66 && x != 67 && x != 102 && x != 103 {
                let wave = y % 3 == 0 ? sin(Double(x) * 0.42 + t * (0.6 + noise(y)) + noise(y + 7) * 20) : 0
                c.set(x, y, wave > 0.8 ? (dark ? 0x6F86C9 : 0xE4FBFF) : (dark ? 0x2A3C7C : 0x3FA7C9))
            } }
            boards(c, 0xE9CFA0, 0xD2B27E, plank: 42)
            c.poly([(14, 84), (20, 50), (26, 84)], 0xE5566D); c.rect(16, 66, 9, 5, 0xFFFFFF); c.rect(17, 46, 6, 5, 0xFFE27A); c.rect(16, 44, 8, 2, 0x3B3F5C)
            c.ellipse(146, 79, 7, 7, 0xFFFFFF); c.poly([(146, 79), (140, 74), (146, 72)], 0xE5566D); c.poly([(146, 79), (153, 78), (150, 85)], 0x4FC3D9)
            c.ellipse(84, 110, 54, 10, 0x4FB5C4); c.ellipse(84, 110, 46, 8, 0xF7FBFA); c.ellipse(84, 110, 36, 6, 0x4FB5C4)
        case .cabin:
            c.rect(0, 0, w, floorY, 0x8D5B3C)
            for y in stride(from: 0, to: floorY, by: 11) { c.rect(0, y, w, 2, 0x6E432B); c.rect(0, y + 3, w, 1, 0xA06C49) }
            pane(c, 22, 18, 42, 36, 0xE3C08D, hour: hour, we == .rain ? .snow : we, t)
            c.rect(20, 52, 46, 3, 0xFFFFFF)
            boards(c, 0x9B6A48, 0x7C5136, plank: 46)
            c.rect(104, 34, 48, 54, 0x7B7F91); for i in 0..<14 { c.rect(105 + (i % 4) * 12 + (i / 4 % 2) * 3, 36 + i / 4 * 12, 10, 10, i % 3 == 0 ? 0x8E93A6 : 0x6B6F82) }
            c.rect(100, 30, 56, 5, 0x5B3824); c.ellipse(128, 76, 14, 15, 0x1C1420); c.rect(114, 76, 28, 12, 0x1C1420)
            c.glow(128, 80, 26, 0xFF9A3D, 0.4)
            for i in 0..<5 { let f = sin(t * 8 + Double(i) * 2) * 2; c.ellipse(120 + Double(i) * 4, 83 - f, 3, 6 + f, i % 2 == 0 ? 0xFF7A35 : 0xFFC23D) }
            c.rect(117, 85, 22, 3, 0x5B3824)
            c.ellipse(80, 111, 50, 9, 0xF3EADB); c.ellipse(80, 111, 42, 7, 0xFFFBF2)
        case .observatory:
            c.rect(0, 0, w, floorY, 0x1B2148)
            sky(c, 18, 4, 132, 74, hour: 0, weather: .clear, t: t)
            for y in 0..<floorY { for x in 0..<w { let dx = (Double(x) - 84) / 68, dy = (Double(y) - 78) / 72; if dx * dx + dy * dy > 1 { c.set(x, y, dx * dx + dy * dy < 1.12 ? 0xB98B4B : 0x232A58) } } }
            c.ellipse(60, 30, 9, 9, 0xE79A6B); c.ellipse(57, 28, 4, 2, 0xF7C597); c.line(46, 34, 74, 26, 0xF4DDB0, width: 2)
            c.ellipse(108, 22, 4, 4, 0x8FD3E0)
            for (a, b) in [((90.0, 50.0), (101.0, 42.0)), ((101, 42), (113, 47)), ((113, 47), (122, 38))] { c.line(a.0, a.1, b.0, b.1, 0x8D97D8, 0.6); c.rect(Int(a.0), Int(a.1), 2, 2, 0xFFFFFF); c.rect(Int(b.0), Int(b.1), 2, 2, 0xFFFFFF) }
            c.rect(0, 78, w, 10, 0x2E3770)
            boards(c, 0x39427F, 0x2B3368, plank: 28)
            c.line(144, 84, 150, 62, 0x8F6A3C, width: 2); c.line(156, 84, 150, 62, 0x8F6A3C, width: 2); c.line(160, 70, 136, 48, 0xE9B44C, width: 7); c.line(138, 50, 133, 45, 0xFFE08A, width: 9)
            c.ellipse(84, 110, 54, 10, 0x1F2654); for i in 0..<12 { let a = Double(i) * 0.5236; c.ellipse(84 + cos(a) * 46, 110 + sin(a) * 8, 1.2, 1.2, 0xFFE27A) }
        }
        if month == 12 {
            // Fairy lights for the season.
            var last = (0.0, 4.0)
            for x in stride(from: 0, through: w, by: 7) {
                let y = 4 + abs(sin(Double(x) / Double(w) * .pi * 4)) * 7
                c.line(last.0, last.1, Double(x), y, 0x2D4438); last = (Double(x), y)
                let col = [RGB(0xFF6B6B), 0xFFE27A, 0x7FE0CF, 0xA79BF0][x / 7 % 4]
                let on = sin(t * 2.2 + Double(x)) > -0.2
                c.ellipse(Double(x), y + 2, 1.7, 2, on ? col : mix(col, 0x1B1533, 0.5)); if on { c.glow(Double(x), y + 2, 5, col, 0.25) }
            }
        }
        if month == 10 { c.ellipse(152, 100, 9, 7, 0xF58B3C); c.ellipse(152, 100, 4, 7, 0xFFA658); c.rect(151, 90, 3, 4, 0x4F7A45); c.poly([(147, 99), (149, 96), (151, 99)], 0x3A1D2A); c.poly([(153, 99), (155, 96), (157, 99)], 0x3A1D2A); c.rect(148, 102, 8, 2, 0x3A1D2A) }
    }

    static func mess(_ c: PixelCanvas, _ x: Double, _ y: Double, _ t: Double) {
        c.ellipse(x, y, 5.5, 2.6, 0x4A3527); c.ellipse(x, y - 2.5, 4, 2.4, 0x6E4E38); c.ellipse(x, y - 5, 2.4, 2, 0x8A6448); c.set(Int(x) - 1, Int(y) - 6, 0xB98F6B)
        for s in [-1.0, 1.0] { let q = (t * 0.7 + (s > 0 ? 0.5 : 0)).truncatingRemainder(dividingBy: 1); c.set(Int(x + s * 4 + sin(t * 4 + s) * 1.5), Int(y - 8 - q * 8), 0xB6C98A, 1 - q) }
    }
}
