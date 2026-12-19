import AppKit

/// Cooking with Glim out on the desktop. A little pot appears beside him, two things from the pantry go in one at a
/// time (he has opinions about each), he stirs and hums, and out pops a dish for the pantry with a face to match.
/// Started from his menu: a recipe you know, his own pick, or anything you like, one ingredient at a time.
@MainActor final class Kitchen: NSObject {
    private enum Phase { case off, set, toss, wait, stir, pop, taste, done }
    private unowned let d: DesktopPet
    private var p: Puppet { d.puppet }
    private let potSprite = Sprite(), bit = Sprite()
    /// What's in the pot, what's still to go in, and what came out.
    private var pot: [Food] = [], queue: [Food] = [], made: (dish: Food, fresh: Bool)?
    private var phase = Phase.off, age = 0.0, was = -1.0, side = 1.0, spot = CGPoint.zero, splash = 0.0, said: Set<String> = []
    var on: Bool { phase != .off }
    init(_ d: DesktopPet) { self.d = d }

    private func say(_ lines: [String]) { let fresh = lines.filter { !said.contains($0) }, l = (fresh.isEmpty ? lines : fresh).randomElement()!; said.subtract(lines); said.insert(l); d.say([l]) }
    private func feel(_ e: Eyes, _ m: Mouth, _ s: Double = 1.8, _ mark: Mark? = nil) { p.face = (e, m); p.faceLeft = s; if let mark { p.markOn = mark; p.markLeft = s } }
    private func next(_ ph: Phase) { phase = ph; age = 0; was = -1 }
    /// True once, the first time this phase reaches t seconds. A new phase's first frame already has age > 0, so "right away" is at(0.001).
    private func at(_ t: Double) -> Bool { age >= t && was < t }
    private var have: [Food] { Food.ingredients.filter { (d.store.s.pantry[$0.rawValue] ?? 0) > 0 } }

    // MARK: Starting

    /// Two things to cook, or one to start the pot with (the next comes from the menu).
    func begin(_ fs: [Food]) {
        if phase == .wait, fs.count == 1, !pot.contains(fs[0]) { queue = fs; next(.toss); return }
        guard !on, d.able, d.onFloor, d.play.game == nil, let f = d.floorFrame else { if !d.onFloor { say(["Put me down first! I can't cook up here.", "Floor first, then cooking."]) }; return }
        d.calm(); d.play.stop(); d.store.settleTastes()
        side = d.spot.x < f.midX ? 1 : -1; spot = CGPoint(x: max(f.minX + 40, min(f.maxX - 40, d.spot.x + side * 54)), y: d.spot.y + 30)
        if abs(spot.x - d.spot.x) < 30 { side = -side; spot.x = d.spot.x + side * 54 } // up against the edge: the other side
        pot = []; queue = fs; made = nil; splash = 0; next(.set); Sound.shared.play(.pop)
        say(["Cooking time! Goggles on. Safety first.", "*ties on an invisible apron*", "Chef \(d.store.s.name), reporting for duty!", "Ooh, are we cooking? We're cooking!"])
    }
    func stop() { phase = .off; potSprite.hide(); bit.hide(); queue = []; pot = [] }

    // MARK: Every frame

    func update(_ dt: Double) {
        guard on else { return }
        guard d.showing, d.able, !d.held, d.play.game == nil else { stop(); return } // picked up, asleep, or off playing: the dish (if any) is already in the pantry
        was = age; age += dt; splash = max(0, splash - dt * 2.5)
        d.wait(0.6); p.flip = side < 0
        let boil = phase == .stir ? min(1, age / 0.8) : phase == .pop ? max(0, 1 - age) : 0, done = phase == .pop || phase == .taste || phase == .done
        potSprite.draw(KitchenArt.pot(d.now, stew: KitchenArt.stew(pot), boil: boil, splash: splash, done: done && made?.dish != .mysterymush), at: spot)
        switch phase {
        case .off: break
        case .set: if age > 0.8 { if queue.isEmpty { next(.wait) } else { next(.toss) } }
        case .toss: toss()
        case .wait: waiting()
        case .stir: stir()
        case .pop: popOut()
        case .taste: taste()
        case .done:
            if let m = made { let k = min(1, age), x0 = Double(spot.x), x1 = Double(d.spot.x); bit.draw(KitchenArt.held(m.dish), at: CGPoint(x: x0 + (x1 - x0) * k, y: Double(spot.y) + 60 - k * 40)) }
            if age > 1.1 { finish() }
        }
    }

