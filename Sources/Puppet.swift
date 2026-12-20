import Foundation

struct Particle {
    enum Kind { case heart, zed, spark, note, bubble, crumb, drop, smoke, flake }
    var kind: Kind, x: Double, y: Double, vx: Double, vy: Double, age = 0.0, life = 1.4, color: RGB = 0xFFFFFF

    func draw(_ c: PixelCanvas, _ ox: Double, _ oy: Double) {
        let px = Int(ox + x), py = Int(oy + y), a = min(1, (life - age) * 2.5)
        switch kind {
        case .heart:
            for (i, row) in [0b0110110, 0b1111111, 0b1111111, 0b0111110, 0b0011100, 0b0001000].enumerated() {
                for b in 0..<7 where row & (64 >> b) != 0 { c.set(px + b - 3, py + i - 3, i == 0 || b < 2 ? 0xFF9DB4 : 0xF2527D, a) }
            }
        case .zed:
            let n = age > 0.9 ? 5 : 4
            for i in 0..<n { c.set(px + i, py, color, a); c.set(px + i, py + n - 1, color, a); c.set(px + n - 1 - i, py + i, color, a) }
        case .spark: c.set(px, py, color, a); if age < life * 0.6 { for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] { c.set(px + dx, py + dy, color, a * 0.7) } }
        case .note: c.rect(px, py, 1, 5, color, a); c.rect(px, py, 3, 1, color, a); c.rect(px - 2, py + 4, 3, 2, color, a)
        case .bubble:
            for k in 0..<12 { let q = Double(k) * 0.5236; c.set(px + Int((cos(q) * 3).rounded()), py + Int((sin(q) * 3).rounded()), 0xCDEFFF, a) }
            c.set(px - 1, py - 1, 0xFFFFFF, a)
        case .crumb: c.rect(px, py, 2, 2, color, a)
        case .smoke: let r = 1.6 + age * 2.4; c.ellipse(ox + x, oy + y, r, r, color, a * 0.8); c.ellipse(ox + x - r * 0.3, oy + y - r * 0.3, r * 0.5, r * 0.5, 0xB9B5CC, a * 0.6)
        case .drop: c.set(px, py - 1, 0x8FD3FF, a); c.rect(px - 1, py, 3, 2, 0x8FD3FF, a)
        case .flake: c.set(px, py, 0xFFFFFF, a); for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] { c.set(px + dx, py + dy, 0xDDEEFF, a * 0.6) }
        }
    }
}

/// The pet as a performer. The room and the desktop each own one, and both react
/// to the same events, so Glim behaves consistently wherever you are looking.
final class Puppet {
    enum Act { case idle, eat(Food), refuse, happy, wash, evolve(Form), startle, sniff, trick(Trick, Bool), habit(Habit), purr, giggle, dizzy, crouch, splat, blasted, singed, ouch, stuck, shiver, dragged, brood }
    /// Which way his feet point. Off the ground he can be on a wall or the top of the screen.
    enum Stance { case up, rightWall, leftWall, roof }
    enum Gear { case balloon, parasol, flag }
    /// Things he holds out in front: dancing props, and one very hot sword.
    enum Held { case guitar, lighter, glowsticks, mic, katana }

    var t = Double.random(in: 0...50)
    var act = Act.idle, actAge = 0.0, actLength = 0.0, actSeed = 0.0
    var stance = Stance.up, gear: Gear?, sink = 0.0, mound = false, bat = false, cling = false, tall = 45.0
    /// Seconds of soot left on him. It comes off in a shake, or wears off.
    var soot = 0.0
    /// Paint on him, and how long it lasts.
    var tint: RGB?, tintLeft = 0.0
    /// How big he is, and how long until he's back to normal.
    var size = 1.0, smallLeft = 0.0, smallTo = 0.5
    /// Cycling through colours instead of one.
    var rainbow = false
    /// Seconds left holding still as a statue, how far a beam has lifted him, and how big his gum bubble is.
    var statue = 0.0, float = 0.0, gum = 0.0
    /// Where he is between beats while he dances to music (0 on the beat), and which beat it is.
    var groove: Double?, grooveCount = 0
    var held: Held?
    /// Seconds left singing, seconds left under a little rain cloud, and how dramatically he's lit (0 to 1).
    var singing = 0.0, rain = 0.0, moody = 0.0
    /// A lollipop in his mouth, for posing.
    var lolly = false
    /// The album he's dressed for (see Releases.swift), and how long the party hat stays on for a record's birthday.
    var era: Era?, partyLeft = 0.0
    /// Seconds left frozen solid.
    var ice = 0.0
    /// A face held for a moment, for slow blinks, squishes and staring contests. It wins over everything else.
    var face: (Eyes, Mouth)?, faceLeft = 0.0
    /// A little mark over his head (a sweat drop, a "!", a heart), held for a moment the same way.
    var markOn: Mark?, markLeft = 0.0
    private var iceT = 0.0
    private var wisp = 0.0
    var walking = false, stride = 0.0, flip = false
    var look = (0.0, 0.0)
    var squash = 0.0, squashV = 0.0
    var lift = 0.0, liftV = 0.0
    var dangling = false
    var particles: [Particle] = []
    private var zed = 0.0

