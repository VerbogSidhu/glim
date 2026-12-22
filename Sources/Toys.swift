import AppKit

/// Toys loose on the desktop: a bouncy ball, a ball of yarn, bubbles, a trampoline on the Dock and, in winter, snow.
/// They fall, roll and bounce off the screen edges and the tops and sides of windows, and Glim plays with them when he's free.
/// You can pick any of them up and throw it. Only window outlines are used, never titles or contents.
@MainActor final class Toys: NSObject {
    enum Kind: String, CaseIterable {
        case bouncy, yarn, bubbles, trampoline, snowball, fight
        var title: String { switch self { case .bouncy: "Bouncy ball"; case .yarn: "Ball of yarn"; case .bubbles: "Blow bubbles"; case .trampoline: "Trampoline"; case .snowball: "Roll a snowball"; case .fight: "Snowball fight!" } }
    }
    enum Sort { case bouncy, yarn, bubble, tramp, snow, snowman, shot }
    /// One thing on the screen. Positions are screen points; `pos` is the middle, except the trampoline and snowman, which stand on it.
    final class Toy {
        let sort: Sort, sprite: ToySprite
        var pos: CGPoint, vel = CGVector.zero, r: Double, spin = 0.0, age = 0.0, life = 0.0, still = 0.0, down = false, held = false
        var yarn = 1.0, sag = 0.0, sagV = 0.0, popAt: Double?, drawnAt = CGPoint(x: -9999, y: 0), look = -1.0, trail: [(CGPoint, Double)] = []
        init(_ s: Sort, _ p: CGPoint, r: Double, sprite: ToySprite) { sort = s; pos = p; self.r = r; self.sprite = sprite }
    }
    private unowned let d: DesktopPet
    private var p: Puppet { d.puppet }
    private var now: Double { d.now }
    private(set) var toys: [Toy] = []
    /// Sitting on the window you're typing in, and noticing which app you're in. See Perch.swift.
    private(set) lazy var perch = Perch(d)
    private var walls: [CGRect] = [], scanIn = 0.0, chase: Toy?, restUntil = 3.0, fun = 0, budget = 8, saidAt: [Sort: Double] = [:]
    private var bounces = 0, wasAir = false, lastVy = 0.0, trampLeft = 0, trampNext = 60.0, tangled = 0.0, rewinding = 0.0, fightLeft = 0, fightNext = 0.0, nextFight = 900.0, pushWay = 0.0
    private let tangle = Sprite(120)
    private static let g = 1500.0
    init(_ d: DesktopPet) { self.d = d }

    var any: Bool { !toys.isEmpty }
    /// Anything that isn't just lying there.
    var moving: Bool { tangled > 0 || rewinding > 0 || fightLeft > 0 || chase != nil || toys.contains { moves($0) || $0.vel.dx != 0 } }
    var tramp: Toy? { toys.first { $0.sort == .tramp } }
    static var snowing: Bool { Weatherman.fresh?.sky == .snow || DesktopPet.twisty }
    static var wintry: Bool { snowing || Days.season(Date()) == .winter }
    private func roll(_ c: Double) -> Bool { DesktopPet.twisty || Double.random(in: 0...1) < c }
    private func face(_ e: Eyes, _ m: Mouth, _ s: Double = 0.6) { p.face = (e, m); p.faceLeft = s }
    /// Talks about a toy now and then, not every touch.
    private func say(_ s: Sort, _ lines: [String], _ chance: Double = 0.35, gap: Double = 7) { guard now - (saidAt[s] ?? -99) > gap, roll(chance) else { return }; saidAt[s] = now; d.say(lines) }
    private var head: Double { p.tall * DesktopPet.scale * p.size }

    // MARK: Putting toys out