    /// One thing arcs from over his head into the pot.
    private func toss() {
        guard let f = queue.first else { next(.wait); return }
        if at(0.001) { p.hop(70); react(f) }
        let k = min(1, max(0, (age - 0.35) / 0.75)), from = CGPoint(x: d.spot.x, y: d.spot.y + 95)
        if age < 0.35 { bit.draw(KitchenArt.held(f), at: CGPoint(x: from.x, y: from.y + age * 30)); return }
        let x0 = Double(from.x), y0 = Double(from.y) + 10, x1 = Double(spot.x), y1 = Double(spot.y) + 4, hop = sin(k * .pi) * 45
        bit.draw(KitchenArt.held(f), at: CGPoint(x: x0 + (x1 - x0) * k, y: y0 + (y1 - y0) * k + hop))
        guard k >= 1 else { return }
        bit.hide(); Sound.shared.play(.squelch); splash = 1; pot.append(f); queue.removeFirst()
        if pot.count >= 2 { cook() } else if queue.isEmpty { next(.wait) } else { next(.toss); age = -0.3 }
    }
    /// What he thinks of each thing as it goes in.
    private func react(_ f: Food) {
        let n = f.title.lowercased()
        switch d.store.opinion(f) {
        case .yuck: feel(.squint, .wobble, 2, .sweat); say(["...\(n)? In MY pot? Hmph. Fine.", "Ew, \(n). It'd better be hiding in something good.", "\(f.title)?! *holds nose* okay. Okay."])
        case .favourite: feel(.heart, .grin, 1.8, .love); say(["\(f.title)! My FAVOURITE goes in!", "Ooh, \(n)! Great start."])
        case .likes, .craving: feel(.sparkle, .grin); say(["\(f.title). Good choice.", "Yes, \(n)! *wiggle*", "\(f.title)! You know me so well."])
        default: feel(.happy, .smile, 1); say(Food.crops.contains(f) ? ["Fresh from our garden!", "\(f.title), from our very own pots!"] : ["In you go, \(n)!", "*plop*", "\(f.title)! Splish.", "Bye bye, \(n). See you in a minute."])
        }
    }
    /// One thing in, waiting for you to pick the next from the menu.
    private func waiting() {
        if at(0.2), let a = pot.first {
            let s = d.store.s, maybe = Food.dishes.filter { !s.knows($0) && $0.recipe?.contains(a) == true }.randomElement()?.parts.first { $0 != a }
            if let m = maybe, Bool.random() { say(["Hmm... I bet \(a.title.lowercased()) and \(m.title.lowercased()) would be friends.", "My whiskers say: \(m.title.lowercased()). Don't ask how."]) }
            else { say(["What else goes in? Pick from my menu.", "One more thing! *peers into the pot*", "It's lonely in there. Add a friend?"]) }
        }
        if at(25) { feel(.sleepy, .small, 2); say(["*stares at the pot*", "Take your time. I'll wait."]) }
        if age > 45 { say(["Nevermind. I'll put it back for later.", "Pot's going cold. Another time!"]); stop() }
    }
    private func cook() {
        guard pot.count == 2, let r = d.store.cook(pot[0], pot[1]) else { say(["Oh! We ran out. Sorry pot.", "Hm, the pantry's missing something."]); stop(); return }
        made = (r.0, r.isNew); next(.stir)
    }
    /// Stir, bob, hum.
    private func stir() {
        if at(0.3) { say(["Stir. Stir. Stir.", "*hums a cooking song*", "Secret ingredient: love. And crumbs.", "Bubble bubble.", "Don't peek! ...okay you can peek.", "Round and round and round..."]) }
        if Int(age / 0.5) != Int(max(0, was) / 0.5) { p.squashV += 5; feel(Int(age / 0.5) % 2 == 0 ? .closed : .happy, .smile, 0.6) }
        if age > 3.4 { next(.pop) }
    }
    /// Out it comes, and how he takes it.
    private func popOut() {
        guard let m = made else { stop(); return }
        let k = min(1, age / 0.6), t = m.dish.title, sparkly = KitchenArt.held(m.dish)
        if m.dish != .mysterymush { for i in 0..<4 { let a = d.now * 3 + Double(i) * 1.57; sparkly.set(20 + Int(cos(a) * 13), 20 + Int(sin(a) * 13), 0xFFF3A0) } }
        bit.draw(sparkly, at: CGPoint(x: spot.x, y: spot.y + 8 + k * 52))
        guard at(0.5) else { if age > 2.4 { next(.taste) }; return }
        let o = d.store.opinion(m.dish)
        if m.dish == .mysterymush { Sound.shared.play(.hurt); feel(.dots, .wobble, 2.4, .what); say(["...it's looking at me.", "Mystery mush. I'm so sorry.", "I don't know what we made. Neither does it.", "It's... a texture. :<"]); return }
        Sound.shared.play(.gift)
        if m.fresh { p.hop(110); p.burst(.heart, 5); feel(.sparkle, .grin, 2.4, .bang); say(["I MADE A THING! \(t)!", "New recipe! \(t)! Write it down, write it down!", "\(t)! We're geniuses. Tiny geniuses."]) }
        else if o == .sneaky, let y = d.store.s.tastes.yuck { feel(.smug, .smile, 2.2); say(["There's \(y.title.lowercased()) in it, isn't there. ...I'll allow it.", "You can't fool me. But it smells good, so."]) }
        else if [.favourite, .likes, .fancy, .craving].contains(o) { p.burst(.heart, 3); feel(.heart, .grin, 2.2); say(["\(t)! Golden. Not burnt. Golden.", "\(t)! My tummy's already clapping.", "Ooh, \(t.lowercased()). Yes yes yes."]) }
        else { p.burst(.spark, 5); feel(.happy, .grin, 2); say(["\(t), perfected.", "\(t)! Just like last time. Better, even.", "Ta-da! \(t)!"]) }
    }
    /// A chef's taste, sometimes. It doesn't come out of the pantry.
    private func taste() {
        guard let m = made else { stop(); return }
        bit.draw(KitchenArt.held(m.dish), at: CGPoint(x: spot.x, y: spot.y + 60))
        if at(0.1) {
            if m.dish == .mysterymush { p.start(.refuse, 1.2); feel(.squint, .blep, 1.6); say(["*tiny taste* ...blep. No.", "*sniff* ...I'll let you have this one."]) }
            else if Double.random(in: 0...1) < 0.6 { p.start(.eat(m.dish), 1.4); Sound.shared.play(.eat); d.store.s.food = min(100, d.store.s.food + 2); say(["Chef's taste! Mmm.", "*sneaks a nibble* For quality control.", "Just checking it's good. It's good."]) }
            else { say(["Into the pantry it goes!", "Saved it for you. In the pantry.", "For later. Don't let me eat it all."]) }
        }
        if age > 1.8 { next(.done) }
    }
    private func finish() {
        let s = d.store; s.s.tastes.cooked += 1
        s.unlock("sous"); if s.s.tastes.cooked >= 10 { s.unlock("kitchen10") }
        stop()
    }