    func start(_ a: Act, _ length: Double) { if case .purr = a, Thread.isMainThread { MainActor.assumeIsolated { Sound.shared.play(.purr) } }; act = a; actAge = 0; actLength = length; actSeed = .random(in: 0..<1); beat = 0 }
    private var beat = 0
    /// True the first time an act reaches beat n, however fast frames are coming.
    func once(_ n: Int) -> Bool { guard n > beat else { return false }; beat = n; return true }
    var busy: Bool { if case .idle = act { return false }; return true }
    func hop(_ v: Double = 62) { if lift <= 0 { liftV = v } }
    func burst(_ kind: Particle.Kind, _ n: Int, color: RGB = 0xFFE27A, y: Double = -24) {
        for _ in 0..<n {
            particles.append(Particle(kind: kind, x: .random(in: -14...14), y: y + .random(in: -8...8), vx: .random(in: -12...12),
                                      vy: .random(in: -26 ... -8), life: .random(in: 0.9...1.7), color: color))
        }
    }

    func react(_ e: PetEvent) {
        switch e {
        case .ate(let f, let loved): start(.eat(f), 2.4); if loved { burst(.heart, 6) }
        case .refused: start(.refuse, 1.2)
        case .petted: burst(.heart, 2, y: -34); squashV += 3.5; if case .idle = act { start(.happy, 0.9) }
        case .washed: start(.wash, 2.6)
        case .healed, .rekindled: start(.happy, 2); burst(.spark, 12); hop()
        case .hatched: start(.evolve(.egg), 3)
        case .evolved: break // the owner knows the old form and starts this itself
        case .woke: hop(40); start(.happy, 0.8)
        case .slept: break
        case .unlocked: burst(.spark, 10); hop()
        case .nibbled: start(.sniff, 2)
        case .trick(let k, let nailed): start(.trick(k, nailed), k.length + (nailed ? 0.2 : 0.9)); if k == .sparkle, nailed { burst(.spark, 18) }; if k == .dance { burst(.note, 4, color: 0xFFD74F) }
        case .departed, .wishReady: break
        case .returned: start(.happy, 2); burst(.heart, 6); hop()
        case .knock: if !busy { start(.startle, 1) }
        case .played: start(.happy, 1.6); burst(.note, 4, color: 0x7FE0CF)
        }
    }

    func update(_ dt: Double, mood: Mood) {
        t += dt; actAge += dt
        if actAge > actLength { act = .idle }
        if walking { stride += dt * 11 } else { stride = 0 }
        // A damped spring gives every landing and poke its jiggle.
        squashV += (-squash * 190 - squashV * 13) * dt; squash += squashV * dt
        squash = max(-0.6, min(0.9, squash))
        if lift > 0 || liftV > 0 {
            lift += liftV * dt; liftV -= 260 * dt
            if lift <= 0 { lift = 0; squashV += 5; liftV = 0 }
        }
        switch act {
        case .eat(let f): if Int(actAge * 8) != Int((actAge - dt) * 8) { particles.append(Particle(kind: .crumb, x: .random(in: 4...12), y: -14, vx: .random(in: -14...14), vy: -14, life: 0.7, color: SceneArt.crumb(f))) }
        case .wash: if Double.random(in: 0...1) < dt * 14 { burst(.bubble, 1, y: -16) }
        default: break
        }
        tintLeft -= dt; if tintLeft <= 0 { tint = nil; rainbow = false } else if rainbow { tint = JokeArt.hues[Int(t * 5) % JokeArt.hues.count] }
        smallLeft -= dt; size += ((smallLeft > 0 ? smallTo : 1) - size) * min(1, dt * 7)
        if statue > 0 { statue = max(0, statue - dt) }
        if faceLeft > 0 { faceLeft -= dt; if faceLeft <= 0 { face = nil } }
        if partyLeft > 0 { partyLeft -= dt }
        if markLeft > 0 { markLeft -= dt; if markLeft <= 0 { markOn = nil } }
        if singing > 0 { singing = max(0, singing - dt) }; if rain > 0 { rain = max(0, rain - dt); if Double.random(in: 0...1) < dt * 14 { particles.append(Particle(kind: .drop, x: .random(in: -11...11), y: -tall + 4, vx: 0, vy: 46, life: 0.45)) } }
        if ice > 0 { ice -= dt; if ice <= 0 { for _ in 0..<16 { particles.append(Particle(kind: .crumb, x: .random(in: -16...16), y: .random(in: -tall...(-4)), vx: .random(in: -70...70), vy: .random(in: -60...(-10)), life: 0.8, color: Bool.random() ? 0xCDEFFF : 0x8FD3FF)) }; start(.shiver, 1.6) } } else if statue <= 0 { iceT = t }
        if soot > 0 {
            soot -= dt; wisp -= dt; if soot <= 0 { dust() }
            if wisp <= 0 { wisp = .random(in: 0.12...0.3); particles.append(Particle(kind: .smoke, x: .random(in: -9...9), y: -tall + .random(in: -2...8), vx: .random(in: -5...5), vy: -20, life: 1, color: 0x7A7690)) }
        }
        if mood == .asleep || bat { zed += dt; if zed > 1.3 { zed = 0; particles.append(Particle(kind: .zed, x: 10, y: -32, vx: 5, vy: -9, life: 2, color: 0xC9D6FF)) } }
        if mood == .sick, Double.random(in: 0...1) < dt * 0.6 { particles.append(Particle(kind: .drop, x: 12, y: -34, vx: 2, vy: 8, life: 1)) }
        for i in particles.indices {
            particles[i].age += dt; particles[i].x += particles[i].vx * dt; particles[i].y += particles[i].vy * dt
            if particles[i].kind == .crumb { particles[i].vy += 90 * dt }
            if particles[i].kind == .flake { particles[i].x += sin(particles[i].age * 3 + particles[i].vx) * 10 * dt }
        }
        particles.removeAll { $0.age >= $0.life }
    }

