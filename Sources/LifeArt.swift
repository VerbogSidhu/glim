import Foundation

/// Pictures for the garden, the kitchen, the road and the neighbours.
enum LifeArt {
    // MARK: Crops and dishes, 14 x 14 like every other snack

    static func food(_ f: Food, _ c: PixelCanvas) {
        let leaf: RGB = 0x66B155, bowl: RGB = 0x4A7C93
        func dish(_ col: RGB) { c.rect(1, 7, 12, 2, mix(col, 0xFFFFFF, 0.25)); c.poly([(1, 9), (13, 9), (10, 13), (4, 13)], col) }
        switch f {
        case .glowcap: c.rect(5, 7, 4, 6, 0xF4EBD3); c.ellipse(7, 6, 6, 4.5, 0x52C7B8); c.rect(1, 7, 12, 2, 0x2F9A90); c.rect(4, 3, 2, 2, 0xDFFFF2); c.rect(8, 5, 2, 1, 0xDFFFF2)
        case .sunroot: c.ellipse(7, 9, 4.5, 4.2, 0xF2B43C); c.line(7, 13, 8, 13, 0xC98420); c.rect(4, 8, 2, 1, 0xFFE08A); c.rect(8, 10, 3, 1, 0xC98420); c.ellipse(4.5, 3, 2.4, 2, leaf); c.ellipse(9.5, 3, 2.4, 2, leaf); c.rect(6, 3, 2, 3, 0x4E8A4D)
        case .dewmelon: c.ellipse(7, 8, 6, 5.2, 0x7CC9A0); for x in [3.0, 7, 11] { c.line(x, 4, x, 12, 0x3F8F72) }; c.ellipse(4.5, 5.5, 1.2, 1, 0xE9FFF4); c.rect(6, 1, 2, 3, 0x4E8A4D); c.rect(8, 1, 3, 1, leaf)
        case .emberpepper: c.poly([(4, 4), (10, 4), (11, 8), (8, 13), (6, 13), (4, 9)], 0xE5483A); c.rect(5, 5, 1, 4, 0xFF9B7A); c.rect(7, 10, 2, 2, 0xFFB13D); c.rect(5, 2, 4, 2, leaf); c.rect(7, 0, 1, 2, 0x4E8A4D)
        case .moonbean: c.ellipse(5.5, 8, 4.2, 5, 0xC9C6F2); let cut = PixelCanvas(14, 14); cut.ellipse(9.5, 7.5, 3.6, 3.6, 1); for i in 0..<c.px.count where cut.px[i] != 0 { c.px[i] = 0 }; c.rect(3, 5, 2, 2, 0xFFFFFF); c.rect(8, 2, 3, 2, leaf); c.rect(10, 9, 2, 2, 0xC9C6F2)
        case .berrypie: c.poly([(1, 8), (13, 8), (11, 13), (3, 13)], 0xC98645); c.ellipse(7, 7, 6, 2.6, 0xE9B468); c.rect(4, 6, 2, 1, 0x5765D8); c.rect(8, 6, 2, 1, 0x5765D8); c.rect(6, 7, 2, 1, 0x5765D8); c.rect(6, 1, 1, 2, 0xFFFFFF)
        case .sunroottoastie: c.rect(2, 4, 10, 3, 0xE9B468); c.rect(1, 7, 12, 2, 0xF2B43C); c.rect(3, 8, 3, 2, 0xFFE08A); c.rect(2, 9, 10, 3, 0xC98645); c.rect(3, 4, 8, 1, 0xF6D39A)
        case .glowcapnoodles: dish(0x2F7F80); c.ellipse(7, 6, 5.5, 2.2, 0xF6D27A); c.ellipse(5, 4.5, 2.8, 2, 0x52C7B8); c.set(4, 4, 0xDFFFF2); c.line(12, 0, 9, 5, 0xB98550)
        case .melonfloat: c.poly([(3, 4), (11, 4), (9, 13), (5, 13)], 0xA8E3C4); c.rect(4, 4, 6, 2, 0xFFFDF4); c.ellipse(6, 3, 2.2, 2, 0xFFFDF4); c.rect(9, 0, 1, 5, 0xE5566D); c.rect(5, 8, 1, 3, 0xE9FFF4)
        case .emberdumplings: for (x, y) in [(4.0, 9.0), (10, 9), (7, 6)] { c.ellipse(x, y, 3.2, 2.8, 0xF2A56B); c.set(Int(x), Int(y) - 2, 0xE5483A) }; c.rect(1, 11, 12, 2, 0xB98550); c.set(4, 2, 0xFFB13D); c.set(9, 1, 0xFFB13D)
        case .moonbeanmousse: c.poly([(3, 6), (11, 6), (9, 11), (5, 11)], 0xCFE4E6); c.ellipse(7, 5.5, 4, 3, 0xB8B1EC); c.rect(6, 1, 3, 2, 0xF6E7A8); c.rect(6, 11, 2, 1, 0xCFE4E6); c.rect(4, 12, 6, 1, 0xCFE4E6)
        case .cometcocoa: c.rect(2, 6, 8, 7, 0x3D4FA8); c.frame(9, 7, 4, 4, 0x3D4FA8); c.rect(3, 5, 6, 2, 0x6B3F2A); c.poly([(5, 0), (6, 2), (9, 3), (6, 4), (5, 6), (4, 4), (2, 3), (4, 2)], 0xFFD74F); c.rect(4, 9, 1, 1, 0xFFFFFF); c.rect(7, 10, 1, 1, 0xFFFFFF)
        case .goldensoup: dish(0xB5533C); c.ellipse(7, 7, 5.5, 2, 0xF6B83C); c.rect(4, 6, 2, 1, 0xF58B3C); c.rect(8, 7, 2, 1, 0xF58B3C); c.set(5, 2, 0xEDE7DA); c.set(6, 3, 0xEDE7DA); c.set(9, 1, 0xEDE7DA); c.set(8, 3, 0xEDE7DA)
        case .fireflysalad: dish(bowl); c.ellipse(4, 6, 3, 2.2, leaf); c.ellipse(9, 6, 3.6, 2.4, 0x8FD07A); c.rect(6, 4, 2, 2, 0xE5483A); c.set(3, 3, 0xF3FF9A); c.set(11, 2, 0xF3FF9A); c.set(7, 1, 0xF3FF9A)
        case .mysterymush: dish(0x7C8794); c.ellipse(7, 6, 5.5, 3, 0x8B8A55); c.ellipse(5, 4.5, 2, 1.6, 0xA5A36A); c.rect(8, 5, 2, 2, 0xF7ECCB); c.set(9, 6, 0x1B1533); c.rect(3, 2, 1, 1, 0xA5A36A)
        default: KitchenArt.food(f, c)
        }
    }