    // MARK: Menu

    func menu(_ name: String) -> NSMenuItem {
        let top = NSMenuItem(title: "Cook with \(name)", action: nil, keyEquivalent: ""), m = NSMenu(), s = d.store.s, have = self.have
        func add(_ t: String, _ a: Selector?, _ r: String? = nil) { let i = NSMenuItem(title: t, action: a, keyEquivalent: ""); i.target = a == nil ? nil : self; i.representedObject = r; m.addItem(i) }
        if phase == .wait, let a = pot.first {
            add("In the pot: \(a.title). Add...", nil)
            for f in have where f != a { add("\(f.title) (\(s.pantry[f.rawValue]!))", #selector(chose(_:)), f.rawValue) }
            m.addItem(.separator())
        }
        if on { add("Stop Cooking", #selector(quit)) }
        else if have.count < 2 { add("Needs two different things in the pantry", nil) }
        else {
            add("\(name)\u{2019}s choice", #selector(surprise))
            let known = s.knownDishes.filter { $0 != .mysterymush && $0.parts.allSatisfy(have.contains) }
            if !known.isEmpty { m.addItem(.separator()); add("Recipes we know", nil); for k in known { add("\(k.title) (\(k.parts.map(\.title).joined(separator: " + ")))", #selector(recipe(_:)), k.rawValue) } }
            m.addItem(.separator())
            let first = NSMenuItem(title: "Put something in the pot", action: nil, keyEquivalent: ""), fm = NSMenu()
            for f in have { let i = NSMenuItem(title: "\(f.title) (\(s.pantry[f.rawValue]!))", action: #selector(chose(_:)), keyEquivalent: ""); i.target = self; i.representedObject = f.rawValue; fm.addItem(i) }
            first.submenu = fm; m.addItem(first)
            m.addItem(.separator()); add("Psst: try hiding my least favourite in something. I won't notice. I'll notice.", nil)
        }
        top.submenu = m; return top
    }
    @objc private func chose(_ i: NSMenuItem) { if let r = i.representedObject as? String, let f = Food(rawValue: r) { begin([f]) } }
    @objc private func recipe(_ i: NSMenuItem) { if let r = i.representedObject as? String, let f = Food(rawValue: r), f.parts.count == 2 { begin(f.parts) } }
    @objc private func quit() { say(["Okay, kitchen's closed.", "Cleaning up! *clatter*"]); stop() }
    /// He picks: often something he knows, otherwise two things he fancies, never his least favourite if he can help it.
    @objc private func surprise() {
        let s = d.store.s, have = self.have, known = s.knownDishes.filter { $0 != .mysterymush && $0.parts.allSatisfy(have.contains) }
        if let k = known.randomElement(), Double.random(in: 0...1) < 0.55 { begin(k.parts); return }
        let nice = have.filter { $0 != s.tastes.yuck }, pool = nice.count >= 2 ? nice : have, keen = pool.filter { $0 == s.favourite || s.tastes.likes.contains($0) }
        guard let a = (keen.randomElement() ?? pool.randomElement()), let b = pool.filter({ $0 != a }).randomElement() else { return }
        begin([a, b])
    }
}