    func give(_ k: Kind) {
        guard d.showing else { return }
        let m = d.spot, f = d.floorFrame ?? NSScreen.main?.visibleFrame ?? .zero, side: Double = m.x < f.midX ? 1 : -1
        func x(_ off: Double) -> Double { max(f.minX + 60, min(f.maxX - 60, m.x + side * off)) }
        restUntil = now + 0.8; fun = 0; budget = .random(in: 6...12)
        switch k {
        case .bouncy:
            put(.bouncy, CGPoint(x: x(140), y: m.y + 300), r: 12, v: CGVector(dx: side * -120, dy: 100))
            d.say(["A BOUNCY BALL! It's a real one. I checked.", "Boing boing boing! Mine?", "It's so bouncy! Look at it GO."])
        case .yarn:
            put(.yarn, CGPoint(x: x(150), y: m.y + 260), r: 14, v: CGVector(dx: side * -60, dy: 0))
            d.say(["YARN. *pupils go huge*", "A ball of yarn! I must... bat it.", "Ooooh string."])
        case .bubbles:
            p.start(.habit(.bubbles), 3.4); d.wait(3.4)
            for i in 0..<9 { d.later(0.35 * Double(i) + 0.3) { [self] in blow() } }
            d.say(["Bubbles! Pop them before I do.", "*blows very carefully*", "Bubble time! Don't pop them all. Okay, pop them all."])
        case .trampoline:
            toys.filter { $0.sort == .tramp }.forEach(remove)
            put(.tramp, CGPoint(x: x(170), y: f.minY), r: 52)
            trampLeft = .random(in: 5...8); trampNext = now + 0.6
            d.say(["A TRAMPOLINE?! Best day ever.", "Boing time! Stand back!", "Watch me watch me watch me"])
        case .snowball:
            guard Self.wintry else { d.say(["No snow. Can't make a snowball out of nothing."]); return }
            toys.filter { $0.sort == .snow }.forEach(remove)
            put(.snow, CGPoint(x: x(70), y: f.minY + 7), r: 7)
            d.say(["Let's roll a big one!", "Snowball! It's going to be HUGE.", "Bigger... bigger... *pushes*"])
        case .fight: startFight()
        }
    }
    @discardableResult private func put(_ s: Sort, _ at: CGPoint, r: Double, v: CGVector = .zero) -> Toy {
        let size: (Double, Double) = switch s { case .tramp: (128, 64); case .snowman: (80, 112); default: (80, 80) }
        let t = Toy(s, at, r: r, sprite: ToySprite(size.0, size.1, low: s == .tramp)); t.vel = v
        t.life = s == .bubble ? .random(in: 9...16) : s == .shot ? 6 : s == .snowman ? 300 : 0
        t.sprite.grab = { [unowned self, unowned t] in guard t.sort != .bubble, t.popAt == nil else { return }; t.held = true; t.trail = []; t.still = 0; chase = chase === t ? nil : chase }
        t.sprite.drag = { [unowned self, unowned t] in guard t.held else { return }; let m = NSEvent.mouseLocation; t.pos = t.sort == .tramp ? CGPoint(x: m.x, y: t.pos.y) : m; t.trail.append((m, now)); t.trail.removeAll { now - $0.1 > 0.12 } }
        t.sprite.drop = { [unowned t] in
            guard t.held else { return }; t.held = false; t.vel = .zero
            if t.sort != .tramp, let a = t.trail.first, let b = t.trail.last, b.1 - a.1 > 0.02 { let k = 1 / (b.1 - a.1); t.vel = CGVector(dx: max(-2200, min(2200, (b.0.x - a.0.x) * k)), dy: max(-1400, min(2000, (b.0.y - a.0.y) * k))) }
            if t.sort == .tramp, let f = NSScreen.screens.first(where: { $0.frame.minX <= t.pos.x && t.pos.x < $0.frame.maxX })?.visibleFrame { t.pos.y = f.minY }
        }
        toys.append(t); scanIn = 0; return t
    }
    private func blow() {
        guard d.showing else { return }
        let dir: Double = p.flip ? -1 : 1, at = CGPoint(x: d.spot.x + dir * 40, y: d.spot.y + head * 0.55)
        put(.bubble, at, r: .random(in: 7...15), v: CGVector(dx: dir * .random(in: 50...170), dy: .random(in: 10...90))).spin = .random(in: 0...6)
        if toys.filter({ $0.sort == .bubble }).count > 24, let old = toys.first(where: { $0.sort == .bubble && $0.popAt == nil }) { pop(old) }
    }
    private func remove(_ t: Toy) { t.sprite.hide(); toys.removeAll { $0 === t }; if chase === t { chase = nil } }
    func tidy() { toys.forEach { $0.sprite.hide() }; toys = []; chase = nil; tangle.hide(); tangled = 0; fightLeft = 0 }
    /// Hides everything while he's away, and brings it back after.
    func tuck(_ out: Bool) { if !out { toys.forEach { $0.sprite.hide() }; tangle.hide() } else { toys.forEach { $0.drawnAt = CGPoint(x: -9999, y: 0) } } }

    // MARK: Every frame

    func update(_ dt: Double, _ m: CGPoint) {
        perch.update(dt)
        trampoline(dt); snowFight(dt)
        guard !toys.isEmpty else { return }
        scanIn -= dt; if scanIn <= 0 { scanIn = toys.contains(where: moves) ? 0.25 : 1.2; scan() }
        for t in toys {
            t.age += dt
            if let a = t.popAt { if now - a > 0.18 { remove(t) } else { paint(t) }; continue }
            if t.life > 0, t.age > t.life { if t.sort == .snowman { remove(t) } else { pop(t) }; continue }
            if !t.held { switch t.sort { case .bubble: float(t, dt, m); case .tramp, .snowman: break; default: fly(t, dt) } }
            if t.sort == .tramp { t.sagV += (-t.sag * 320 - t.sagV * 10) * dt; t.sag = max(-0.3, min(1, t.sag + t.sagV * dt)) }
            if t.sort == .shot, t.popAt == nil, hypot(m.x - t.pos.x, m.y - t.pos.y) < 34 { hit(t); continue }
            paint(t)
            t.sprite.reach(m, t.sort == .tramp ? CGRect(x: t.pos.x - 52, y: t.pos.y, width: 104, height: 34) : CGRect(x: t.pos.x - t.r - 4, y: t.pos.y - t.r - 4, width: t.r * 2 + 8, height: t.r * 2 + 8), t.sort != .bubble && t.sort != .shot && t.sort != .snowman)
        }
        bonks()
        if tangled > 0 { tangled -= dt; tangle.draw(ToyArt.tangle(now), at: CGPoint(x: d.spot.x, y: d.spot.y + head * 0.4)); if tangled <= 0 { tangle.hide(); d.say(["Free!", "*wriggles out* Ta-da!", "I meant to do that."]) } }
        playWith(dt)
    }
    private func moves(_ t: Toy) -> Bool { !t.down && t.sort != .tramp && t.sort != .snowman || t.held || t.sort == .bubble || t.sort == .tramp && abs(t.sag) > 0.01 || t.popAt != nil || t.sort == .snowman && t.life - t.age < 25 }
    private func paint(_ t: Toy) {
        // Things lying still are drawn once, not sixty times a second.
        guard moves(t) || t.drawnAt != t.pos else { return }
        t.drawnAt = t.pos
        let c: PixelCanvas = switch t.sort {
        case .bouncy: ToyArt.bouncy(t.spin, squish: t.down ? 0 : min(0.3, abs(t.vel.dy) / 6000))
        case .yarn: ToyArt.yarn(t.spin, left: t.yarn, tail: t.vel.dx, t: t.age)
        case .bubble: t.popAt != nil ? ToyArt.pop(t.r / 2) : ToyArt.bubble(t.r / 2, t.age + t.spin)
        case .tramp: ToyArt.trampoline(t.sag)
        case .snow: ToyArt.snowball(t.r / 2, t.spin)
        case .snowman: ToyArt.snowGlim(melt: max(0, 1 - (t.life - t.age) / 25))
        case .shot: t.popAt != nil ? ToyArt.splat() : ToyArt.snowball(2.6, t.spin)
        }
        t.sprite.draw(c, at: t.sort == .tramp ? CGPoint(x: t.pos.x, y: t.pos.y + 32) : t.sort == .snowman ? CGPoint(x: t.pos.x, y: t.pos.y + 56) : t.pos)
    }