    // MARK: Garden

    /// The four pots on their sill, 172 x 62.
    static func garden(_ plots: [Plot], hour: Double, t: Double) -> PixelCanvas {
        let c = PixelCanvas(172, 62)
        SceneArt.sky(c, 0, 0, 172, 50, hour: hour, weather: .clear, t: t)
        for i in 0..<9 { c.ellipse(Double(i) * 22, 50, 15, 7 + SceneArt.noise(i) * 9, hour > 19.5 || hour < 6 ? 0x24504A : 0x7DB87A) }
        c.rect(0, 50, 172, 12, Ink.wood); c.rect(0, 50, 172, 1, 0x8A6142); c.rect(0, 56, 172, 1, Ink.woodLo)
        for (i, p) in plots.enumerated() { let x = Double(21 + i * 43), wet = p.water > 0
            c.poly([(x - 11, 40), (x + 11, 40), (x + 8, 54), (x - 8, 54)], Ink.dark); c.poly([(x - 10, 40), (x + 10, 40), (x + 7, 53), (x - 7, 53)], 0xC9654B); c.rect(Int(x) - 12, 37, 24, 5, Ink.dark); c.rect(Int(x) - 11, 38, 22, 3, 0xE08A6C)
            c.rect(Int(x) - 9, 37, 18, 1, wet ? 0x3B2618 : 0x9A7351)
            guard let f = p.crop else { c.text("+", Int(x) - 2, 27, Ink.cream); continue }
            let q = min(1, p.grown / f.growMinutes), sway = sin(t * 1.4 + Double(i)) * 1.2
            if q < 0.12 { c.rect(Int(x) - 1, 35, 2, 2, 0xE9DCA6) } else {
                let tall = 4 + q * 15, top = 37 - tall
                c.line(x, 37, x + sway * q, top, 0x4E8A4D, width: 2)
                for k in 0..<Int(1 + q * 3) { let y = 34 - Double(k) * 5; for s in [-1.0, 1.0] { c.ellipse(x + s * (3 + q * 2) + sway * 0.5, y, 2.4 + q, 1.5, k % 2 == 0 ? 0x66B155 : 0x8FD07A) } }
                if q >= 1 { c.glow(x + sway, top - 1, 15, 0xFFE9A0, 0.35 + sin(t * 3 + Double(i)) * 0.1); c.blit(SceneArt.icon(f), Int(x + sway) - 7, Int(top) - 8) } else if q > 0.6 { c.ellipse(x + sway, top, 2.6, 2.6, SceneArt.crumb(f)) }
            }
            if !wet, q < 1 { let by = 12 + sin(t * 3 + Double(i)); c.ellipse(x + 11, by, 5.5, 5.5, Ink.dark); c.ellipse(x + 11, by, 4.5, 4.5, 0xFFFBEE); c.poly([(x + 11, by - 3.5), (x + 13.5, by + 1), (x + 8.5, by + 1)], 0x4FA3D9); c.ellipse(x + 11, by + 1, 2.4, 2, 0x4FA3D9) }
        }
        c.frame(0, 0, 172, 62, Ink.dark); return c
    }