    /// Off comes the soot.
    func dust() {
        soot = 0
        for _ in 0..<22 { particles.append(Particle(kind: .crumb, x: .random(in: -14...14), y: .random(in: -tall...(-6)), vx: .random(in: -60...60), vy: .random(in: -50...5), life: .random(in: 0.5...0.9), color: Bool.random() ? 0x35303F : 0x5B5568)) }
    }
    /// Black all over except the whites of his eyes.
    private func char(_ img: PixelCanvas, _ form: Form, _ s: Save, _ p: Pose, _ custom: PixelCanvas?) -> PixelCanvas {
        var q = p; q.eyes = p.eyes == .closed ? .wide : .closed
        let other = GlimArt.draw(form, s.coat, wear: form == .egg ? [] : s.worn, q, custom: custom), o = PixelCanvas(img.w, img.h)
        for i in 0..<img.px.count {
            let v = img.px[i]; guard v >> 24 > 0 else { continue }
            let rgb = v & 0xFFFFFF, light = Double((rgb >> 16 & 255) * 3 + (rgb >> 8 & 255) * 6 + (rgb & 255)) / 2550
            if v != other.px[i], v >> 24 == 255 {
                if rgb == 0x1B1533 { o.px[i] = 0xFFFF_F8E6; continue }
                if light > 0.5, p.eyes == .wide || p.eyes == .open { o.px[i] = 0xFF1B_1533; continue }
            }
            o.px[i] = (v & 0xFF00_0000) | mix(0x1C1824, mix(0x4B4557, rgb, 0.12), light)
        }
        return o
    }

    func pose(_ mood: Mood, grime: Double, focusing: Bool = false) -> Pose {
        var p = Pose(t: ice > 0 || statue > 0 ? iceT : t)
        p.walking = walking; p.stride = stride; p.flip = flip; p.squash = squash; p.lift = lift; p.dangling = dangling
        p.lookX = flip ? -look.0 : look.0; p.lookY = look.1
        p.glow = mood.glow; p.grime = grime
        let blink = t.truncatingRemainder(dividingBy: 3.7) < 0.13
        switch mood {
        case .radiant: p.mouth = t.truncatingRemainder(dividingBy: 9) < 3 ? .grin : .smile
        case .content: p.mouth = .smile
        case .hungry: p.mouth = t.truncatingRemainder(dividingBy: 4) < 2 ? .small : .flat
        case .bored: p.mouth = .flat
        case .tired: p.eyes = .sleepy; p.mouth = .flat
        case .grubby: p.mouth = .flat
        case .sick: p.eyes = .sad; p.mouth = .frown
        case .lonely: p.eyes = .sad; p.mouth = .flat
        case .asleep: p.eyes = .closed; p.mouth = .smile; p.squash += 0.28 + sin(t * 1.6) * 0.08; p.glowPower = 0.6
        case .dim: p.eyes = .closed; p.mouth = .flat; p.glowPower = 0.12
        }
        if blink, p.eyes == .open { p.eyes = .closed }
        if focusing, mood != .asleep { p.lookX = 0.6; p.lookY = 1; if p.mouth == .grin { p.mouth = .smile } }
        if dangling { p.eyes = .wide; p.mouth = .small; p.squash -= 0.3 }
        switch act {
        case .idle: break
        case .eat: p.eyes = .happy; p.mouth = .chew
        case .refuse: p.eyes = .closed; p.mouth = .flat; p.lookX = sin(actAge * 16) * 1.5
        case .happy: p.eyes = .happy; p.mouth = .grin; p.blush = true
        case .wash: p.eyes = .happy; p.mouth = .smile; p.grime = 0; p.squash += sin(actAge * 18) * 0.12
        case .evolve: p.eyes = .happy; p.glowPower = 1.6
        case .trick(let k, let nailed):
            let fallen = !nailed && actAge > k.length * 0.55
            p.eyes = fallen ? .dizzy : .happy; p.mouth = fallen ? .small : .grin; p.blush = true; p.walking = false
            if k == .sparkle, !fallen { p.glowPower = 1.6; p.glow = [0xFFE27A, 0x7FE0CF, 0xFF8FB0, 0xA79BF0][Int(actAge * 7) % 4] }
        case .startle: p.eyes = .wide; p.mouth = .small
        case .habit(let h): h.pose(&p, actAge, t)
        case .purr: p.eyes = .happy; p.mouth = .smile; p.blush = true; p.squash += 0.14 + sin(actAge * 30) * 0.03; p.lookX = sin(actAge * 4) * 0.5
        case .giggle: p.eyes = .happy; p.mouth = .grin; p.blush = true
        case .dizzy: p.eyes = .dizzy; p.mouth = .small
        case .splat: p.eyes = .dizzy; p.mouth = .flat; p.squash += 0.55
        case .crouch: p.eyes = .wide; p.mouth = .smile; p.squash += 0.5; p.lookX = 1
        case .blasted: p.eyes = .wide; p.mouth = .small; p.walking = false; p.squash = 0
        case .singed:
            p.eyes = actAge > 2.9 ? .closed : actAge.truncatingRemainder(dividingBy: 0.9) < 0.12 ? .closed : .wide; p.mouth = actAge > 0.9 && actAge < 1.4 ? .chew : .flat; p.lookX = 0; p.lookY = 0; p.glowPower = 0.15
            if actAge > 2.9 { p.squash += 0.15; p.lookX = sin(actAge * 45) * 2 }
        case .stuck: p.eyes = .wide; p.mouth = .frown; p.walking = false; p.lift += abs(sin(actAge * 12)) * 5; p.lookY = 1; p.lookX = flip ? -1 : 1; p.squash += sin(actAge * 30) * 0.06
        case .shiver: p.eyes = .closed; p.mouth = .frown; p.squash += sin(actAge * 60) * 0.05; p.blush = true
        case .dragged: p.eyes = .wide; p.mouth = .small; p.walking = true; p.lookX = 1
        case .brood: p.eyes = .open; p.mouth = .flat; p.walking = false; p.lookY = 1; p.lookX = 0.2; p.squash += 0.24
        case .ouch: p.eyes = .sad; p.mouth = .frown; p.walking = false; p.lift += abs(sin(actAge * 10)) * 7; p.lookY = 1
        case .sniff: p.eyes = .open; p.mouth = .chew; p.lookY = 1
        }
        p.lift += float
        if let g = groove, !walking, case .idle = act { // bobbing to the music
            p.squash += 0.1 * exp(-g * 6); p.lift += sin(g * .pi) * 2.2; p.lookX = grooveCount % 2 == 0 ? -0.7 : 0.7; p.lookY = 0
            p.mouth = grooveCount % 8 < 4 ? .smile : .grin; if grooveCount % 16 >= 12 { p.eyes = .happy }
            switch held { case .guitar: p.eyes = .closed; p.mouth = .grin; case .lighter: p.eyes = .happy; p.mouth = .smile; case .glowsticks: p.mouth = .grin; default: break }
        }
        if singing > 0 { p.mouth = Int(t * 5) % 3 == 0 ? .small : .grin; p.eyes = .happy }
        if statue > 0 { p.walking = false; p.squash = 0; p.mouth = .flat; p.eyes = .open }
        if ice > 0 { p.eyes = .wide; p.mouth = .small; p.walking = false; p.squash = 0; p.lift = 0 }
        if bat { p.eyes = .closed; p.mouth = .smile; p.squash += sin(t * 1.6) * 0.06 }
        if cling { p.eyes = .happy; p.mouth = .grin; p.blush = true }
        if gear != nil { p.dangling = true; if !busy { p.eyes = t.truncatingRemainder(dividingBy: 3.7) < 0.13 ? .closed : .open; p.mouth = .grin } }
        if let f = face { p.eyes = f.0; p.mouth = f.1 }
        if let m = markOn { p.mark = m }
        return p
    }

