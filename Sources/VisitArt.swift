import Foundation

/// The little things that drop by his desktop. Small ones are 40 x 40, drawn round the middle;
/// the flying saucer and the shooting star use a 130 x 130 sky.
enum VisitArt {
    private static func facing(_ c: PixelCanvas, _ left: Bool) -> PixelCanvas { guard left else { return c }; let o = PixelCanvas(c.w, c.h); o.blit(c, 0, 0, flip: true); return o }

    /// A round little bird, facing right. Its feet are at y 27.
    static func bird(_ t: Double, flying: Bool, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), bob = flying ? sin(t * 9) * 1.5 : 0, y = 21 + bob
        c.ellipse(19, y, 6, 5, 0x6FA8DC); c.ellipse(20, y + 2, 4, 3, 0xEAF4FF); c.ellipse(24, y - 3, 3.5, 3.4, 0x6FA8DC)
        c.poly([(27, y - 4), (31, y - 3), (27, y - 2)], 0xF2A53D); c.set(25, Int(y) - 4, Ink.dark)
        c.poly([(13, y - 1), (9, y - 3), (10, y + 1)], 0x4F86BA)
        if flying { let w = sin(t * 30) * 5; c.poly([(16, y - 2), (20, y - 2), (17, y - 4 - w)], 0x4F86BA) } else { c.ellipse(17, y, 3.5, 2.4, 0x4F86BA); c.line(18, y + 4, 18, 27, 0xF2A53D); c.line(21, y + 4, 21, 27, 0xF2A53D) }
        c.outline(Ink.dark); return facing(c, left)
    }
    /// A snail, heading right. Sits on y 28.
    static func snail(_ t: Double, left: Bool, zoom: Bool = false) -> PixelCanvas {
        let c = PixelCanvas(40, 40), s = zoom ? 0 : sin(t * 3) * 0.8
        c.poly([(8, 28), (31 + s, 28), (33 + s, 25), (30 + s, 23), (12, 24)], 0xC9B48A)
        c.line(29 + s, 24, 31 + s, 18, 0xC9B48A); c.line(31 + s, 24, 34 + s, 19, 0xC9B48A); c.set(Int(31 + s), 17, Ink.dark); c.set(Int(34 + s), 18, Ink.dark)
        c.ellipse(18, 19, 8, 7.5, 0xB5713E); c.ellipse(18, 19, 5.5, 5, 0xD08B4E); c.ellipse(18.5, 19.5, 2.8, 2.6, 0xB5713E); c.ellipse(19, 20, 1.2, 1.1, 0xE9B07A)
        c.outline(Ink.dark)
        if zoom { for k in 0..<3 { c.line(1, 20 + Double(k) * 3, 6, 20 + Double(k) * 3, 0xFFFFFF) } }
        return facing(c, left)
    }
    static func coin(_ spin: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), w = max(1, abs(cos(spin)) * 6)
        c.ellipse(20, 20, w, 6, 0xF2C14E); if w > 3 { c.ellipse(20, 20, w - 2, 4, 0xFFD97A); c.rect(19, 17, 2, 6, 0xD9A23A) }
        c.outline(0x7A5A1E); return c
    }
    static func cookie() -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 20, 6.5, 6, 0xD9A066); c.ellipse(19, 19, 5, 4.5, 0xE7B57D)
        for (x, y) in [(17, 17), (22, 19), (18, 22), (21, 15)] { c.rect(x, y, 2, 2, 0x5A3820) }
        c.outline(Ink.dark); return c
    }
    /// A wrapped box, or the same box open with whatever was inside.
    static func present(open: Bool, inside: Int, t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        if open, inside == 1 { // a boxing glove on a spring
            let up = min(1, t * 6) * 16; for k in 0..<5 { let y = 22 - Double(k) * up / 5; c.line(17, y, 23, y - up / 10, 0xB9C2CC) }
            c.ellipse(20, 20 - up, 5, 4.5, 0xD8402F); c.ellipse(17, 19 - up, 2, 2, 0xD8402F); c.rect(17, Int(23 - up), 6, 2, 0xFFFDF4)
        }
        c.rect(12, 21, 16, 10, 0x8E6BD1); c.rect(19, 21, 2, 10, 0xFFD74F)
        if open { c.poly([(10, 21), (12, 15), (18, 17), (17, 21)], 0x7A58BE) } else { c.rect(11, 18, 18, 4, 0xA582E6); c.rect(19, 18, 2, 4, 0xFFD74F); c.ellipse(17, 16, 2.6, 1.8, 0xFFD74F); c.ellipse(23, 16, 2.6, 1.8, 0xFFD74F) }
        c.outline(Ink.dark); return c
    }
    static func sock() -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(18, 10, 6, 12, 0xE5483A); c.ellipse(18, 23, 6, 3.6, 0xE5483A); c.rect(18, 10, 6, 2, 0xFFFDF4); c.rect(18, 15, 6, 2, 0xFFFDF4); c.outline(Ink.dark); return c
    }
    static func cake() -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(13, 18, 14, 8, 0xF6C6D0); c.rect(13, 18, 14, 3, 0xFFFDF4); c.rect(19, 13, 2, 5, 0x6FA8DC); c.ellipse(20, 12, 1.2, 1.8, 0xFFB347); c.outline(Ink.dark); return c
    }
    /// A tiny buzzing fly.
    static func fly(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.rect(18, 20, 4, 3, 0x2B2B33); c.set(22, 21, 0x2B2B33); let w = sin(t * 60) > 0
        c.rect(17, w ? 17 : 18, 3, 2, 0xDDEEFF, 0.85); c.rect(20, w ? 17 : 18, 3, 2, 0xDDEEFF, 0.85); return c
    }
    /// A frog, facing right, crouched or mid-hop. Sits on y 28.
    static func frog(_ t: Double, hopping: Bool, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(40, 40), y = hopping ? 24.0 : 25
        c.ellipse(19, y, 8, hopping ? 5 : 4.5, 0x66B155); c.ellipse(20, y + 1.5, 5, 2.4, 0xCFE8A6)
        c.ellipse(22, y - 4.5, 2.4, 2.4, 0x66B155); c.ellipse(16, y - 4.5, 2.4, 2.4, 0x66B155); c.set(22, Int(y) - 5, Ink.dark); c.set(16, Int(y) - 5, Ink.dark)
        c.line(24, y + 1, 26, y + 1, Ink.dark)
        if hopping { c.line(12, y + 2, 7, y + 5, 0x4E8A4D, width: 2) } else { c.ellipse(12, 27, 3, 1.5, 0x4E8A4D); c.ellipse(26, 27, 3, 1.5, 0x4E8A4D) }
        c.outline(Ink.dark); return facing(c, left)
    }
    /// A tumbleweed, turned by `a`.
    static func tumbleweed(_ a: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        for k in 0..<24 { let q = a + Double(k) * 0.26; c.set(Int(20 + cos(q) * 8.5), Int(20 + sin(q) * 8.5), k % 3 == 0 ? 0x8A6A3A : 0xA8804A) }
        for k in 0..<12 { let q = a + Double(k) * 0.7, r = 7.0 + Double(k % 3); c.line(20 + cos(q) * r, 20 + sin(q) * r, 20 + cos(q + 2.4) * r, 20 + sin(q + 2.4) * r, k % 2 == 0 ? 0xA8804A : 0xC9A06A) }
        return c
    }
    /// A friendly sheet ghost. `wave` raises an arm, `boo` opens its mouth.
    static func ghost(_ t: Double, boo: Bool, wave: Bool, alpha: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), y = 18 + sin(t * 2.4) * 1.5
        c.ellipse(20, y, 8, 8, 0xF4F6FF); c.rect(12, Int(y), 17, 9, 0xF4F6FF)
        for k in 0..<4 { let wob = (Int(t * 4) + k) % 2 == 0 ? 9.0 : 10; c.ellipse(14 + Double(k) * 4.3, y + wob, 2.2, 2, 0xF4F6FF) }
        if wave { c.ellipse(29, y - 1 + sin(t * 12) * 2, 2.4, 2.4, 0xF4F6FF) }
        c.rect(16, Int(y) - 2, 2, 3, Ink.dark); c.rect(22, Int(y) - 2, 2, 3, Ink.dark)
        if boo { c.ellipse(20, y + 4, 2, 2.4, Ink.dark) } else { c.rect(19, Int(y) + 3, 3, 1, Ink.dark) }
        c.outline(0x8C93B8)
        guard alpha < 1 else { return c }; let o = PixelCanvas(40, 40); o.blit(c, 0, 0, alpha: alpha); return o
    }
    /// The saucer at the top of a 130 x 130 sky, with its beam reaching to the bottom.
    static func ufo(_ t: Double, beam: Double) -> PixelCanvas {
        let c = PixelCanvas(130, 130), y = 16.0
        c.ellipse(65, y - 4, 9, 7, 0x9FDDF2); c.ellipse(62, y - 7, 3, 2, 0xF2FCFF)
        c.ellipse(65, y + 1, 22, 5.5, 0x8E99A8); c.ellipse(65, y - 0.5, 21, 3.4, 0xC4CCD6)
        for k in 0..<5 { let on = (Int(t * 6) + k) % 2 == 0; c.ellipse(49 + Double(k) * 8, y + 2, 1.5, 1.2, on ? 0xFFE27A : 0xF2703D) }
        let o = PixelCanvas(130, 130); o.blit(c, 0, 0); o.outline(Ink.dark)
        if beam > 0 { for row in Int(y + 7)..<130 { let q = Double(row - Int(y)) / 114, w = 6 + q * 24; o.rect(Int(65 - w), row, Int(w * 2), 1, 0xC8FF9A, beam * (0.42 - q * 0.18)) } }
        return o
    }
    /// A shooting star in a 130 x 130 sky, its tail streaming back along `heading`.
    static func star(_ t: Double, left: Bool) -> PixelCanvas {
        let c = PixelCanvas(130, 130), dx = left ? 1.0 : -1, dy = -0.3
        for k in 0..<40 { let q = Double(k), a = 1 - q / 40; c.rect(Int(65 + dx * q * 1.4), Int(65 + dy * q * 1.4), 2, 2, k < 8 ? 0xFFF8D6 : 0xFFD74F, a * 0.8) }
        for (x, y) in [(0, -3), (0, 3), (-3, 0), (3, 0)] { c.set(65 + x, 65 + y, 0xFFFFFF) }
        c.ellipse(65.5, 65.5, 2.2, 2.2, 0xFFFFFF); return c
    }
}