    // MARK: Physics

    private func scan() {
        guard d.store.s.climbs, let top = NSScreen.screens.first?.frame.maxY,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { walls = []; return }
        let me = Int(ProcessInfo.processInfo.processIdentifier)
        walls = list.compactMap { w in
            guard w[kCGWindowLayer as String] as? Int == 0, w[kCGWindowOwnerPID as String] as? Int != me, (w[kCGWindowAlpha as String] as? Double ?? 1) > 0.1,
                  let b = w[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: b), r.width > 120, r.height > 40 else { return nil }
            return CGRect(x: r.minX, y: top - r.maxY, width: r.width, height: r.height)
        }
        if DesktopPet.trace { walls.insert(CGRect(x: 700, y: 200, width: 700, height: 220), at: 0) }
    }
    /// Windows are listed front to back, so anything earlier in front of a point hides that bit of edge.
    private func covered(_ i: Int, _ q: CGPoint) -> Bool { walls[..<i].contains { $0.contains(q) } }
    private func screen(_ q: CGPoint) -> NSScreen? { NSScreen.screens.first { $0.frame.minX <= q.x && q.x < $0.frame.maxX && $0.frame.insetBy(dx: 0, dy: -80).contains(q) } ?? NSScreen.screens.first { $0.frame.minX <= q.x && q.x < $0.frame.maxX } ?? NSScreen.main }
    /// The highest thing under x that something whose bottom is at y can rest on: the Dock line, or the top of a window.
    private func support(_ x: Double, _ y: Double) -> (Double, Bool) {
        let f = screen(CGPoint(x: x, y: y))?.visibleFrame ?? .zero; var best: (Double, Bool) = (f.minY, false)
        for (i, w) in walls.enumerated() where w.maxY <= y + 2 && w.maxY > best.0 && x > w.minX + 2 && x < w.maxX - 2 && w.maxY < f.maxY - 40 && !covered(i, CGPoint(x: x, y: w.maxY + 2)) { best = (w.maxY, true) }
        return best
    }
    private func fly(_ t: Toy, _ dt: Double) {
        let e: Double = switch t.sort { case .bouncy: 0.86; case .yarn: 0.3; case .snow: 0.1; case .shot: 0; default: 0.4 }
        let before = t.pos, xs = NSScreen.screens.map(\.frame), lo = (xs.map(\.minX).min() ?? 0) + t.r, hi = (xs.map(\.maxX).max() ?? 800) - t.r
        t.vel.dy -= Self.g * dt; t.pos.x += t.vel.dx * dt; t.pos.y += t.vel.dy * dt
        if t.pos.x < lo || t.pos.x > hi { if t.sort == .shot { hit(t); return }; t.pos.x = max(lo, min(hi, t.pos.x)); t.vel.dx = (t.pos.x <= lo ? 1 : -1) * abs(t.vel.dx) * max(e, 0.3); tap(t) }
        if let f = screen(t.pos)?.frame, t.pos.y + t.r > f.maxY - 24 { t.pos.y = f.maxY - 24 - t.r; t.vel.dy = -abs(t.vel.dy) * e }
        // The sides of windows, where you can see them.
        for (i, w) in walls.enumerated() where t.pos.y - t.r < w.maxY - 3 && t.pos.y + t.r > w.minY && before.y - t.r < w.maxY - 3 {
            let l = before.x + t.r <= w.minX && t.pos.x + t.r > w.minX, r = before.x - t.r >= w.maxX && t.pos.x - t.r < w.maxX
            guard l || r, !covered(i, CGPoint(x: l ? w.minX + 1 : w.maxX - 1, y: t.pos.y)) else { continue }
            if t.sort == .shot { hit(t); return }
            t.pos.x = l ? w.minX - t.r : w.maxX + t.r; t.vel.dx = (l ? -1 : 1) * abs(t.vel.dx) * max(e, 0.3); tap(t); break
        }
        let (floor, window) = support(t.pos.x, before.y - t.r)
        t.down = false
        if t.pos.y - t.r <= floor {
            t.pos.y = floor + t.r
            if t.sort == .shot { hit(t); return }
            if !window, let tr = tramp, abs(t.pos.x - tr.pos.x) < 46, abs(floor - tr.pos.y) < 2, t.vel.dy < -60 { t.vel.dy = max(650, -t.vel.dy * 1.02); tr.sagV += 6; Sound.shared.play(.boing) }
            else if t.vel.dy < -110 { t.vel.dy = -t.vel.dy * e; t.vel.dx *= 0.92; tap(t) }
            else { t.vel.dy = 0; t.down = true; t.vel.dx *= pow(t.sort == .bouncy ? 0.55 : t.sort == .snow ? 0.08 : 0.25, dt); if abs(t.vel.dx) < 5 { t.vel.dx = 0 } }
        }
        let rolled = t.pos.x - before.x; t.spin += rolled / max(4, t.r)
        if t.sort == .yarn, t.down { t.yarn = max(0, t.yarn - abs(rolled) / 5000) }
        if t.sort == .snow, t.down, t.r < 26 { t.r = min(26, t.r + abs(rolled) * 0.014) }
        t.still = t.down && t.vel.dx == 0 ? t.still + dt : 0
    }
    private func tap(_ t: Toy) { if abs(t.vel.dx) + abs(t.vel.dy) > 160 { Sound.shared.play(t.sort == .bouncy ? .boing : .tap) } }
    private func float(_ t: Toy, _ dt: Double, _ m: CGPoint) {
        t.vel.dy += (14 + sin(t.age * 1.7 + t.spin) * 22 - t.vel.dy) * 0.8 * dt; t.vel.dx *= pow(0.55, dt); t.vel.dx += sin(t.age * 1.1 + t.spin * 2) * 16 * dt
        t.pos.x += t.vel.dx * dt; t.pos.y += t.vel.dy * dt
        guard let f = screen(t.pos)?.frame else { pop(t); return }
        if t.pos.y + t.r > f.maxY - 24 || t.pos.x - t.r < f.minX || t.pos.x + t.r > f.maxX || t.pos.y - t.r < (screen(t.pos)?.visibleFrame.minY ?? f.minY) { pop(t); return }
        if hypot(m.x - t.pos.x, m.y - t.pos.y) < t.r + 5 { pop(t); if roll(0.15) { say(.bubble, ["You popped it!", "Hey, that one was mine!", "pop! hehe"]) }; return }
        for (i, w) in walls.enumerated() where w.insetBy(dx: -t.r, dy: -t.r).contains(t.pos) && !w.insetBy(dx: t.r, dy: t.r).contains(t.pos) && !covered(i, t.pos) { pop(t); return }
    }
    private func pop(_ t: Toy) { guard t.popAt == nil else { return }; t.popAt = now; t.drawnAt = CGPoint(x: -9999, y: 0); if t.sort == .bubble { Sound.shared.play(.pop) } }
    private func hit(_ t: Toy) { t.vel = .zero; t.popAt = now; t.drawnAt = CGPoint(x: -9999, y: 0); Sound.shared.play(.squelch); let m = NSEvent.mouseLocation; if hypot(m.x - t.pos.x, m.y - t.pos.y) < 40, d.able { p.burst(.heart, 2, y: -30); say(.shot, ["Direct hit!", "GOT YOU!", "Bullseye! Snow in your pointer!", "Hehehe. You're all snowy now."], 1, gap: 2) } }
    /// Toys dropped on his head.
    private func bonks() {
        let me = d.spot, top = me.y + head
        for t in toys where !t.held && t.popAt == nil && (t.sort == .bouncy || t.sort == .yarn || t.sort == .snow) && t.vel.dy < -300 && abs(t.pos.x - me.x) < 30 && t.pos.y - t.r < top && t.pos.y - t.r > top - 40 {
            t.vel.dy = abs(t.vel.dy) * (t.sort == .bouncy ? 0.8 : 0.3); t.vel.dx += t.pos.x < me.x ? -120 : 120; p.squashV += 6; Sound.shared.play(.boing)
            guard d.able else { continue }; face(.dizzy, .wobble, 1); say(t.sort, ["bonk.", "OW. My head. ...again! Do it again!", "Right on the noggin.", "*bonk* hehe"], 0.7, gap: 3)
        }
    }

