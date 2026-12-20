import AppKit

/// Glim drawing on the desktop. Now and then, when he's got nothing on, he crouches down beside himself with a crayon,
/// draws whatever's on his mind (see Doodles.swift for what and why), says what it is, and leaves it lying there for a
/// while. Click one and he tells you about it; drag it somewhere else if it's in the way. Every doodle also goes on his
/// stack, under Art in his book, where you can save it as a PNG.
@MainActor final class Doodler: NSObject {
    private unowned let d: DesktopPet
    private var p: Puppet { d.puppet }
    /// One lying on the desktop.
    @MainActor private final class Sheet {
        let doodle: Doodle, sprite = ToySprite(Double(DoodleArt.w) * 2, Double(DoodleArt.h) * 2, low: true)
        var pos: CGPoint, age = 0.0, drawn = 0.0, grab: CGPoint?, moved = false, shownAs = ""
        init(_ d: Doodle, _ p: CGPoint) { doodle = d; pos = p }
    }
    private var sheets: [Sheet] = []
    /// The one he's drawing right now.
    private var working: Sheet?, age = 0.0, side = 1.0, scratchIn = 0.0, said: Set<String> = []
    private var nextAt = Double.random(in: 480...900), testDrew = false
    private static let drawFor = 6.5
    var on: Bool { working != nil }
    init(_ d: DesktopPet) { self.d = d }

    private func say(_ lines: [String]) { let fresh = lines.filter { !said.contains($0) }, l = (fresh.isEmpty ? lines : fresh).randomElement()!; said.subtract(lines); said.insert(l); d.say([l]) }
    private func feel(_ e: Eyes, _ m: Mouth, _ s: Double = 1.6) { p.face = (e, m); p.faceLeft = s }

    // MARK: Starting

    /// What's going on, as far as his drawing goes.
    private func moment() -> DoodleNow {
        let t = Date(), cal = Calendar.current, w = Weatherman.fresh
        var n = DoodleNow(hour: cal.component(.hour, from: t), weekday: cal.component(.weekday, from: t), sky: w?.sky, temp: w?.temp, windy: w?.windy ?? false, season: Days.season(t), day: Days.holiday(t))
        if d.music.playing, let s = d.music.song { n.song = s.name; n.artist = s.artist.isEmpty ? nil : s.artist }
        // What Noticer wrote down in the last couple of hours, newest first. Only counts and times are ever kept.
        let book = QuirkBook.load(), since = t.timeIntervalSince1970 - 7200
        n.noticed = book.pages.filter { $0.value.last > since }.sorted { $0.value.last > $1.value.last }.compactMap { Quirk(rawValue: $0.key) }
        return n
    }

    /// Gets a crayon out and starts on one. `asked` is from his menu: then he doesn't need Drawing Doodles on or a rest first.
    func begin(asked: Bool = false) {
        guard working == nil, d.able, d.onFloor, d.play.game == nil, !d.kitchen.on, let f = d.floorFrame else {
            if asked, !d.onFloor { say(["Put me down first. I can't draw in the air.", "Floor first. Then art."]) }; return
        }
        guard let doodle = d.store.doodle(moment(), asked: asked) else { return }
        if asked { d.calm(); d.play.stop() }
        side = d.spot.x < f.midX ? 1 : -1
        var spot = CGPoint(x: d.spot.x + side * 62, y: f.minY + Double(DoodleArt.h))
        if spot.x < f.minX + 50 || spot.x > f.maxX - 50 { side = -side; spot.x = d.spot.x + side * 62 } // up against the edge: the other side
        let s = Sheet(doodle, spot); working = s; age = 0; scratchIn = 0.4; sheets.append(s); wire(s)
        // Not too many lying about. The oldest goes first.
        while sheets.count > Doodles.most, let old = sheets.first { old.sprite.hide(); sheets.removeFirst() }
        p.start(.crouch, Self.drawFor); Sound.shared.play(.pop)
        say(["*gets out a crayon*", "Hold on. I'm drawing something.", "Don't look yet.", "Art time. Nobody move.", "I've had an idea. It's a drawing."])
    }

    /// Click it and he tells you about it; drag it and it goes where you put it, and stays out a bit longer.
    private func wire(_ s: Sheet) {
        s.sprite.grab = { [weak s] in guard let s else { return }; let m = NSEvent.mouseLocation; s.grab = CGPoint(x: m.x - s.pos.x, y: m.y - s.pos.y); s.moved = false }
        s.sprite.drag = { [weak s] in s?.moved = true }
        s.sprite.drop = { [weak self, weak s] in guard let self, let s else { return }; s.grab = nil; if !s.moved { tapped(s) }; s.age = min(s.age, Doodles.stay - 120) }
    }

    func stop() { if let w = working { w.drawn = 1; working = nil; if case .crouch = p.act { p.start(.idle, 0) } } }
    /// Off the desktop (he's hidden), and back.
    func tuck(_ out: Bool) { if !out { stop(); sheets.forEach { $0.sprite.hide() } } else { sheets.forEach { $0.shownAs = "" } } }
    /// Tidies them all away. They're still on the stack.
    func clear() { stop(); sheets.forEach { $0.sprite.hide() }; sheets = [] }