    // MARK: Places, 104 x 56

    static func place(_ p: Place, t: Double) -> PixelCanvas {
        let c = PixelCanvas(104, 56)
        switch p {
        case .mosswood:
            SceneArt.sky(c, 0, 0, 104, 56, hour: 7, weather: .clear, t: t)
            for i in 0..<8 { let x = Double(i) * 15 + 2; c.rect(Int(x), 0, 5 + i % 3, 46, i % 2 == 0 ? 0x4A5B4C : 0x38493F) }
            c.ellipse(52, 60, 80, 20, 0x5E8F4E); for i in 0..<12 { c.ellipse(Double(i) * 10, 47 + SceneArt.noise(i) * 5, 5, 3, 0x7DB35F) }
            for (x, h) in [(16.0, 11.0), (27, 7), (86, 14)] { c.rect(Int(x) - 2, Int(48 - h), 4, Int(h), 0xF4EBD3); c.ellipse(x, 48 - h, h * 0.7, h * 0.45, 0xD8503F); c.rect(Int(x) - 3, Int(46 - h), 2, 2, 0xFFFDF4); c.rect(Int(x) + 2, Int(47 - h), 2, 1, 0xFFFDF4) }
        case .tinharbor:
            SceneArt.sky(c, 0, 0, 104, 56, hour: 18, weather: .clear, t: t)
            c.rect(0, 32, 104, 24, 0x2F7F9A); for y in stride(from: 34, to: 56, by: 4) { for x in 0..<104 where sin(Double(x) * 0.4 + Double(y) + t) > 0.75 { c.set(x, y, 0x8FD3E0) } }
            for (x, col) in [(14.0, RGB(0xD8503F)), (82, 0x4FA38C)] { let y = 34 + sin(t * 1.3 + x) * 1.2; c.rect(Int(x) - 8, Int(y), 17, 8, Ink.dark); c.rect(Int(x) - 7, Int(y), 15, 7, 0xB9C2CC); c.rect(Int(x) - 7, Int(y) + 2, 15, 3, col); c.rect(Int(x), Int(y) - 15, 1, 15, 0x6B3F2A); c.poly([(x + 1, y - 15), (x + 10, y - 4), (x + 1, y - 4)], 0xFFF8E6) }
            c.rect(0, 47, 104, 9, 0x8A6142); for x in stride(from: 0, to: 104, by: 13) { c.rect(x, 47, 1, 9, Ink.wood) }; c.rect(0, 47, 104, 1, 0xC99A6B)
        case .cloudorchard:
            SceneArt.sky(c, 0, 0, 104, 56, hour: 10, weather: .clear, t: t)
            for (x, y, r) in [(10.0, 54.0, 18.0), (36, 56, 16), (60, 57, 18), (88, 54, 20)] { c.ellipse(x, y, r, 12, 0xFFFFFF); c.ellipse(x, y + 4, r, 10, 0xDCEBF7) }
            for x in [15.0, 88] { c.rect(Int(x) - 2, 24, 4, 22, 0x8A6142); c.ellipse(x, 20, 13, 10, 0x66B155); c.ellipse(x - 4, 16, 6, 4, 0x8FD07A) }
            for i in 0..<6 { let x = 8 + Double(i) * 17, y = 20 + SceneArt.noise(i + 5) * 12 + sin(t * 1.2 + Double(i)) * 2; c.ellipse(x, y, 2.8, 2.8, 0xE5566D); c.set(Int(x) - 1, Int(y) - 1, 0xFFC2CC); c.rect(Int(x), Int(y) - 4, 1, 2, 0x4E8A4D) }
        case .sunkenlibrary:
            c.rect(0, 0, 104, 56, 0x1F4F66); for i in 0..<4 { c.poly([(Double(i) * 28 + 4, 0), (Double(i) * 28 + 14, 0), (Double(i) * 28 + 2, 56), (Double(i) * 28 - 12, 56)], 0x2F6F85, 0.6) }
            for x in [2, 78] { c.rect(x, 4, 24, 46, 0x4A3224); for r in 0..<4 { c.rect(x + 2, 6 + r * 11, 20, 9, 0x2B1C16); for b in 0..<6 { let h = 5 + Int(SceneArt.noise(x + r * 7 + b) * 4); c.rect(x + 2 + b * 3, 15 + r * 11 - h, 2, h, [RGB(0xD8503F), 0xE9B65A, 0x52A38C, 0xA79BF0, 0xF1E7CC, 0x4A7C93][(b + r) % 6]) } } }
            c.rect(0, 49, 104, 7, 0xC9B98A); for i in 0..<9 { let y = 50 - (t * 6 + SceneArt.noise(i) * 50).truncatingRemainder(dividingBy: 50); c.frame(30 + i * 5, Int(y), 3, 3, 0xA8DCE6) }
            let fx = 30 + (t * 5).truncatingRemainder(dividingBy: 44); c.ellipse(fx, 14, 5, 3, 0xF2A24B); c.poly([(fx - 4, 14), (fx - 9, 11), (fx - 9, 17)], 0xF2A24B); c.set(Int(fx) + 2, 13, Ink.dark)
        case .quietmoon:
            SceneArt.sky(c, 0, 0, 104, 56, hour: 0, weather: .clear, t: t); c.ellipse(22, 14, 10, 10, 0x16183F) // the sky's own moon is below us
            c.ellipse(80, 14, 8, 8, 0x4FA3C9); c.ellipse(78, 12, 4, 3, 0x7DB87A); c.ellipse(83, 17, 3, 2, 0x7DB87A)
            c.ellipse(52, 70, 90, 28, 0xCFCBE2); c.ellipse(52, 73, 90, 28, 0xB5B0CF); for (x, y, r) in [(16.0, 50.0, 6.0), (76, 52, 8), (92, 47, 4)] { c.ellipse(x, y, r, r * 0.4, 0x928DB2); c.ellipse(x, y + 1, r * 0.8, r * 0.3, 0xA7A2C4) }
        }
        return c
    }
    static func postcard(_ p: Postcard) -> PixelCanvas {
        let c = place(p.place, t: 2), g = GlimArt.draw(p.form, p.coat, wear: p.outfit, { var q = Pose(t: 0.8); q.mouth = .grin; q.eyes = .happy; q.blush = true; return q }())
        c.blit(g, 14, 52 - GlimArt.footY); c.frame(0, 0, 104, 56, 0xFFFCF1); c.frame(1, 1, 102, 54, 0xFFFCF1); return c
    }
    static func thumb(_ p: Place) -> PixelCanvas { let s = place(p, t: 2), c = PixelCanvas(52, 28); for y in 0..<28 { for x in 0..<52 { c.px[y * 52 + x] = s.px[y * 2 * 104 + x * 2] } }; c.frame(0, 0, 52, 28, Ink.dark); return c }