    // MARK: Glim plays

    /// Picks a toy, walks over, and bats, kicks, pushes or pounces on it. Rests between bursts so he isn't always on the go.
    private func playWith(_ dt: Double) {
        if let c = chase, !toys.contains(where: { $0 === c }) || c.held || c.popAt != nil { chase = nil }
        if chase == nil { pushWay = 0 }
        guard d.able, d.onFloor, d.play.game == nil, !d.kitchen.on, tangled <= 0, rewinding <= 0, fightLeft == 0, trampLeft == 0 || tramp == nil, !perch.sitting else { chase = nil; return }
        guard Feature.toyPlay.on else { chase = nil; return }
        guard chase != nil || d.unoccupied && now > restUntil else { return }
        let me = d.spot
        if chase == nil {
            // What's on his floor, and close enough to bother with.
            let near = toys.filter { t in t.popAt == nil && !t.held && [.bouncy, .yarn, .snow, .bubble].contains(t.sort) && abs(t.pos.x - me.x) < 900 && (t.sort == .bubble ? t.pos.y - me.y < 260 && t.pos.y > me.y + 30 : abs(t.pos.y - t.r - me.y) < 30) }
            guard let t = near.min(by: { abs($0.pos.x - me.x) < abs($1.pos.x - me.x) }) else { if !toys.isEmpty { restUntil = now + 2 }; return }
            chase = t
        }
        guard let t = chase else { return }
        d.wait(0.4); let gap = t.pos.x - me.x, dir: Double = gap < 0 ? -1 : 1
        if t.sort == .bubble {
            guard abs(gap) < 70 else { _ = d.walk(to: t.pos.x, 220, dt); return }
            let rise = t.pos.y - me.y - head * 0.7
            if rise < 30 { pop(t); p.burst(.spark, 3, color: 0xBFE9FF, y: -40); played(); return }
            d.fling(CGVector(dx: gap * 1.6, dy: min(1200, (2 * 1800 * (rise + 30)).squareRoot()))); p.flip = gap < 0; Sound.shared.play(.jump)
            d.later(0.25) { [self] in if t.popAt == nil, hypot(t.pos.x - d.spot.x, t.pos.y - d.spot.y - head * 0.7) < t.r + 34 { pop(t); p.burst(.spark, 3, color: 0xBFE9FF, y: -40); say(.bubble, ["Got one!", "POP!", "Bubble defeated. Flawless victory.", "hehe, pop pop"], 0.5) } }
            played(); return
        }
        if t.sort == .snow {
            // Rolled the long way across, so it has room to grow.
            let f = d.floorFrame ?? .zero
            if pushWay == 0 { let way: Double = t.pos.x < f.midX ? 1 : -1; if !d.walk(to: t.pos.x - way * (t.r + 20), 170, dt) { return }; pushWay = way }
            t.vel.dx = pushWay * 140; p.flip = pushWay < 0; _ = d.walk(to: t.pos.x - pushWay * (t.r + 18), 150, dt)
            if t.pos.x < f.minX + t.r + 40 || t.pos.x > f.maxX - t.r - 40 { t.vel.dx = 0; pushWay = 0; played() }
            if t.r >= 26 { pushWay = 0; snowman(t); return }
            say(.snow, ["*push* *push* it's getting BIG", "Rolly polly snowball!", "Bigger! BIGGER!", "My paws are cold. Worth it."], 0.25, gap: 12)
            return
        }
        guard abs(gap) < t.r + 24 else {
            if t.down || abs(gap) > 200 { _ = d.walk(to: t.pos.x, t.sort == .bouncy ? 260 : 190, dt) }
            else if abs(gap) < 200, roll(dt * 0.8) { d.pounce(to: t.pos.x); face(.wide, .grin, 0.8) } // a flying leap at it
            return
        }
        guard t.pos.y - t.r - me.y < 80 else { return }
        p.walking = false; p.flip = gap < 0
        switch t.sort {
        case .bouncy:
            t.vel = CGVector(dx: dir * .random(in: 300...720), dy: .random(in: 500...1000)); p.squashV += 5; p.hop(50); Sound.shared.play(.boing); d.store.bumpedBall()
            say(.bouncy, ["BOING!", "Again! Again!", "Kick! Hehe.", "It went SO high!", "Catch it! ...no, I'll catch it.", "Hop! Hop! HOP!"])
        case .yarn:
            t.vel = CGVector(dx: dir * .random(in: 160...340), dy: .random(in: 90...260)); face(.wide, .small, 0.5); Sound.shared.play(.tap)
            if roll(0.12) { tangled = 3.2; p.start(.stuck, 3.2); face(.dizzy, .wobble, 3); Sound.shared.play(.eek); say(.yarn, ["I'm TANGLED. Help?", "This is fine. I'm a yarn burrito now.", "The string won. This time."], 1, gap: 2) }
            else { say(.yarn, ["*bat* *bat*", "Pap pap pap!", "Got it! Lost it. Got it!", "The string is alive!"]) }
            if t.yarn < 0.18 { rewind(t) }
        default: break
        }
        played()
    }
    private func played() { chase = nil; fun += 1; restUntil = now + .random(in: 0.4...1.4); if fun >= budget { fun = 0; budget = .random(in: 6...12); restUntil = now + (d.energy == .chill ? .random(in: 40...140) : d.energy == .playful ? .random(in: 15...60) : .random(in: 5...20)); if roll(0.5) { p.start(.habit(.loaf), 4); d.say(["*pant pant* Break time.", "Okay. Resting. Then MORE.", "Phew! I'm a sweaty loaf."]) } } }
    private func rewind(_ t: Toy) {
        rewinding = 3; d.wait(3); p.start(.habit(.sit), 3); say(.yarn, ["Oops, it's all unwound. Rolling it back up.", "*winds it back up very neatly*"], 1, gap: 1)
        d.later(3) { [self] in rewinding = 0; t.yarn = 1; t.drawnAt = CGPoint(x: -9999, y: 0); p.start(.happy, 1) }
    }
    private func snowman(_ t: Toy) {
        let at = CGPoint(x: t.pos.x, y: t.pos.y - t.r); remove(t); d.wait(3); p.start(.habit(.snowman), 3); d.puff()
        d.later(2.6) { [self] in put(.snowman, at, r: 26); p.start(.happy, 1.6); p.burst(.heart, 4, y: -30); Sound.shared.play(.done); d.store.s.joy = min(100, d.store.s.joy + 3)
            d.say(["Look! It's ME! Snow-Glim.", "A snow-Glim! He needs a hat.", "Built a friend. He's a bit cold."]) }
    }

