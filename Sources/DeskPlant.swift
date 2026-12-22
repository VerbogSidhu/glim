import AppKit

/// Glim's desk plant, out on the floor of your main screen. Now and then, when he's free, he walks over: waters it if
/// it's thirsty, otherwise just checks on it. It sways with music, flops when dry, flowers once grown, and some days has
/// something odd going on (see Plant.swift). It's only on screen while he's looking after it or talking about it,
/// and fades about five seconds after; a click puts it away straight off. "Show It for a Bit" in its menu brings it out.
/// Its switch is "Tending His Desk Plant" in Things He Does. Off puts the plant away and stops its clock.
@MainActor final class DeskPlant: NSObject {
    static var on: Bool { Feature.plant.on }
    private enum Phase { case idle, walk, water, chat }
    private unowned let d: DesktopPet
    private var p: Puppet { d.puppet }
    private var plant: Plant
    private let sprite = ToySprite(80, 96), can = Sprite(80)
    /// Where it stands, as a share of the screen's width, kept in UserDefaults.
    private var spot = UserDefaults.standard.object(forKey: "deskPlantX") as? Double ?? 0.82
    private var phase = Phase.idle, age = 0.0, side = 1.0, forced = false
    private var checkIn = 2.0, nextVisit = Double.random(in: 90...240), tunes = 0.0, wet = 0.0, wiggle = 0.0, perk = 0.0, drawIn = 0.0
    private var wasOn = true
    private var pending: (lines: [String], at: Double)?, musicFor = 0.0, musicSaid = -9999.0, pokeSaid = -9999.0
    /// When it goes away again. It's only out while he's busy with it, and for a few seconds after.
    private var outUntil = -1.0, shown = false
    private static let linger = 5.0, fade = 1.5
    private func bringOut() { outUntil = max(outUntil, now + Self.linger); drawIn = 0 }
    private var now: Double { d.now }
    var out: Bool { shown || phase != .idle }

    init(_ d: DesktopPet) {
        self.d = d
        let fresh = UserDefaults.standard.data(forKey: Plant.key) == nil
        plant = Plant.load()
        super.init()
        if fresh { plant.save(); pending = (PlantTalk.first, 0) }
        else if !plant.paused, Date().timeIntervalSince(plant.seen) > 2 * 86400 { pending = (PlantTalk.away, 0) }
        // A click puts it away until next time.
        sprite.drop = { [unowned self] in if phase != .idle { stop(); again() }; outUntil = -1; poked() }
    }

    /// The floor it stands on: the screen with the Dock.
    private var floor: CGRect? { NSScreen.screens.first?.visibleFrame }
    private var base: CGPoint? { floor.map { CGPoint(x: $0.minX + spot * $0.width, y: $0.minY) } }
    /// He's out and about, it's his screen, and he's got nothing better on.
    private var free: Bool {
        guard d.able, d.unoccupied, !d.hidden, d.play.game == nil, !d.kitchen.on, d.ledgeRect == nil, d.store.mood != .sick, let f = floor else { return false }
        return f.contains(CGPoint(x: d.spot.x, y: d.spot.y + 5))
    }

    func tuck(_ out: Bool) { if !out { sprite.hide(); can.hide(); phase = .idle; shown = false; outUntil = -1 } }
    private func stop() { phase = .idle; can.hide() }
    private func say(_ l: [String]) { d.say(l) }
    private func feel(_ e: Eyes, _ m: Mouth, _ s: Double = 1.6) { p.face = (e, m); p.faceLeft = s }

    // MARK: Every frame

    func update(_ dt: Double, _ mouse: CGPoint) {
        guard Self.on, let b = base else {
            if wasOn { wasOn = false; plant.paused = true; plant.save(); sprite.hide(); stop() }
            return
        }
        if !wasOn { wasOn = true; plant.skip(to: Date()); plant.save() }
        // The clock: catch up every so often, and say something about whatever happened.
        let playing = d.music.playing
        if playing { tunes += dt; musicFor += dt } else { musicFor = 0 }
        checkIn -= dt
        if checkIn <= 0 { checkIn = 20; let ev = plant.advance(to: Date(), music: tunes); tunes = 0; plant.save(); heard(ev) }
        perk += ((playing ? 1 : 0) - perk) * min(1, dt * 0.8); wet = max(0, wet - dt / 25); wiggle = max(0, wiggle - dt * 1.5)
        // Talking about it, when he's free to.
        if let q = pending, free, now >= q.at { pending = nil; say(q.lines); feel(.happy, .smile); bringOut() }
        if playing, musicFor > 60, plant.stage >= .seedling, now - musicSaid > 1200, phase == .idle, free {
            musicSaid = now; if Double.random(in: 0...1) < 0.3 { say(PlantTalk.music); p.flip = b.x < d.spot.x; bringOut() }
        }
        // Going over to it.
        if phase == .idle, now >= nextVisit {
            if free, abs(d.spot.x - b.x) < 2000 { begin(force: false) } else { nextVisit = now + 30 }
        }
        if phase != .idle { visit(dt, b); bringOut() }
        // Only out while he's busy with it, then a few seconds, fading.
        let left = outUntil - now
        guard left > 0 else { if shown { shown = false; sprite.hide() }; return }
        if !shown { shown = true; drawIn = 0 }
        let alpha = min(1, left / Self.fade)
        // Drawing it: often while it moves or fades, rarely when it doesn't.
        drawIn -= dt
        if drawIn <= 0 {
            drawIn = wiggle > 0 || wet > 0 || perk > 0.05 || phase != .idle || alpha < 1 ? 1 / 20.0 : 0.25
            let face: Double = d.spot.x < b.x ? -1 : 1
            var art = PlantArt.draw(plant, t: now, perk: perk, beat: playing ? d.music.beats.level * sin(now * 9) : 0, wiggle: wiggle, face: face, wet: wet)
            if alpha < 1 { let faded = PixelCanvas(art.w, art.h); faded.blit(art, 0, 0, alpha: alpha); art = faded }
            sprite.draw(art, at: CGPoint(x: b.x, y: b.y + 48))
        }
        sprite.reach(mouse, CGRect(x: b.x - 26, y: b.y, width: 52, height: 76), true)
    }