    /// Covered in paint, with his outline and eyes still showing.
    static func paint(_ img: PixelCanvas, _ col: RGB) -> PixelCanvas {
        let o = PixelCanvas(img.w, img.h)
        for i in 0..<img.px.count { let v = img.px[i]; guard v >> 24 > 0 else { continue }
            let rgb = v & 0xFFFFFF, light = Double((rgb >> 16 & 255) * 3 + (rgb >> 8 & 255) * 6 + (rgb & 255)) / 2550
            o.px[i] = (v & 0xFF00_0000) | (light < 0.16 || light > 0.93 ? rgb : mix(rgb, mix(mix(col, 0x000000, 0.45), mix(col, 0xFFFFFF, 0.35), light), 0.8)) }
        return o
    }
    /// A soft pool of darkness round him, warmer towards the fire on his right. It fades to nothing well
    /// inside his own window, so nothing gets cut off at the edges.
    static func shade(_ c: PixelCanvas, _ fx: Double, _ fy: Double, _ k: Double, _ t: Double) {
        let cx = fx + 4, cy = fy - 30, rx = 50.0, ry = 42.0, flick = 0.9 + 0.07 * sin(t * 17) + 0.05 * sin(t * 31.7)
        for y in max(0, Int(cy - ry))..<min(c.h, Int(cy + ry) + 1) { for x in max(0, Int(cx - rx))..<min(c.w, Int(cx + rx) + 1) {
            let dx = (Double(x) - cx) / rx, dy = (Double(y) - cy) / ry, d = (dx * dx + dy * dy).squareRoot(); guard d < 1 else { continue }
            let edge = 1 - d, fall = edge * edge * (3 - 2 * edge) // smooth all the way to the rim
            let fire = max(0, 1 - hypot(Double(x) - (fx + 19), (Double(y) - (fy - 14)) * 1.3) / 34) * flick
            c.px[y * c.w + x] = UInt32(min(255, k * fall * (0.93 - fire * 0.25) * 255)) << 24 | mix(0x0B0806, 0x6A3A14, fire * 0.9)
        } }
    }
    /// Lit by a fire off to his right: shadowy on the left, warm on the right.
    static func lit(_ img: PixelCanvas, _ k: Double) -> PixelCanvas {
        let o = PixelCanvas(img.w, img.h), mx = Double(img.w) / 2
        for y in 0..<img.h { for x in 0..<img.w { let v = img.px[y * img.w + x]; guard v >> 24 > 0 else { continue }
            let q = max(0, min(1, (Double(x) - mx + 12) / 26)), rgb = v & 0xFFFFFF
            o.px[y * img.w + x] = (v & 0xFF00_0000) | mix(rgb, mix(mix(rgb, 0x0C0906, 0.72), mix(rgb, 0xFFB060, 0.32), q), k) } }
        return o
    }
    /// Smaller, standing on the same spot.
    static func scale(_ img: PixelCanvas, _ k: Double) -> PixelCanvas {
        let o = PixelCanvas(img.w, img.h), mx = Double(img.w) / 2, fy = Double(GlimArt.footY)
        for y in 0..<img.h { for x in 0..<img.w { let sx = Int(mx + (Double(x) + 0.5 - mx) / k), sy = Int(fy + (Double(y) + 0.5 - fy) / k); if sx >= 0, sy >= 0, sx < img.w, sy < img.h { o.px[y * img.w + x] = img.px[sy * img.w + sx] } } }
        return o
    }