    // MARK: The trampoline

    /// When he lands on the trampoline it throws him back up, higher if he's in the mood for tricks.
    private func trampoline(_ dt: Double) {
        let air = d.inAir; defer { wasAir = air; lastVy = d.vy }
        guard let tr = tramp else { trampLeft = 0; return }
        let me = d.spot, on = abs(me.x - tr.pos.x) < 46 && d.ledgeRect == nil && me.y < tr.pos.y + 6
        if on, (wasAir && d.onFloor && lastVy < -200) || (air && lastVy < -200 && d.vy > 0) {
            tr.sagV += 7; Sound.shared.play(.boing); p.squashV += 6
            if trampLeft > 0 {
                trampLeft -= 1; bounces += 1; d.wait(2)
                if trampLeft == 0 { d.fling(CGVector(dx: (me.x < (d.floorFrame?.midX ?? 0) ? 1 : -1) * 260, dy: 760)); d.later(1.2) { [self] in p.start(.dizzy, 1.4); d.say(["Again later! My tummy's wobbly.", "10 out of 10. The judges agree.", "That was the BEST."]) }; restUntil = now + 4; return }
                d.fling(CGVector(dx: (tr.pos.x - me.x) * 2, dy: .random(in: 950...1350)))
                let tricks: [Trick] = [.backflip, .spin, .tumble]; if roll(0.7) { let k = tricks.randomElement()!; d.later(0.2) { [self] in p.start(.trick(k, true), k.length) } }
                if bounces == 2 || roll(0.2) { d.later(0.4) { [self] in say(.tramp, ["WHEEEE", "I can see the whole desktop!", "Higher! HIGHER!", "Am I flying? I'm flying.", "Triple backflip! (it was one)", "Look at me look at me"], 1, gap: 2.5) } }
            } else if -lastVy > 420 || d.vy > 420 { d.fling(CGVector(dx: (tr.pos.x - me.x) * 1.2, dy: max(-lastVy, d.vy) * 0.82)) } // dropped on it: a few dying boings
            return
        }
        guard trampLeft > 0, d.able, d.onFloor, d.play.game == nil, !d.kitchen.on, !perch.sitting else { if trampLeft == 0, tramp != nil, Feature.toyPlay.on, d.unoccupied, now > trampNext, d.able, roll(dt / 120) { trampLeft = .random(in: 3...6); trampNext = now + .random(in: 120...400) }; return }
        guard d.unoccupied || d.waiting, now > trampNext else { return }
        d.wait(1); bounces = 0
        let side: Double = me.x < tr.pos.x ? -1 : 1, start = tr.pos.x + side * 90
        if abs(me.x - start) > 6, abs(me.x - tr.pos.x) > 40 { _ = d.walk(to: start, 200, dt); return }
        d.hopUp(to: CGPoint(x: tr.pos.x, y: tr.pos.y)); trampNext = now + 2
    }