    // MARK: Souvenirs, 18 x 18

    static func find(_ f: Find) -> PixelCanvas {
        let c = PixelCanvas(18, 18), steel: RGB = 0xB9C2CC
        switch f {
        case .acorn: c.ellipse(9, 10.5, 5, 5.5, 0xC98645); c.ellipse(9, 6.5, 6, 3.4, 0x7E4D2B); c.rect(8, 1, 2, 3, 0x7E4D2B); c.rect(6, 10, 1, 2, Ink.dark); c.rect(10, 10, 1, 2, Ink.dark); c.rect(7, 13, 3, 1, Ink.dark)
        case .beetlebutton: c.ellipse(9, 9, 6.5, 6.5, 0x2F8F6A); c.ellipse(9, 9, 4.6, 4.6, 0x52C08F); for (x, y) in [(7, 7), (10, 7), (7, 10), (10, 10)] { c.rect(x, y, 2, 2, 0x1B4A38) }
        case .mosscushion: c.ellipse(9, 11, 7.5, 5, 0x5E8F4E); for i in 0..<9 { c.ellipse(3 + SceneArt.noise(i) * 12, 8 + SceneArt.noise(i + 9) * 5, 1.6, 1.4, 0x8FC46B) }; c.ellipse(9, 7, 1.6, 1.6, 0xF2B7C6)
        case .tinwhistle: c.line(3, 14, 14, 3, steel, width: 4); c.line(3, 13, 13, 3, 0xE6ECF2); for k in 0..<3 { c.rect(6 + k * 2, 11 - k * 2, 1, 1, Ink.dark) }; c.rect(2, 13, 3, 3, 0xD8503F)
        case .bottleboat: c.rect(2, 9, 12, 6, 0xA9DDD4); c.rect(14, 10, 3, 4, 0xA9DDD4); c.rect(16, 11, 1, 2, 0xB98550); c.rect(3, 13, 11, 1, 0x3F8FB5); c.rect(6, 12, 5, 1, 0x7E4D2B); c.poly([(8, 5), (12, 11), (8, 11)], 0xFFF8E6); c.rect(3, 10, 4, 1, 0xFFFFFF)
        case .seaglass: c.poly([(5, 3), (12, 2), (16, 8), (12, 15), (4, 14), (2, 8)], 0x5CC2B0); c.poly([(5, 3), (12, 2), (9, 8), (2, 8)], 0xB4F0E0)
        case .floatapple: c.ellipse(9, 8, 5.5, 5, 0xE5566D); c.ellipse(7, 6, 1.6, 1.2, 0xFFC2CC); c.rect(9, 1, 1, 3, 0x7E4D2B); c.rect(10, 1, 3, 2, 0x66B155); c.rect(5, 16, 8, 1, 0xB29C72)
        case .cloudjar: c.rect(4, 4, 10, 12, 0xCFE4EE); c.rect(5, 2, 8, 2, 0xB98550); c.ellipse(9, 10, 4.2, 2.8, 0xFFFFFF); c.ellipse(7, 8, 2, 2, 0xFFFFFF); c.rect(5, 5, 1, 9, 0xFFFFFF)
        case .windfeather: c.line(3, 16, 14, 3, 0xF1E7CC, width: 2); c.poly([(5, 13), (6, 5), (15, 1), (14, 8)], 0x7FB6E0); c.line(5, 14, 14, 2, 0xF4FAFF)
        case .pearlbookmark: c.poly([(5, 2), (12, 2), (12, 13), (8.5, 10), (5, 13)], 0x9C3F6A); c.rect(6, 3, 1, 7, 0xD47BA2); c.ellipse(8.5, 14, 2.6, 2.6, 0xF7F2FF)
        case .inkshell: c.ellipse(9, 9, 7, 6, 0x3B3F7A); c.ellipse(10, 9, 4.6, 4, 0x6A70B8); c.ellipse(11, 9, 2.4, 2, 0xA9AEE6); c.rect(2, 12, 5, 3, 0x1B1533)
        case .drownedclock: c.ellipse(9, 9, 7, 7, Ink.brassLo); c.ellipse(9, 9, 5.4, 5.4, 0xDCEBDD); c.line(9, 9, 9, 5, Ink.dark); c.line(9, 9, 12, 10, Ink.dark); c.ellipse(4, 14, 2.4, 1.8, 0x4E8A6A)
        case .moonpebble: c.ellipse(9, 10, 6.5, 5.2, 0xC6C1DC); c.ellipse(7, 8, 2, 1.4, 0xECE9F8); c.ellipse(11.5, 11, 1.6, 1.2, 0x928DB2); c.ellipse(7, 12, 1.2, 0.9, 0x928DB2)
        case .echobell: c.poly([(7, 3), (11, 3), (14, 12), (4, 12)], Ink.brass); c.rect(3, 12, 12, 2, Ink.brassHi); c.ellipse(9, 15, 1.8, 1.6, Ink.brassLo); c.rect(7, 5, 1, 6, Ink.brassHi); c.rect(8, 1, 2, 2, Ink.brassLo)
        case .starthread: c.rect(5, 2, 8, 2, 0xB98550); c.rect(5, 14, 8, 2, 0xB98550); c.rect(6, 4, 6, 10, 0xFFE27A); for y in [5, 8, 11] { c.rect(6, y, 6, 1, 0xF2B43C) }; c.line(12, 11, 16, 15, 0xFFE27A)
        }
        c.outline(Ink.dark); return c
    }