    /// Draws the sprite tilted around a point a little above the feet.
    static func turn(_ c: PixelCanvas, _ img: PixelCanvas, angle: Double, _ fx: Double, _ fy: Double, pivot: Double = 18) {
        let mid = Double(GlimArt.size) / 2, my = Double(GlimArt.footY) - pivot, ca = cos(-angle), sa = sin(-angle)
        for y in -20..<img.h + 20 { for x in -20..<img.w + 20 {
            let dx = Double(x) + 0.5 - mid, dy = Double(y) + 0.5 - my, sx = Int(floor(dx * ca - dy * sa + mid)), sy = Int(floor(dx * sa + dy * ca + my))
            guard sx >= 0, sy >= 0, sx < img.w, sy < img.h else { continue }
            let p = img.px[sy * img.w + sx]; if p >> 24 > 0 { c.set(Int(fx - mid) + x, Int(fy) - GlimArt.footY + y, p & 0xFFFFFF, Double(p >> 24) / 255) }
        } }
    }
    /// Exact quarter turns for walls and the top of the screen, so no pixel is lost.
    private func cling(_ c: PixelCanvas, _ img: PixelCanvas, _ fx: Double, _ fy: Double) {
        for y in 0..<img.h { for x in 0..<img.w {
            let p = img.px[y * img.w + x]; guard p >> 24 > 0 else { continue }
            let dx = x - GlimArt.size / 2, dy = y - GlimArt.footY
            let (ox, oy) = switch stance { case .rightWall: (dy, -dx); case .leftWall: (-dy, dx); case .roof: (-dx, -dy); case .up: (dx, dy) }
            c.set(Int(fx) + ox, Int(fy) + oy, p & 0xFFFFFF, Double(p >> 24) / 255)
        } }
        let (ox, oy): (Double, Double) = switch stance { case .rightWall: (-24, 24); case .leftWall: (24, 24); case .roof: (0, 56); case .up: (0, 0) }
        for q in particles { q.draw(c, fx + ox, fy + oy) }
    }

    /// Plays one frame of a trick by turning, squeezing and tossing the finished sprite.
    private func perform(_ c: PixelCanvas, _ img: PixelCanvas, _ k: Trick, _ nailed: Bool, _ fx: Double, _ fy: Double) {
        var angle = 0.0, wide = 1.0, up = 0.0, side = 0.0
        let q = min(1, actAge / k.length), cut = 0.55
        if nailed || q < cut {
            switch k {
            case .spin: wide = cos(q * 6 * .pi)
            case .boing: up = abs(sin(q * 3 * .pi)) * (12 + q * 18)
            case .tumble: angle = q * 4 * .pi; side = sin(q * 2 * .pi) * 18
            case .dance: side = sin(actAge * 9) * 4; angle = sin(actAge * 9) * 0.2; up = abs(sin(actAge * 9)) * 3
            case .sparkle: up = sin(q * .pi) * 6
            case .backflip: up = sin(q * .pi) * 30; let e = q * q * (3 - 2 * q); angle = -e * 2 * .pi
            }
        } else { angle = 1.35; side = 6; up = -3 } // flat on its face, and laughing about it
        let mid = Double(GlimArt.size) / 2, my = Double(GlimArt.footY) - 18, ca = cos(-angle), sa = sin(-angle)
        if abs(wide) < 0.12 { wide = wide < 0 ? -0.12 : 0.12 }
        for y in 0..<img.h + 16 { for x in 0..<img.w {
            let dx = (Double(x) + 0.5 - mid) / wide, dy = Double(y) + 0.5 - my
            let sx = Int(floor(dx * ca - dy * sa + mid)), sy = Int(floor(dx * sa + dy * ca + my))
            guard sx >= 0, sy >= 0, sx < img.w, sy < img.h else { continue }
            let p = img.px[sy * img.w + sx]; if p >> 24 > 0 { c.set(Int(fx + side - mid) + x, Int(fy - up) - GlimArt.footY + y, p & 0xFFFFFF, Double(p >> 24) / 255) }
        } }
    }