    // MARK: Snow

    /// When it's really snowing he sometimes starts a snowball fight, lobbing snowballs at your pointer.
    private func snowFight(_ dt: Double) {
        if fightLeft == 0, Feature.toyPlay.on, Self.snowing, now > nextFight, d.able, d.unoccupied, d.onFloor, roll(dt / (d.energy == .chill ? 900 : 300)) { startFight() }
        guard fightLeft > 0 else { return }
        guard d.able, d.onFloor, !d.kitchen.on else { fightLeft = 0; return }
        d.wait(1); guard now > fightNext else { return }
        fightLeft -= 1; fightNext = now + .random(in: 0.9...1.6)
        let m = NSEvent.mouseLocation, me = d.spot, from = CGPoint(x: me.x + (m.x < me.x ? -24 : 24), y: me.y + head * 0.6), T = max(0.5, min(1.2, hypot(m.x - from.x, m.y - from.y) / 750))
        p.flip = m.x < me.x; p.squashV -= 5; Sound.shared.play(.jump)
        put(.shot, from, r: 6, v: CGVector(dx: (m.x - from.x) / T, dy: (m.y - from.y) / T + 0.5 * Self.g * T))
        if fightLeft == 0 { d.later(1.6) { [self] in d.say(["Truce?", "I win the snowball fight. Obviously.", "Okay okay, my paws are frozen."]) } }
    }
    private func startFight() {
        guard Self.wintry, d.able else { d.say(["No snow... I'll throw a pretend one. *fwoosh*"]); return }
        fightLeft = .random(in: 3...5); fightNext = now + 1.2; nextFight = now + .random(in: 1500...3000); p.start(.crouch, 1)
        d.say(["SNOWBALL FIGHT! Hold still.", "Incoming!", "You can't dodge me forever!"])
    }

    // MARK: Menu