    // MARK: Every frame

    func update(_ dt: Double, _ mouse: CGPoint) {
        guard d.showing else { return }
        if DesktopPet.trace, !testDrew, d.now > 3, ProcessInfo.processInfo.environment["GLIM_DOODLE"] != nil { testDrew = true; print("DOODLE"); begin(asked: true) }
        if let w = working { drawing(w, dt) }
        else if d.now > nextAt {
            nextAt = d.now + (d.energy == .wild ? .random(in: 360...720) : d.energy == .playful ? .random(in: 900...1800) : .random(in: 1500...3000))
            if Feature.doodles.on, d.unoccupied, !d.kitchen.on, d.play.game == nil { begin() }
        }
        for s in sheets {
            s.age += dt
            if s.grab != nil { s.pos = CGPoint(x: mouse.x - s.grab!.x, y: mouse.y - s.grab!.y) }
            // Fades over its last half minute, then it's gone from the desktop (not from the stack).
            let fade = max(0, min(1, (Doodles.stay - s.age) / 30)), key = "\(Int(s.drawn * 40))-\(Int(fade * 20))-\(Int(s.pos.x))-\(Int(s.pos.y))"
            if key != s.shownAs { s.shownAs = key; s.sprite.draw(DoodleArt.paper(s.doodle, drawn: s.drawn, alpha: fade), at: s.pos) }
            let box = CGRect(x: s.pos.x - 44, y: s.pos.y - 44, width: 88, height: 88)
            s.sprite.reach(mouse, box, s !== working)
        }
        sheets.removeAll { s in let gone = s.age > Doodles.stay && s.grab == nil; if gone { s.sprite.hide() }; return gone }
    }

    private func drawing(_ w: Sheet, _ dt: Double) {
        guard d.able, !d.held, d.play.game == nil else { stop(); return } // picked up or off doing something else: he finishes it later, off-screen
        var crouched = false; if case .crouch = p.act { crouched = true }
        if !crouched, age > 0.3, age < Self.drawFor - 1.2 { stop(); return } // asked to do something else halfway
        age += dt; d.wait(0.6); p.flip = side < 0
        w.drawn = min(1, age / (Self.drawFor - 1.2))
        if age < Self.drawFor - 1.2 {
            if p.faceLeft <= 0.1 { feel([Eyes.squint, .open, .dots].randomElement()!, [Mouth.blep, .flat, .small].randomElement()!, 1.2) }
            scratchIn -= dt; if scratchIn <= 0 { scratchIn = .random(in: 0.25...0.5); Sound.shared.play(.tick) }
            return
        }
        if age - dt < Self.drawFor - 1.2 { p.hop(60); feel(.happy, .smile, 2.2); p.burst(.spark, 5, color: 0xFFE27A, y: -40); Sound.shared.play(.done) }
        if age >= Self.drawFor { working = nil; d.say([w.doodle.caption]) }
    }

    /// Clicked: he tells you about it.
    private func tapped(_ s: Sheet) {
        guard d.able else { return }
        let what = s.doodle.sketch.title.lowercased()
        Sound.shared.play(.tap); feel(.happy, .smile, 1.4)
        say([s.doodle.caption, "That's \(what). I did it earlier. It's on my stack as well.", "Careful. It's still wet. It's crayon. It isn't wet.", "You can drag it. Or leave it. It's quite nice there.", "\(what.prefix(1).uppercased() + what.dropFirst()). I'm quite pleased with that one."])
    }

    // MARK: Menu

    func menu(_ name: String) -> NSMenuItem {
        let top = NSMenuItem(title: "Doodles", action: nil, keyEquivalent: ""), m = NSMenu()
        let draw = NSMenuItem(title: "Draw Something", action: #selector(drawItem), keyEquivalent: ""); draw.target = self; m.addItem(draw)
        if !sheets.isEmpty { let t = NSMenuItem(title: "Tidy Up the Desktop", action: #selector(clearItem), keyEquivalent: ""); t.target = self; m.addItem(t) }
        let auto = NSMenuItem(title: "Draw by Himself Now and Then", action: #selector(flip), keyEquivalent: ""); auto.target = self; auto.state = Feature.doodles.on ? .on : .off; m.addItem(auto)
        m.addItem(.separator())
        let n = d.store.s.doodles.total
        m.addItem(NSMenuItem(title: n == 0 ? "\(name) hasn't drawn anything yet" : "\(n) doodle\(n == 1 ? "" : "s") so far. They're under Art in his book.", action: nil, keyEquivalent: ""))
        top.submenu = m; return top
    }
    @objc private func drawItem() { begin(asked: true) }
    @objc private func clearItem() { clear() }
    @objc private func flip() { Feature.doodles.on.toggle() }
}