    // MARK: Visitors, standing on a 30 x 26 canvas with feet at the bottom

    static func visitor(_ v: Visitor, t: Double) -> PixelCanvas {
        let c = PixelCanvas(30, 26), hop = abs(sin(t * 2.4)) * 1.5
        func eyes(_ x: Int, _ y: Int, _ gap: Int) { let shut = t.truncatingRemainder(dividingBy: 3.1) < 0.14; for s in [0, gap] { if shut { c.rect(x + s, y + 1, 2, 1, Ink.dark) } else { c.rect(x + s, y, 2, 3, Ink.dark); c.set(x + s, y, 0xFFFFFF) } } }
        switch v {
        case .button:
            let g = sin(t * 2) * 1.2
            c.ellipse(16 + g, 22, 11, 2.8, 0xE9C9A0); c.ellipse(6 + g, 18, 4, 5, 0xE9C9A0); for x in [4.0, 8] { c.line(x + g, 14, x + g - 1, 9, 0xE9C9A0); c.rect(Int(x + g) - 2, 7, 2, 2, Ink.dark) }
            c.ellipse(18, 14, 8.5, 8.5, 0xC8506A); c.ellipse(18, 14, 6.4, 6.4, 0xE8809A); for (x, y) in [(15, 11), (19, 11), (15, 15), (19, 15)] { c.rect(x, y, 2, 2, 0x7A2A40) }; c.outline(Ink.dark); c.rect(Int(5 + g), 19, 3, 1, Ink.dark)
        case .fennel:
            let f = sin(t * 7) * 2.5
            for s in [-1.0, 1.0] { c.ellipse(15 + s * 8, 11 - f, 6, 5.5, 0xE9DCB8); c.ellipse(15 + s * 7, 18 - f * 0.5, 4, 3.6, 0xC9AE7C); c.ellipse(15 + s * 8, 11 - f, 2, 2, 0xB5533C); c.line(15 + s * 2, 7, 15 + s * 5, 2, 0x8A6142) }
            c.ellipse(15, 14, 4.6, 8, 0xF7EFD8); c.rect(11, 16, 8, 1, 0xC9AE7C); c.rect(11, 19, 8, 1, 0xC9AE7C); c.outline(Ink.dark); eyes(12, 9, 4)
        case .puddle:
            let y = 17 - hop
            c.ellipse(15, y + 1, 10, 7, 0x6DB56B); c.ellipse(15, y + 4, 7, 4, 0xE3F3C4); for s in [-1.0, 1.0] { c.ellipse(15 + s * 6, y - 6, 3.6, 3.6, 0x6DB56B); c.ellipse(15 + s * 8, 24, 4, 1.8, 0x458C58) }
            c.outline(Ink.dark); eyes(8, Int(y) - 7, 11); c.rect(11, Int(y), 8, 1, Ink.dark); c.set(10, Int(y) - 1, Ink.dark); c.set(19, Int(y) - 1, Ink.dark)
        case .dot:
            let y = 16 - hop
            c.ellipse(15, y, 9.5, 7.5, 0xE5483A); c.ellipse(7, y + 1, 4.5, 4.5, 0x3A2B3A); c.rect(15, Int(y) - 7, 1, 14, 0x8A2420); for (x, dy) in [(12.0, -3.0), (19, -3), (13, 2), (19, 3), (22, 0)] { c.ellipse(x, y + dy, 1.5, 1.5, 0x3A2B3A) }
            for x in [10, 15, 20] { c.rect(x, Int(y) + 7, 2, 3, 0x3A2B3A) }; c.outline(Ink.dark); c.rect(5, Int(y) - 1, 2, 2, 0xFFFFFF); c.rect(8, Int(y) - 1, 2, 2, 0xFFFFFF); c.rect(6, Int(y) + 3, 2, 1, 0xF2A3A0)
        }
        return c
    }