    func menu() -> NSMenuItem {
        let top = NSMenuItem(title: "Toys", action: nil, keyEquivalent: ""), m = NSMenu()
        for k in Kind.allCases {
            let ok = switch k { case .snowball: Self.wintry; case .fight: Self.wintry; default: true }
            let i = NSMenuItem(title: k.title + (ok ? "" : " (when it's snowy)"), action: ok ? #selector(chose(_:)) : nil, keyEquivalent: ""); i.target = self; i.representedObject = k.rawValue; m.addItem(i)
        }
        if any { m.addItem(.separator()); let t = NSMenuItem(title: "Put the Toys Away", action: #selector(away), keyEquivalent: ""); t.target = self; m.addItem(t) }
        m.addItem(.separator()); m.addItem(perch.item())
        m.addItem(NSMenuItem(title: "Psst: you can throw them too.", action: nil, keyEquivalent: ""))
        top.submenu = m; return top
    }
    @objc private func chose(_ i: NSMenuItem) { if let r = i.representedObject as? String, let k = Kind(rawValue: r) { give(k) } }
    @objc private func away() { if any { d.puff() }; tidy(); Sound.shared.play(.pop); if d.able { d.say(["All tidy!", "Toys away. For now."]) } }
}

/// A see-through panel for one toy. Clicks pass through unless the pointer is right on it, so it can be picked up and thrown.
@MainActor final class ToySprite {
    private let panel: NSPanel, view: ToyView
    private var last: PixelCanvas?
    var grab: () -> Void = {}, drag: () -> Void = {}, drop: () -> Void = {}
    init(_ w: Double, _ h: Double, low: Bool = false) {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: w, height: h), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.hidesOnDeactivate = false; panel.ignoresMouseEvents = true
        panel.level = low ? NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue - 1) : .floating // the trampoline sits behind him
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]; panel.isReleasedWhenClosed = false
        view = ToyView(frame: NSRect(x: 0, y: 0, width: w, height: h)); panel.contentView = view; view.owner = self
        if DesktopPet.trace { panel.alphaValue = 0 }
    }
    func draw(_ c: PixelCanvas, at p: CGPoint) {
        if !c.same(as: last) { last = c; view.layer?.contents = c.image() }
        let f = panel.frame, o = CGPoint(x: (p.x - f.width / 2).rounded(), y: (p.y - f.height / 2).rounded()); if f.origin != o { panel.setFrameOrigin(o) }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }
    func hide() { panel.orderOut(nil) }
    /// Takes clicks only while the pointer is over the toy itself.
    func reach(_ m: CGPoint, _ box: CGRect, _ grabbable: Bool) { let through = !grabbable || !box.contains(m) && NSEvent.pressedMouseButtons == 0; if panel.ignoresMouseEvents != through { panel.ignoresMouseEvents = through } }
    fileprivate func down() { grab() }
    fileprivate func moved() { drag() }
    fileprivate func up() { drop() }
}
final class ToyView: NSView {
    weak var owner: ToySprite?
    override init(frame: NSRect) { super.init(frame: frame); wantsLayer = true; layer?.magnificationFilter = .nearest; layer?.actions = ["contents": NSNull()]; setAccessibilityElement(true); setAccessibilityLabel("Glim's toy") }
    required init?(coder: NSCoder) { nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with e: NSEvent) { owner?.down() }
    override func mouseDragged(with e: NSEvent) { owner?.moved() }
    override func mouseUp(with e: NSEvent) { owner?.up() }
}