    /// Lines for whatever just happened to it. Only the latest is kept, so it never piles up.
    private func heard(_ ev: [Plant.Event]) {
        for e in ev {
            switch e {
            case .grew(let s): pending = (PlantTalk.grew(s, plant.kind, days: max(1, plant.age())), now)
            case .bloomed: pending = (PlantTalk.bloomed, now)
            case .faded: pending = (PlantTalk.faded, now)
            case .odd(let o): pending = (PlantTalk.odd(o), now + 30)
            case .droopy: pending = (PlantTalk.droopy, now); nextVisit = min(nextVisit, now + 20)
            case .wilted: pending = (PlantTalk.wilted, now); nextVisit = min(nextVisit, now + 20)
            }
        }
    }
    private func poked() {
        Sound.shared.play(.pop)
        if now - pokeSaid > 90, d.able { pokeSaid = now; if Double.random(in: 0...1) < 0.5 { say(PlantTalk.poke) } }
    }

    // MARK: Visiting

    private func begin(force: Bool) {
        guard let b = base else { return }
        forced = force; side = d.spot.x < b.x ? -1 : 1; phase = .walk; age = 0
        if force { d.calm() }
    }
    private func visit(_ dt: Double, _ b: CGPoint) {
        age += dt
        guard d.able, !d.held, !d.inAir, d.play.game == nil, !d.kitchen.on else { stop(); again(); return }
        d.wait(0.6)
        switch phase {
        case .idle: break
        case .walk:
            let target = b.x + side * 34
            if d.walk(to: target, 80, dt) { p.flip = side > 0; age = 0; phase = plant.thirsty || forced ? .water : .chat }
            else if age > 14 { stop(); again() } // couldn't get there; try another time
        case .water:
            p.flip = side > 0
            let tip = age > 0.5 && age < 2.4, at = CGPoint(x: b.x + side * 14, y: b.y + 66)
            can.draw(PlantArt.can(tilt: tip ? 1 : min(1, age * 2) * 0.3, flip: side > 0, pour: tip ? age : nil), at: at)
            if age > 0.6, wet < 0.9, tip { wet = 1; drawIn = 0
                let r = plant.waterIt(); plant.save()
                switch r {
                case .drink: say(PlantTalk.water); feel(.happy, .smile)
                case .revived: say(PlantTalk.revived); feel(.teary, .wobble, 2.4)
                case .notNeeded: say(PlantTalk.notNeeded); feel(.smug, .smile)
                }
            }
            if age > 2.8 { can.hide(); phase = .idle; again() }
        case .chat:
            p.flip = side > 0
            if age < 0.05 { p.start(.sniff, 1.6); say(plant.blooming && Bool.random() ? ["Still flowering. Still staring at it."] : PlantTalk.checkup) }
            if age > 2.4 { phase = .idle; again() }
        }
    }
    /// When he'll next wander over: sooner if it's thirsty.
    private func again() { forced = false; nextVisit = now + (plant.thirsty ? .random(in: 360...720) : .random(in: 1200...2700)) }

    // MARK: Menu

    func menu(_ name: String) -> NSMenuItem {
        let top = NSMenuItem(title: "Desk Plant", action: nil, keyEquivalent: ""), m = NSMenu()
        func add(_ t: String, _ a: Selector?) { let i = NSMenuItem(title: t, action: a, keyEquivalent: ""); i.target = a == nil ? nil : self; m.addItem(i) }
        add(PlantTalk.status(plant), nil)
        if plant.blooms > 0 || plant.waterings > 0 { add("Watered \(plant.waterings) time\(plant.waterings == 1 ? "" : "s"), flowered \(plant.blooms) time\(plant.blooms == 1 ? "" : "s")", nil) }
        m.addItem(.separator())
        add("Show It for a Bit", #selector(peek)); add("Ask \(name) to Water It", #selector(ask)); add("Water It Yourself", #selector(yourself)); add("Move It to the Other Side", #selector(otherSide))
        top.submenu = m; return top
    }
    @objc private func peek() { bringOut() }
    @objc private func ask() { guard d.able else { return }; begin(force: true) }
    @objc private func yourself() {
        let r = plant.waterIt(); plant.save(); wet = 1; drawIn = 0
        bringOut()
        if d.able { say(r == .notNeeded ? ["It was already wet. But thank you.", "You watered a wet plant. I'll allow it."] : ["You watered it. I'll write that down.", "Thank you. It says thank you. I'm translating."]) }
    }
    @objc private func otherSide() { spot = spot > 0.5 ? 0.18 : 0.82; UserDefaults.standard.set(spot, forKey: "deskPlantX"); stop(); bringOut() }
}