    /// Sprite plus particles, with the foot point at (fx, fy).
    func draw(_ c: PixelCanvas, _ s: Save, _ mood: Mood, custom: PixelCanvas?, fx: Double, fy: Double, focusing: Bool = false) {
        if moody > 0 { Puppet.shade(c, fx, fy, moody, t) }
        var form = s.form, flash = 0.0
        if case .evolve(let old) = act {
            let q = actAge / max(0.1, actLength)
            if q < 0.85, Int(q * q * 40) % 2 == 0 { form = old }
            flash = q < 0.85 ? q : (1 - q) / 0.15
        }
        let p = pose(mood, grime: max(0, (45 - s.clean) / 45), focusing: focusing)
        let dressed = Era.outfit(form == .egg ? [] : s.worn, era: form == .egg ? nil : era, party: partyLeft > 0 && form != .egg)
        var img = GlimArt.draw(form, s.coat, wear: dressed.wear, p, custom: custom, prop: dressed.prop)
        if soot > 0 { img = char(img, form, s, p, custom) }
        if statue > 0 { img = Puppet.paint(img, 0x9C9CAA) } else if let tint { img = Puppet.paint(img, tint) }
        if moody > 0 { img = Puppet.lit(img, moody) }
        if size < 0.98 { img = Puppet.scale(img, size) }
        if stance != .up { cling(c, img, fx, fy); return }
        if case .habit(let h) = act { Habits.draw(h, self, c, img, s, fx, fy, tall); for q in particles { q.draw(c, fx, fy) }; return }
        if case .giggle = act { // on his back, paddling
            Puppet.turn(c, img, angle: 1.35 + sin(actAge * 16) * 0.16, fx - 4, fy + 4); for q in particles { q.draw(c, fx, fy) }; return
        }
        if case .blasted = act { // head over heels
            Puppet.turn(c, img, angle: (flip ? -1 : 1) * actAge * 13, fx, fy); for q in particles { q.draw(c, fx, fy) }; return
        }
        if sink > 0 {
            if sink < tall + 22 { c.blit(img, Int(fx) - GlimArt.size / 2, Int(fy) - GlimArt.footY + Int(sink)) }
            for y in max(0, Int(fy))..<c.h { for x in 0..<c.w { c.px[y * c.w + x] = 0 } }
        }
        if mound {
            let l = PixelCanvas(c.w, c.h); for k in 0..<5 { let x = -14 + Double(k) * 7; l.ellipse(fx + x, fy - 1, 6, 4 + abs(sin(t * 15 + Double(k) * 1.3)) * 3 + (k == 2 ? 2 : 0), k % 2 == 0 ? 0x7A5638 : 0x946B47) }
            l.outline(Ink.dark); for y in max(0, Int(fy))..<c.h { for x in 0..<c.w { l.px[y * c.w + x] = 0 } }; c.blit(l, 0, 0)
        }
        if sink > 0 { for q in particles { q.draw(c, fx, fy) }; return }
        if let gear { drawGear(gear, c, fx, fy) }
        if case .trick(let k, let nailed) = act, actAge < actLength { perform(c, img, k, nailed, fx, fy); for q in particles { q.draw(c, fx, fy) }; return }
        if case .singed = act, actAge > 2.9 { c.blit(img, Int(fx + sin(actAge * 45) * 2.6) - GlimArt.size / 2, Int(fy) - GlimArt.footY); for q in particles { q.draw(c, fx, fy) }; return }
        c.blit(img, Int(fx) - GlimArt.size / 2, Int(fy) - GlimArt.footY, tint: flash > 0 ? 0xFFFFFF : nil, tintAmount: flash * 0.9)
        if let held { drawHeld(held, c, fx, fy) }
        if lolly { // a lollipop, stick out the side of his mouth
            let s = flip ? -1.0 : 1, x = fx + s * 3, y = fy - tall * 0.4 * size - lift, l = PixelCanvas(c.w, c.h)
            l.line(x, y, x + s * 5, y + 2, 0xF4F0E6); l.ellipse(x + s * 6.5, y + 2.5, 1.8, 1.8, 0xF2527D); l.set(Int(x + s * 6.5), Int(y + 2), 0xFFC2D4); c.blit(l, 0, 0)
        }
        if rain > 0 { // a little cloud of his own
            let y = fy - tall - 1 - lift, l = PixelCanvas(c.w, c.h)
            for (dx, r) in [(-7.0, 4.5), (0, 6.0), (7, 4.5)] { l.ellipse(fx + dx, y, r, r * 0.8, 0x9AA3B8) }; l.ellipse(fx - 1, y - 2, 4, 3, 0xB8C0D2); l.outline(0x4A5268); c.blit(l, 0, 0)
        }
        if case .eat(let f) = act, actAge < actLength * 0.85 {
            let icon = SceneArt.icon(f), eaten = Int(actAge / actLength * 14), side = flip ? -1.0 : 1.0
            let shown = PixelCanvas(icon.w, icon.h)
            for y in eaten..<icon.h { for x in 0..<icon.w { shown.px[y * icon.w + x] = icon.px[y * icon.w + x] } }
            c.blit(shown, Int(fx + side * 12) - 7, Int(fy) - 17)
        }
        if case .ouch = act { // one very red toe
            let x = fx + (flip ? -9 : 9), y = fy - 2 - abs(sin(actAge * 10)) * 7, r = 2.8 + sin(actAge * 14) * 0.9, l = PixelCanvas(c.w, c.h)
            l.ellipse(x, y, r, r, 0xF2452F); l.ellipse(x - 0.8, y - 0.8, 1, 1, 0xFFB7A5); l.outline(0x8E1F16); c.blit(l, 0, 0)
            for k in 0..<3 { let q = -0.9 + Double(k) * 0.7 + (flip ? -2.1 : 0), d = 6 + (actAge * 14).truncatingRemainder(dividingBy: 4); c.line(x + cos(q) * d, y + sin(q) * d, x + cos(q) * (d + 3), y + sin(q) * (d + 3), 0xFFE27A) }
        }
        if ice > 0 { // in a block of ice
            let w = 17.0 * size, h = (tall + 6) * size, l = PixelCanvas(c.w, c.h)
            l.rect(Int(fx - w), Int(fy - h), Int(w * 2), Int(h), 0x9FDDF2, 0.45); l.rect(Int(fx - w) + 2, Int(fy - h) + 2, 3, Int(h) - 8, 0xFFFFFF, 0.6); l.rect(Int(fx - w) + 6, Int(fy - h) + 2, 2, 5, 0xFFFFFF, 0.5)
            l.frame(Int(fx - w), Int(fy - h), Int(w * 2), Int(h), 0x2F5E7A); c.blit(l, 0, 0)
        }
        if gum > 0 { // a bubblegum bubble, getting bigger
            let r = 2 + gum * 9, x = fx + (flip ? -1 : 1) * (3 + r * 0.6), y = fy - tall * 0.47 * size - lift, l = PixelCanvas(c.w, c.h)
            l.ellipse(x, y, r, r, 0xF58BB4); l.ellipse(x - r * 0.35, y - r * 0.35, r * 0.25, r * 0.2, 0xFFD3E4); l.outline(0x8E2F57); c.blit(l, 0, 0)
        }
        if case .dizzy = act { for k in 0..<3 { let w = actAge * 5 + Double(k) * 2.094; Particle(kind: .spark, x: cos(w) * 15, y: -tall - 1 + sin(w) * 4, vx: 0, vy: 0, color: 0xFFE27A).draw(c, fx, fy) } }
        for q in particles { q.draw(c, fx, fy) }
    }
    private func drawHeld(_ h: Held, _ c: PixelCanvas, _ fx: Double, _ fy: Double) {
        let l = PixelCanvas(c.w, c.h), light = PixelCanvas(c.w, c.h), bob = lift
        func paw(_ l: PixelCanvas, _ x: Double, _ y: Double) { l.ellipse(x, y, 3, 2.8, 0x2A2440); l.ellipse(x, y, 2, 1.8, 0x7E6FD8) }
        switch h {
        case .guitar: // an air guitar, strummed
            let s = sin(t * 14) * 1.2, y = fy - 12 - bob
            l.line(fx + 3, y - 3 + s, fx + 19, y - 12 + s, 0x8A6142, width: 2); l.rect(Int(fx) + 18, Int(y - 15 + s), 4, 3, 0x5A3820)
            l.ellipse(fx - 1, y + s, 6.5, 5, 0xE5483A); l.ellipse(fx + 3, y - 1 + s, 3.5, 3, 0xE5483A); l.ellipse(fx, y + 1 + s, 2.2, 1.6, 0xFFFDF4); l.line(fx - 3, y + 2 + s, fx + 18, y - 11 + s, 0xD9D2C6)
            l.ellipse(fx - 2, y - 3 + s * 3, 2.6, 2.4, 0xFFFDF4)
        case .lighter: // held up high, swaying
            let x = fx + 13 + sin(t * 1.6) * 3, y = fy - tall - 2 - bob, f = sin(t * 21) * 0.8
            l.rect(Int(x) - 1, Int(y), 4, 6, 0x3E7CC9); l.rect(Int(x) - 1, Int(y), 4, 1, 0xC4CCD6)
            light.poly([(x - 1, y - 1), (x + 0.5 + f, y - 7), (x + 2.5, y - 1)], 0xFFB347); light.poly([(x, y - 1), (x + 0.6 + f, y - 4.5), (x + 1.6, y - 1)], 0xFFF4C8)
            light.glow(x + 1, y - 3, 12, 0xFFB347, 0.35); l.line(fx + 9, fy - 15 - bob, x, y + 5, 0xFFFDF4, width: 1)
        case .glowsticks:
            for (k, col) in ([0x7CFF6B, 0xFF5BD6] as [RGB]).enumerated() {
                let side = k == 0 ? -1.0 : 1, a = sin(t * 8 + Double(k) * 3) * 0.9 - 0.4, x = fx + side * 13, y = fy - 16 - bob
                let ex = x + side * cos(a) * 4, ey = y - sin(a) * 6 - 12; light.glow((x + ex) / 2, (y + ey) / 2, 13, col, 0.45); light.line(x, y, ex, ey, col, width: 3); light.line(x, y, ex, ey, 0xFFFFFF, 0.6)
            }
        case .mic:
            let s = flip ? -1.0 : 1, mx = fx + s * 7, my = fy - tall * 0.44 - bob
            l.line(fx + s * 10, fy - 9 - bob, mx + s * 1.5, my + 3, 0x2A2A33, width: 3); l.ellipse(mx, my, 3.2, 3.2, 0x5A6170); for k in -1...1 { l.set(Int(mx) + k, Int(my), 0x8E99A8); l.set(Int(mx), Int(my) + k, 0x8E99A8) }; l.set(Int(mx) - 1, Int(my) - 2, 0xD8DEE8)
            if flip { l.outline(Ink.dark); c.blit(l, 0, 0); return }
        case .katana: // on his right, point on the floor, on fire
            let x = fx + 19, top = fy - tall - 6, hand = fy - tall * 0.62, guardY = fy - tall * 0.55, tip = fy + 4, len = tip - guardY
            l.line(x + 1.5, top, x + 0.8, guardY - 1, 0x2A2420, width: 3); for k in 0..<6 { let y = top + 2 + Double(k) * (guardY - top - 3) / 6; l.set(Int(x + 1), Int(y), 0x7A6A50); l.set(Int(x + 2), Int(y + 1), 0x7A6A50) }
            l.ellipse(x + 0.8, guardY, 3.6, 1.4, 0xC9A04A); paw(l, x - 1, hand)
            c.line(x + 0.6, guardY + 1, x - 1, tip, 0x3A3C46, width: 2); c.line(x + 1.4, guardY + 1, x, tip, 0xB4BAC8)
            for i in 0..<Int(len) {
                let y = guardY + 1 + Double(i), q = Double(i) / len, bx = x + 0.6 - 1.6 * q
                let body = 3 + 5 * sin(q * .pi) + 1.5 * (1 - q), w = body * (0.7 + 0.3 * sin(t * 15 + Double(i) * 0.8) + 0.2 * sin(t * 27 + Double(i) * 1.9))
                let lean = sin(t * 9 + Double(i) * 0.45) * 2.4
                light.line(bx - w * 0.75, y, bx + w * 1.05 + lean, y - 2.5 - abs(lean), 0xE8532B, 0.8)
                light.line(bx - w * 0.5, y, bx + w * 0.7 + lean * 0.6, y - 1.5, 0xFF9A3A, 0.9)
                light.line(bx - w * 0.22, y, bx + w * 0.32, y - 0.5, 0xFFE7A8)
            }
            for k in 0..<3 { let ph = (t * 1.6 + Double(k) / 3).truncatingRemainder(dividingBy: 1); light.ellipse(x + 3 + sin(t * 3 + Double(k) * 2) * 3, guardY - 2 - ph * 12, 1.2 * (1 - ph), 1.6 * (1 - ph), 0xFFC873, 1 - ph) }
            light.glow(x, (guardY + tip) / 2, 44, 0xFFA84A, 0.48); light.ellipse(x, tip, 12, 2.4, 0xFFC873, 0.5)
        }
        if flip, h != .katana, h != .glowsticks { // props face the way he does
            let m = PixelCanvas(c.w, c.h), m2 = PixelCanvas(c.w, c.h), cx = Int(fx * 2)
            for y in 0..<c.h { for x in 0..<c.w where cx - x >= 0 && cx - x < c.w { m.px[y * c.w + x] = l.px[y * c.w + cx - x]; m2.px[y * c.w + x] = light.px[y * c.w + cx - x] } }
            m.outline(Ink.dark); c.blit(m, 0, 0); c.blit(m2, 0, 0); return
        }
        l.outline(Ink.dark); c.blit(l, 0, 0); c.blit(light, 0, 0)
    }
    private func drawGear(_ g: Gear, _ c: PixelCanvas, _ fx: Double, _ fy: Double) {
        let l = PixelCanvas(c.w, c.h), sway = sin(t * 1.5) * 3
        switch g {
        case .balloon:
            let x = fx + 8 + sway, y = max(13, fy - tall - 25)
            c.line(fx + 9, fy - 14, x, y + 11, 0xFFF8E6); l.ellipse(x, y, 9, 10.5, 0xE5483A); l.ellipse(x - 3, y - 4, 2.4, 3, 0xFFB09C); l.poly([(x - 2, y + 13), (x + 2, y + 13), (x, y + 9)], 0xB5332A)
        case .flag:
            let x = fx + 12, y = max(12, fy - tall - 16), wave = sin(t * 9)
            c.line(x, fy - 12, x, y, 0x8A6142, width: 2); l.poly([(x + 1, y), (x + 15, y + 2 + wave * 2), (x + 13, y + 6 + wave), (x + 15, y + 10 + wave * 2), (x + 1, y + 9)], 0xE5483A); l.ellipse(x + 7, y + 5, 2, 2, 0xFFE27A); c.ellipse(x, y - 1, 1.6, 1.6, 0xFFD74F)
        case .parasol:
            let x = fx + 2, y = max(12, fy - tall - 10)
            c.line(fx + 9, fy - 14, x, y, 0x4E8A4D, width: 2); l.poly([(x - 25, y + 4), (x - 17, y - 5), (x, y - 9), (x + 17, y - 5), (x + 25, y + 4), (x + 12, y + 1), (x, y + 3), (x - 12, y + 1)], 0x66B155); l.line(x, y - 8, x, y + 2, 0x8FD07A, width: 2); l.line(x, y - 4, x + 16, y - 2, 0x8FD07A); l.line(x, y - 4, x - 16, y - 2, 0x8FD07A)
        }
        l.outline(Ink.dark); c.blit(l, 0, 0)
    }
}