/// Toy pictures. Most are 40 x 40, drawn round the middle and shown at twice the size.
enum ToyArt {
    static func bouncy(_ a: Double, squish: Double = 0) -> PixelCanvas {
        let c = PixelCanvas(40, 40), rx = 6 * (1 + squish), ry = 6 * (1 - squish)
        c.ellipse(20, 20, rx, ry, 0xFF7FAF)
        for k in 0..<2 { let q = a + Double(k) * .pi; c.line(20 + cos(q) * rx * 0.9, 20 + sin(q) * ry * 0.9, 20 + cos(q + 1.2) * rx * 0.9, 20 + sin(q + 1.2) * ry * 0.9, 0xFFF3C4, width: 2) }
        c.ellipse(20 + cos(a) * 2.6, 20 + sin(a) * 2.6, 1.4, 1.4, 0xFFE27A); c.ellipse(17.5, 17, 1.6, 1.2, 0xFFFFFF); c.outline(Ink.dark); return c
    }
    /// A ball of yarn that gets smaller as it unwinds, with a loose end trailing behind it.
    static func yarn(_ a: Double, left: Double, tail: Double, t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), r = 3.5 + 3.5 * max(0, min(1, left)), cy = 27 - r, side: Double = tail > 0 ? -1 : 1
        var x0 = 20 + side * r * 0.7, y0 = 27.0
        for i in 1...6 { let x1 = 20 + side * (r + Double(i) * 2.6), y1 = 27 - abs(sin(t * 6 + Double(i))) * (abs(tail) > 20 ? 1.5 : 0.4); c.line(x0, y0, x1, y1, 0xD8576A); x0 = x1; y0 = y1 }
        c.ellipse(20, cy, r, r, 0xE5636B)
        for k in 0..<3 { let q = a + Double(k) * 1.05; c.line(20 + cos(q) * r, cy + sin(q) * r, 20 - cos(q) * r, cy - sin(q) * r, 0xB8414F) }
        c.ellipse(18.5, cy - r * 0.45, r * 0.3, r * 0.22, 0xF7A0AA); c.outline(Ink.dark); return c
    }
    static func bubble(_ r: Double, _ t: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40), w = 1 + sin(t * 3) * 0.05
        c.ellipse(20, 20, r * w, r / w, 0xDDF4FF, 0.18)
        for k in 0..<40 { let q = Double(k) / 40 * 6.283, hue: RGB = [0xBFE9FF, 0xF6C6FF, 0xFFF0B8, 0xC8FFE0][Int((q + t) * 0.64) % 4]; c.set(Int(20 + cos(q) * r * w), Int(20 + sin(q) * r / w), hue, 0.85) }
        c.ellipse(20 - r * 0.4, 20 - r * 0.45, max(1, r * 0.22), max(0.8, r * 0.14), 0xFFFFFF, 0.9); return c
    }
    static func pop(_ r: Double) -> PixelCanvas { let c = PixelCanvas(40, 40); for k in 0..<8 { let q = Double(k) * 0.785; c.set(Int(20 + cos(q) * (r + 2)), Int(20 + sin(q) * (r + 2)), 0xDDF4FF) }; return c }
    /// 64 x 32: legs on the floor (y 31), the mat on y 18 that dips when something lands.
    static func trampoline(_ sag: Double) -> PixelCanvas {
        let c = PixelCanvas(64, 32), dip = 18 + max(-2, sag * 9)
        for x in [9.0, 54] { c.line(x, 19, x - 3, 31, 0x6E6A84, width: 2); c.line(x, 19, x + 3, 31, 0x6E6A84, width: 2) }
        c.poly([(7, 17), (32, dip + 1), (56, 17), (56, 19), (32, dip + 3), (7, 19)], 0x2E2B3F)
        c.rect(4, 15, 6, 4, 0x5AA0E6); c.rect(54, 15, 6, 4, 0x5AA0E6)
        for k in 0..<6 { let x = 10 + Double(k) * 8.8; c.line(x, 16, x + 4.4, 16, k % 2 == 0 ? 0xFFD74F : 0x5AA0E6, width: 2) }
        c.outline(Ink.dark); return c
    }
    static func snowball(_ r: Double, _ a: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(20, 20, r, r, 0xF4F8FF); c.ellipse(20 + r * 0.25, 20 + r * 0.3, r * 0.7, r * 0.55, 0xD8E4F4)
        for k in 0..<3 where r > 4 { let q = a + Double(k) * 2.1; c.set(Int(20 + cos(q) * r * 0.55), Int(20 + sin(q) * r * 0.55), 0xBFD0E8) }
        c.ellipse(20 - r * 0.35, 20 - r * 0.4, max(1, r * 0.25), max(0.8, r * 0.18), 0xFFFFFF); c.outline(Ink.dark); return c
    }
    static func splat() -> PixelCanvas { let c = PixelCanvas(40, 40); for k in 0..<9 { let q = Double(k) * 0.7; c.ellipse(20 + cos(q) * 5, 22 + sin(q) * 3, 2, 1.4, 0xF4F8FF) }; c.ellipse(20, 22, 3, 2, 0xF4F8FF); c.outline(Ink.dark); return c }
    /// 40 x 56: a snowman made to look like him, two ear nubs and a :3 in pebbles. Melts away at the end.
    static func snowGlim(melt: Double) -> PixelCanvas {
        let c = PixelCanvas(40, 56), m = max(0, min(1, melt)), body = 12 * (1 - m * 0.3), headR = 9 * (1 - m * 0.5), sink = m * 14, by = 55 - body, hy = by - body - headR + 3 + sink
        c.ellipse(20, 54, 15 * (0.6 + m), 2, 0xD8E4F4)
        c.ellipse(20, by + sink * 0.3, body, body * (1 - m * 0.4), 0xF4F8FF); c.ellipse(23, by + 3 + sink * 0.3, body * 0.6, body * 0.5, 0xD8E4F4)
        if m < 0.85 {
            for s in [-1.0, 1.0] { c.ellipse(20 + s * headR * 0.6, hy - headR * 0.8, 2.6, 3.2, 0xF4F8FF) }
            c.ellipse(20, hy, headR, headR, 0xF4F8FF)
            c.set(17, Int(hy) - 1, Ink.dark); c.set(23, Int(hy) - 1, Ink.dark)
            for (x, y) in [(18, 0), (19, 1), (20, 0), (21, 1), (22, 0)] { c.set(x, Int(hy) + 2 + y, 0x6E6A84) } // his little :3 mouth, in pebbles
            for s in [-1.0, 1.0] { c.line(20 + s * body * 0.9, by - 3, 20 + s * (body + 7), by - 9, 0x7A5638) }
            for k in 0..<3 { c.set(20, Int(by) - 4 + k * 4, 0x4A4F66) }
        }
        c.outline(Ink.dark); return c
    }
    /// Loops of yarn wound round him, 60 x 60, centred on his middle.
    static func tangle(_ t: Double) -> PixelCanvas {
        let c = PixelCanvas(60, 60)
        for k in 0..<3 {
            let y = 24 + Double(k) * 6, w = 15 + Double(k % 2) * 3, tilt = sin(t * 1.3 + Double(k) * 2) * 0.12, col: RGB = k % 2 == 0 ? 0xE5636B : 0xD8576A
            let pts = (0...24).map { i -> (Double, Double) in let a = Double(i) / 24 * 6.283; return (30 + cos(a) * w, y + sin(a) * 3 + cos(a) * w * tilt) }
            for i in 1..<pts.count { c.line(pts[i - 1].0, pts[i - 1].1, pts[i].0, pts[i].1, col) }
        }
        c.line(45, 37, 50, 44, 0xD8576A); c.line(50, 44, 55, 46, 0xD8576A); return c
    }
}