    /// The note left on the rug while Glim is travelling.
    static func gone(_ c: PixelCanvas, _ p: Place, left: Double) {
        c.rect(60, 78, 48, 30, Ink.dark); c.rect(61, 79, 46, 28, Ink.paper); c.rect(61, 105, 46, 2, Ink.paperLo); c.rect(82, 108, 4, 10, Ink.wood); c.text("GONE", 73, 83, Ink.dark)
        let m = Int((left / 60).rounded(.up)), s = m >= 60 ? "\(m / 60)H \(m % 60)M" : "\(m)M"; c.text(s, 61 + (46 - c.textWidth(s)) / 2, 94, Ink.red)
    }

    static func ball(_ a: Double) -> PixelCanvas {
        let c = PixelCanvas(22, 22); c.ellipse(11, 11, 8.5, 8.5, 0x2F8F9A)
        for k in 0..<3 { let q = a + Double(k) * 2.094; c.ellipse(11 + cos(q) * 5, 11 + sin(q) * 5, 2.6, 2.6, 0xFFE27A) }
        c.ellipse(11, 11, 2.2, 2.2, 0xFFF8E6); c.ellipse(7.5, 7, 1.8, 1.4, 0xBFF2F0); c.outline(Ink.dark); return c
    }

    // MARK: Tools for the second board, 29 x 31

    static func tool(_ k: Tool, _ s: PixelCanvas) {
        let steel: RGB = 0xB9C2CC, steelLo: RGB = 0x7C8794, cord: RGB = 0xE3C79A
        switch k {
        case .garden: s.rect(13, 1, 3, 3, Ink.brass); s.line(9, 12, 9, 6, 0x3F8F72, width: 2); s.line(9, 5, 19, 5, 0x3F8F72, width: 2); s.line(20, 5, 20, 12, 0x3F8F72, width: 2); s.rect(7, 12, 15, 14, 0x52A38C); s.rect(7, 12, 2, 14, 0x8AD6BC); s.rect(19, 12, 3, 14, 0x357A66); s.line(22, 21, 27, 13, 0x52A38C, width: 3); s.rect(25, 10, 4, 3, 0x8AD6BC); s.ellipse(14, 19, 2.4, 2.4, 0xFFE27A)
        case .cook: s.rect(13, 1, 3, 4, Ink.brass); s.line(6, 13, 14, 4, steelLo); s.line(23, 13, 15, 4, steelLo); s.rect(5, 13, 19, 12, 0x4A4F66); s.rect(5, 13, 2, 12, 0x7A8099); s.rect(4, 12, 21, 2, 0x7A8099); s.ellipse(14.5, 25, 9, 3, 0x4A4F66); s.ellipse(14.5, 12.5, 8, 2, 0xF2A24B); s.rect(10, 11, 2, 1, 0xFFE08A); s.rect(16, 12, 3, 1, 0xFFE08A)
        case .travel: s.rect(13, 0, 3, 6, 0x7E4D2B); s.rect(5, 8, 19, 18, 0xB5713F); s.rect(5, 8, 19, 7, 0x8A5436); s.rect(8, 14, 3, 5, Ink.brass); s.rect(18, 14, 3, 5, Ink.brass); s.rect(8, 19, 13, 6, 0xC98A55); s.rect(4, 4, 21, 5, 0x4A7C93); s.rect(4, 4, 21, 1, 0x86B4C6); s.rect(9, 4, 2, 5, 0x7E4D2B); s.rect(18, 4, 2, 5, 0x7E4D2B)
        case .tricks: s.rect(14, 0, 1, 5, cord); for i in 0..<60 { let a = Double(i) / 60 * 6.283; s.rect(Int(14 + cos(a) * 10), Int(16 + sin(a) * 10), 2, 2, i / 5 % 2 == 0 ? 0xE5483A : 0xFFF1D0) }; s.poly([(14.5, 10), (16, 14), (20, 14.5), (17, 17), (18, 21), (14.5, 19), (11, 21), (12, 17), (9, 14.5), (13, 14)], 0xFFD74F)
        case .wishes: s.rect(13, 1, 3, 3, cord); s.rect(9, 4, 11, 3, 0xB98550); s.rect(7, 7, 15, 19, 0xA9CBD8); s.rect(8, 7, 2, 18, 0xE6F6FA); for (x, y, col) in [(11, 19, RGB(0xFFD74F)), (16, 21, 0xF2A3B8), (14, 14, 0xFFD74F), (18, 15, 0xA9E0B8)] { s.rect(x, y - 1, 1, 3, col); s.rect(x - 1, y, 3, 1, col) }
        case .music: s.rect(14, 0, 1, 5, cord); s.rect(5, 11, 19, 14, 0x8A3A50); s.rect(5, 11, 19, 2, 0xC8687E); s.rect(5, 5, 19, 5, 0x6B2A3E); s.rect(8, 16, 13, 4, Ink.brass); for x in stride(from: 8, to: 21, by: 2) { s.rect(x, 16, 1, 4, Ink.brassLo) }; s.rect(24, 17, 3, 2, Ink.brass); s.rect(26, 13, 2, 5, Ink.brass); s.ellipse(27, 12, 1.6, 1.6, 0xD8503F)
        case .ball: s.rect(14, 0, 1, 8, cord); s.blit(ball(0.5), 4, 7)
        case .finds: s.rect(13, 1, 3, 3, Ink.brass); s.line(14, 4, 14, 12, 0x7E4D2B, width: 4); s.ellipse(14.5, 19, 9, 9, Ink.brass); s.ellipse(14.5, 19, 7, 7, 0xBFE3EA); s.ellipse(12, 16, 2.4, 2, 0xFFFFFF); s.rect(15, 20, 3, 3, 0x86BFC4); _ = steel
        default: break
        }
    }
}
