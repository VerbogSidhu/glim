import AppKit

/// Runs the happenings out on the desktop: picks one now and then from the deck, then acts it out
/// with its own little sprites. The desktop pet tells it where he is each frame and lends it his voice.
@MainActor final class DeskHappenings {
    /// Where he is and how he is, each frame. `head` is how tall he stands in points, `low` means he's on the screen's floor.
    struct Stage { var pos = CGPoint.zero, frame = CGRect.zero, head = 90.0, calm = false, free = false, low = true, night = false, energy = 0 }
    var say: ([String]) -> Void = { _ in }
    /// Keep him here for this long, walking to x if given.
    var hold: (Double, Double?) -> Void = { _, _ in }
    var puff: (CGPoint) -> Void = { _ in }
    private let pet: Puppet, store: PetStore, thing = Sprite(), extra = Sprite(), big = Sprite(260)
    private var deck = HappeningDeck(), clock = 0.0, nextAt = 150.0, tested = false, st = Stage()
    /// Asked for from the menu while he was busy (up a wall, say): starts once he's settled, if that's soon.
    private var wanted: (Happening?, Double)?
    private(set) var now: Happening?
    private var age = 0.0, phase = 0, p = CGPoint.zero, v = CGVector.zero, from = 1.0, seed = 0.0, n = 0, spot = 0.0, beat = 0
    var on: Bool { now != nil }
    init(_ pet: Puppet, _ store: PetStore) { self.pet = pet; self.store = store }

    /// Called every frame. Returns where he should be looking, if anywhere in particular.
    func tick(_ dt: Double, _ s: Stage) -> CGPoint? {
        clock += dt; st = s
        if DesktopPet.trace, !tested, clock > 4, let h = ProcessInfo.processInfo.environment["GLIM_HAPPEN"].flatMap(Happening.init(rawValue:)) { tested = true; start(h) }
        if let (h, by) = wanted, now == nil { if clock > by { wanted = nil } else if s.calm { wanted = nil; start(h) } }
        if now == nil, clock > nextAt {
            nextAt = clock + (s.energy == 2 ? .random(in: 50...120) : s.energy == 1 ? .random(in: 150...320) : .random(in: 200...480))
            if s.free, let h = deck.draw(at: clock, night: s.night, low: s.low) { begin(h) }
        }
        guard let h = now else { return nil }
        guard s.frame != .zero, s.calm || h.kind == .rare else { stop(); return nil }
        age += dt; return run(h, dt)
    }
    /// From the menu: this one now, or whatever the deck picks.
    func start(_ asked: Happening?) {
        guard st.calm, st.frame != .zero else { stop(); wanted = (asked, clock + 6); return }
        stop()
        // With everything on cooldown, look two days ahead to find one, but note it as now, or it stays "used" for days.
        if let h = asked { deck.record(h, at: clock); begin(h) } else if let h = deck.draw(at: clock, night: st.night, low: st.low) { begin(h) }
        else if let h = deck.draw(at: clock + 86400 * 2, night: st.night, low: st.low) { deck.last[h] = clock; if h.kind == .rare { deck.rareAt = clock }; begin(h) }
    }
    func stop() { if now != nil { hold(0, nil) }; now = nil; thing.hide(); extra.hide(); big.hide() }
    /// Draws only while something's still happening, so nothing lingers after it ends.
    private func show(_ sp: Sprite, _ c: @autoclosure () -> PixelCanvas, at q: CGPoint) { if now != nil { sp.draw(c(), at: q) } }

    private func begin(_ h: Happening) {
        if DesktopPet.trace { print("HAPPEN \(h)") }
        now = h; age = 0; phase = 0; n = 0; beat = 0; seed = .random(in: 0..<1); v = .zero
        let f = st.frame; from = st.pos.x < f.midX ? 1 : -1 // things come from the roomier side
        switch h {
        case .duckling, .kitty, .yarn, .dustbunny: p = CGPoint(x: from > 0 ? f.maxX + 20 : f.minX - 20, y: f.minY + 16)
        case .firefly, .bee: p = CGPoint(x: st.pos.x + from * 320, y: st.pos.y + st.head + 120)
        case .feather, .treasure: p = CGPoint(x: st.pos.x + from * 50, y: st.pos.y + st.head + 260)
        case .bubblewrap: p = CGPoint(x: aside(46), y: f.maxY - 20)
        case .button, .knock: p = CGPoint(x: aside(40), y: st.pos.y + 16); puff(CGPoint(x: p.x, y: p.y + 6))
        case .clover: p = CGPoint(x: aside(40), y: st.pos.y + 16)
        case .pebble: p = CGPoint(x: aside(90), y: st.pos.y + 16)
        case .jellyfish: p = CGPoint(x: max(f.minX + 60, min(f.maxX - 60, st.pos.x + from * 150)), y: f.minY - 30)
        case .whale: p = CGPoint(x: from > 0 ? f.maxX + 140 : f.minX - 140, y: f.maxY - 120)
        case .stare: p = CGPoint(x: st.pos.x + from * .random(in: 140...280), y: st.pos.y + .random(in: 60...200))
        default: p = st.pos
        }
    }
    /// x a little way off to the roomier side, kept on the screen.
    private func aside(_ d: Double) -> Double { max(st.frame.minX + 30, min(st.frame.maxX - 30, st.pos.x + from * d)) }
    private func clampX(_ x: Double) -> Double { max(st.frame.minX + 50, min(st.frame.maxX - 50, x)) }
    private func next() { phase += 1; age = 0 }
    /// Moves toward a point at a speed. True once there.
    private func go(_ to: CGPoint, _ speed: Double, _ dt: Double) -> Bool {
        let d = hypot(to.x - p.x, to.y - p.y); if d < 4 { return true }
        p.x += (to.x - p.x) / d * min(d, speed * dt); p.y += (to.y - p.y) / d * min(d, speed * dt); return false
    }
    /// True once, the first time a phase reaches t seconds.
    private func at(_ t: Double, _ dt: Double) -> Bool { age >= t && age - dt < t }
    /// True once every `every` seconds.
    private func every(_ e: Double, _ dt: Double) -> Bool { Int(age / e) != Int((age - dt) / e) }
    private func gone() -> Bool { p.x < st.frame.minX - 60 || p.x > st.frame.maxX + 60 }
    private func remember(_ key: String, _ title: String, _ lines: [String]) { if let l = store.recall(key, title), Double.random(in: 0...1) < 0.6 { say([l]) } else { say(lines) } }
    private func sparkle(_ n: Int, _ col: RGB, y: Double = -30) { pet.burst(.spark, n, color: col, y: y) }

    private func run(_ h: Happening, _ dt: Double) -> CGPoint? {
        let s = st, a = age, head = CGPoint(x: s.pos.x, y: s.pos.y + s.head), floor = s.frame.minY + 16, level = s.pos.y + 16
        if h.kind != .rare || h == .golden { hold(0.5, nil) }
        switch h {
        // MARK: Visitors
        case .firefly:
            let lit = phase == 1 ? (sin(a * 2.5) > 0 ? 1.0 : 0.1) : 0.6 + sin(a * 3) * 0.4
            switch phase {
            case 0: if go(CGPoint(x: head.x + from * 44, y: head.y + 14), 130, dt) || a > 10 { next(); say(["A firefly! Hi, little light :3", "Ooh. A tiny lantern. Like me!", "It's glowing at me. I'm glowing back."]) }
            case 1: p.y = head.y + 14 + sin(a * 2) * 6
                if every(2.5, dt) { pet.squashV -= 3; sparkle(5, 0xFFF27A, y: -40); Sound.shared.play(.tick) }
                if a > 10 { next(); pet.start(.happy, 1.6); say(["We were talking! In blinks!", "It said hi. I think. In firefly.", "Blink blink. That means 'friend' :3"]) }
            default: p.x += from * 70 * dt; p.y += 90 * dt; if a > 4 { stop() }
            }
            show(thing, HappenArt.firefly(a, lit: lit), at: p); return p
        case .duckling:
            let walking: Bool
            switch phase {
            case 0: walking = !go(CGPoint(x: s.pos.x + from * 50, y: floor), 90, dt); if !walking || a > 25 { next(); Sound.shared.play(.chirp); pet.start(.crouch, 2); say(["...peep?", "A duckling! Are you lost?", "Hello, tiny. Where's your mum?"]) }
            case 1: walking = false; if a > 2.6 { next(); spot = clampX(s.pos.x - from * .random(in: 280...480)); hold(16, spot); remember("duckling", "duckling", ["It thinks I'm its mum. I'm its mum now.", "Okay. I'm in charge of you now :3", "Follow me, small one!"]) }
            case 2: let behind = s.pos.x + (pet.flip ? 30 : -30); walking = !go(CGPoint(x: behind, y: floor), 150, dt); if every(1.6, dt) { Sound.shared.play(.chirp) }
                if abs(s.pos.x - spot) < 8 || a > 16 { next(); hold(0, nil); pet.start(.happy, 1.6); say(["Good walking! Very good walking.", "We did a parade! A tiny one!", "Best duckling. No contest."]) }
            case 3: walking = false; if a > 2.4 { next(); Sound.shared.play(.chirp); say(["Bye! Call me!", "Off you go! Be good!", "*sniff* They grow up so fast."]) }
            default: walking = true; p.x += from * 80 * dt; if gone() || a > 30 { stop() }
            }
            let left = phase >= 4 ? from < 0 : p.x > s.pos.x; show(thing, HappenArt.duckling(a, walking: walking, left: left), at: p); return p
        case .kitty:
            var pose = 1
            switch phase {
            case 0: pose = go(CGPoint(x: s.pos.x + from * 50, y: floor), 80, dt) ? 1 : 0; if pose == 1 || a > 30 { next(); pet.flip = from < 0; remember("kitty", "kitty", ["A KITTY!", ":3 ...:3", "Oh! A cat! We have the same mouth!"]) }
            case 1: if a > 2.2 { pose = go(CGPoint(x: s.pos.x + from * 28, y: floor), 20, dt) ? 1 : 0 }
                if a > 4.2 { next(); Sound.shared.play(.pop); pet.burst(.heart, 3, y: -30); pet.start(.purr, 3); say(["Boop.", "*boop* :3", "Nose to nose. That's how cats say hi."]) }
            case 2: if a > 3.6 { next(); pet.start(.habit(.nap), 11); say(["It's asleep. I can never move again.", "Shh. Kitty's napping. I'll nap too.", "Cat nap. Literally :3"]) }
            case 3: pose = 2; if every(1.6, dt) { pet.particles.append(Particle(kind: .zed, x: from * 15, y: -8, vx: 3, vy: -10, life: 1.8, color: 0xCDEFFF)) }
                if a > 11 { next(); pet.start(.idle, 0) }
            case 4: if a > 1.2 { next(); say(["Bye, kitty! Visit again :3", "It left. It'll be back. Cats always come back.", "Same time tomorrow, kitty?"]) }
            default: pose = 0; p.x += from * 75 * dt; if gone() || a > 30 { stop() }
            }
            let left = phase >= 5 ? from < 0 : p.x > s.pos.x; show(thing, HappenArt.kitty(a, pose: pose, left: left), at: p); return p
        case .bee:
            switch phase {
            case 0: let to = CGPoint(x: head.x + sin(a * 3) * 20, y: head.y + 12); if go(to, 150, dt) && a > 2 || a > 10 { next(); pet.start(.startle, 0.8); say(["Bzz? Oh no. It thinks I'm a flower.", "I am NOT a flower. ...am I?", "Hold still. Hold still..."]) }
            case 1: p = CGPoint(x: head.x, y: head.y + 12); if every(0.5, dt) { sparkle(2, 0xFFE27A, y: -48) }
                if a > 5 { next(); pet.start(.habit(.sneeze), 2.4) }
            case 2: p = CGPoint(x: head.x, y: head.y + 12); if a > 1.5 { next(); say(["CHOO! Sorry, bee.", "Pollen up my nose!", "Bless me. ...bye bee!"]) }
            default: p.x += from * 140 * dt; p.y += 120 * dt; if a > 3 { stop() }
            }
            show(thing, HappenArt.bee(a, left: phase == 3 ? from < 0 : p.x > head.x), at: p); return p
        // MARK: Finds
        case .feather:
            switch phase {
            case 0: p.y -= 45 * dt; p.x = s.pos.x + sin(a * 1.4) * 30; if p.y <= head.y + 10 || a > 14 { next(); pet.start(.giggle, 2.2); say(["Hehe! It tickles!", "A feather! Hehe, stop it :3", "Landed right on me. Hehe."]) }
            case 1: p = CGPoint(x: head.x, y: head.y + 10); if a > 2.4 { next(); pet.start(.habit(.sneeze), 2.4) }
            case 2: if a < 1.5 { p = CGPoint(x: head.x, y: head.y + 10) } else { p.y += 160 * dt; p.x += from * 60 * dt }; if a > 3.5 { stop(); say(["Bless me.", "...where'd it go?"]) }
            default: break
            }
            show(thing, HappenArt.feather(a), at: p); return p
        case .yarn:
            switch phase {
            case 0: p.x -= from * max(40, 260 - a * 40) * dt; if from > 0 ? p.x <= s.pos.x + 60 : p.x >= s.pos.x - 60 { next(); pet.flip = from < 0; pet.start(.crouch, 1.3); say(["Yarn!!", "Is that... yarn? For me? :3", "Must. Bat. It."]) }
            case 1: if a > 1.4 { next() }
            case 2:
                p.x += v.dx * dt; v.dx *= pow(0.3, dt); if p.x < s.frame.minX + 20 || p.x > s.frame.maxX - 20 { v.dx = -v.dx; p.x = max(s.frame.minX + 20, min(s.frame.maxX - 20, p.x)) }
                if every(1.1, dt) {
                    let d = p.x - s.pos.x
                    if abs(d) < 42 { n += 1; v.dx = (d < 0 ? -1 : 1) * .random(in: 160...260); pet.hop(50); pet.flip = d < 0; pet.start(.happy, 0.5); Sound.shared.play(.tap) } else { hold(1.1, p.x - (d < 0 ? -26 : 26)) }
                    if n >= 5 { next(); v.dx = (p.x < s.pos.x ? -1 : 1) * 700; Sound.shared.play(.boing); say(["MINE. ...it's gone. Worth it.", "I won! The yarn lost.", "*pants happily* :3"]) }
                }
            default: p.x += v.dx * dt; if gone() || a > 6 { stop() }
            }
            p.y = floor; show(thing, HappenArt.yarn(p.x / 6, trail: phase >= 2 ? 1 : 0), at: p); return p
        case .button:
            switch phase {
            case 0: pet.flip = from < 0; if at(0.6, dt) { say(["A big red button.", "Ooh. A button. It says 'do not press'. Probably.", "Must... not... press..."]) }; if a > 3 { next(); pet.start(.sniff, 1.5) }
            case 1: if a > 1.6 { next(); Sound.shared.play(.click); pet.hop(30)
                switch Int(seed * 5) {
                case 0: Sound.shared.play(.done); for _ in 0..<18 { pet.particles.append(Particle(kind: .crumb, x: .random(in: -30...30), y: -70, vx: .random(in: -40...40), vy: .random(in: -40...10), life: 1.4, color: JokeArt.hues.randomElement()!)) }; say(["CONFETTI! I knew it!", "Party button!!", "It's a party! For me! :3"])
                case 1: pet.smallTo = 0.5; pet.smallLeft = 7; Sound.shared.play(.pop); say(["...why am I small.", "Tiny button. Tiny me.", "I pressed it and now I'm fun-sized."])
                case 2: pet.rainbow = true; pet.tint = JokeArt.hues[0]; pet.tintLeft = 8; say(["I'm every colour! :3", "Disco me!", "Ooh, rainbow mode."])
                case 3: store.s.coins += 3; Sound.shared.play(.coin); sparkle(8, 0xF2C14E); say(["Ding! 3 coins!", "It's a coin button! +3!"])
                default: say(["...nothing happened.", "Huh. Nothing. Suspicious.", "It did nothing. I feel tricked."])
                } }
            default: if a > 2.6 { puff(CGPoint(x: p.x, y: p.y + 6)); stop(); return nil }
            }
            show(thing, HappenArt.button(pressed: phase >= 2 || phase == 1 && a > 1.2), at: p); return p
        case .clover:
            switch phase {
            case 0: if at(1.2, dt) { pet.flip = from < 0; pet.start(.sniff, 1.4); say(["Wait. Four leaves?!", "A four-leaf clover! Lucky lucky!", "Is that... is that a LUCKY one?"]) }; if a > 3 { next(); hold(4, p.x - from * 26) }
            default: if a > 2 { let k = Int.random(in: 5...9); store.s.coins += k; Sound.shared.play(.gift); sparkle(12, 0x8FE88A); pet.start(.happy, 1.6); _ = store.recall("clover", "four-leaf clover"); say(["+\(k) lucky coins :3", "Luck acquired. \(k) coins!", "I'll keep it forever. And the \(k) coins."]); stop(); return nil }
            }
            let grow = min(1, a * 1.5); if phase == 0, grow < 1 { let c = PixelCanvas(40, 40); c.blit(HappenArt.clover(a), 0, Int((1 - grow) * 14)); show(thing, c, at: p) } else { show(thing, HappenArt.clover(a), at: p) }; return p
        case .pebble:
            switch phase {
            case 0: if at(1.5, dt) { say(["Ooh. Shiny.", "Is that... a good pebble?", "Something sparkly over there."]); hold(5, p.x - from * 24) }; if a > 1.5, abs(s.pos.x - (p.x - from * 24)) < 8 || a > 7 { next(); pet.flip = from < 0; pet.start(.sniff, 1.5) }
            default: if a > 1.6 { pet.start(.happy, 1.4); Sound.shared.play(.gift); say(["For my collection. It's a good one :3", "Pocketed. Don't tell anyone.", "Best pebble. Top ten pebble."]); stop(); return nil }
            }
            show(thing, HappenArt.pebble(a), at: p); return p
        case .bubblewrap:
            switch phase {
            case 0: v.dy -= 1500 * dt; p.y += v.dy * dt; if p.y <= level { p.y = level; next(); Sound.shared.play(.tap); pet.flip = from < 0; say(["BUBBLE WRAP.", "Oh. Oh yes.", "Is that... bubble wrap? :3"]) }
            case 1: if a > 1.5, every(0.5, dt), n < 8 { n += 1; Sound.shared.play(.pop); pet.squashV += 3; if n % 3 == 0 { pet.hop(24) }; if n == 4 { say(["pop. pop. pop.", "Hehe. POP.", "*pop pop pop*"]) } }
                if n >= 8, a > 6 { next(); pet.start(.happy, 1.6); say(["...all gone. Best minute of my life.", "More? There's no more. Sad.", "I have peaked :3"]) }
            default: if a > 2 { puff(CGPoint(x: p.x, y: p.y + 6)); stop(); return nil }
            }
            show(thing, HappenArt.bubblewrap(popped: n), at: p); return p
        // MARK: Rare
        case .golden:
            if phase == 0 { next(); pet.tint = HappenArt.gold; pet.tintLeft = 16; sparkle(16, HappenArt.gold); Sound.shared.play(.done); pet.start(.happy, 2); remember("golden", "golden moment", ["I feel... shiny :3", "Golden Glim. Limited edition.", "Is it me or am I GLOWING more?"]) }
            if every(0.25, dt) { sparkle(1, HappenArt.gold, y: -.random(in: 10...50)) }
            if a > 16 { stop(); say(["Aww. Back to normal shiny.", "That was a good glow.", "Did you see that? I was GOLD."]) }
            return nil
        case .whale:
            p.x -= from * 42 * dt
            if at(3, dt) { say(["...", "...whale.", "Is that a WHALE?"]) }
            if at(9, dt), s.calm { pet.start(.happy, 1.6); say(["Hi, whale!! HI!!", "It's so big and so calm.", "*whispers* hello, whale :3"]) }
            if gone() && a > 5 || a > 80 { stop(); if s.calm { remember("whale", "whale", ["I saw a whale. Nobody will believe me.", "Bye, whale. Come back someday.", "...was that real?"]) }; return nil }
            show(big, HappenArt.whale(a, left: from > 0), at: p); return p
        case .jellyfish:
            let fade = min(1, a / 2) * (p.y > s.frame.maxY - 60 ? 0.3 : 1)
            p.y += 32 * dt; p.x += sin(a * 0.9) * 12 * dt
            if at(3, dt), s.calm { say(["...is the desktop underwater?", "A jellyfish. In the SKY.", "It's so glowy. Hi, glowy :3"]) }
            if p.y > s.frame.maxY + 40 || a > 40 { stop(); if s.calm { say(["Goodnight, sky jelly.", "I'm going to think about that forever."]) }; return nil }
            show(thing, HappenArt.jellyfish(a, alpha: fade), at: p); return p
        case .meteors:
            let gap = 2.2
            if at(0.4, dt) { pet.start(.happy, 2); say(["A meteor shower!!", "Wish! Wish! Wish!", "So many wishes! I'm rich in wishes :3"]) }
            let k = Int(a / gap), t = a - Double(k) * gap
            if k >= 5 { big.hide(); if a > 5 * gap + 1.5 { stop(); say(["I wished for snacks five times.", "All my wishes were about you. Don't tell.", "Five wishes. Zero regrets."]) }; return nil }
            if k >= n { n = k + 1; seed = .random(in: 0..<1); spot = s.pos.x + .random(in: -260...260) }
            let left = seed < 0.5, q = CGPoint(x: spot + (left ? -1 : 1) * t * 700, y: s.frame.maxY - 80 - seed * 120 - t * 200)
            if t < 1.3 { show(big, VisitArt.star(t, left: left), at: q) } else { big.hide() }; return q
        case .rainbow:
            let fade = min(1, a / 2, max(0, 16 - a) / 2); if at(1.5, dt) { pet.start(.happy, 1.8); say(["A rainbow! Just for me?", "Where does it end? ...oh. Me. It ends at me :3", "Ooh. All the colours."]) }
            if a > 16 { stop(); return nil }
            show(big, HappenArt.rainbow(fade), at: CGPoint(x: s.pos.x, y: s.pos.y + 110)); return CGPoint(x: s.pos.x, y: s.pos.y + 200)
        case .aurora:
            let fade = min(1, a / 3, max(0, 24 - a) / 3); if at(2, dt) { say(["The northern lights! On my desktop!", "So pretty. Shh. Just look.", "The sky is dancing :3"]) }; if at(8, dt), s.calm { pet.start(.purr, 3) }
            if a > 24 { stop(); return nil }
            show(big, HappenArt.aurora(a, alpha: fade), at: CGPoint(x: s.pos.x, y: s.pos.y + 190)); return CGPoint(x: s.pos.x, y: s.pos.y + 240)
        // MARK: Adventures
        case .treasure:
            switch phase {
            case 0: p.y -= 90 * dt; p.x = s.pos.x + from * 20 + sin(a * 3) * 16; show(thing, HappenArt.map(a), at: p)
                if p.y <= head.y + 4 || a > 10 { next(); thing.hide(); pet.start(.sniff, 1.6); spot = clampX(s.pos.x + (Bool.random() ? 1 : -1) * .random(in: 240...520)); if abs(spot - s.pos.x) < 200 { spot = clampX(s.pos.x - (spot - s.pos.x < 0 ? -1 : 1) * 300) }; say(["A MAP!", "X marks the spot! Adventure time :3", "Treasure! There's treasure! Follow me!"]) }
            case 1: show(extra, HappenArt.xMark(), at: CGPoint(x: spot, y: floor)); if a > 1.8 { next(); hold(22, spot) }
            case 2: show(extra, HappenArt.xMark(), at: CGPoint(x: spot, y: floor)); if abs(s.pos.x - spot) < 8 || a > 22 { next(); hold(0, nil); pet.start(.crouch, 3.2); say(["Dig dig dig!", "It's here somewhere...", "*digging noises*"]) }
            case 3: show(extra, HappenArt.xMark(), at: CGPoint(x: spot, y: floor)); if every(0.35, dt) { Sound.shared.play(.tap); pet.particles.append(Particle(kind: .crumb, x: .random(in: -10...10), y: -2, vx: .random(in: -50...50), vy: -40, life: 0.6, color: 0xB08A5A)) }; if a > 3.2 { next(); Sound.shared.play(.knock) }
            case 4: show(extra, HappenArt.chest(open: a > 1, t: a), at: CGPoint(x: spot + from * 34, y: floor))
                if at(1, dt) { n = .random(in: 8...15); store.s.coins += n; Sound.shared.play(.gift); sparkle(14, HappenArt.gold); pet.start(.happy, 2); remember("treasure", "treasure", ["TREASURE! \(n) coins!", "I'm a pirate now. \(n) coins :3", "\(n) coins! The map was REAL!"]) }
                if a > 4 { puff(CGPoint(x: spot + from * 34, y: floor + 6)); stop() }
            default: break
            }
            return phase == 0 ? p : CGPoint(x: spot, y: floor)
        case .dustbunny:
            var poof = 0.0
            switch phase {
            case 0: p.x -= from * 200 * dt; if abs(p.x - s.pos.x) < 220 { next(); pet.start(.startle, 0.8); say(["A dust bunny!", "Get it!!", "Something FLUFFY moved!"]); spot = clampX(p.x - from * .random(in: 160...300)) }
            case 1, 2, 3:
                if go(CGPoint(x: spot, y: floor), 170, dt), a > 1.2 { spot = clampX(p.x + (Bool.random() ? 1 : -1) * .random(in: 160...320)); next() }
                hold(1, p.x)
            case 4: hold(1, p.x); if abs(p.x - s.pos.x) < 28 || a > 6 { next(); pet.hop(80); Sound.shared.play(.boing) }
            default: poof = min(1, a); if a > 1.2 { stop(); pet.start(.happy, 1.2); say(["Got it! ...it was dust.", "I caught... fluff. Victory?", "Victory! Achoo :3"]); return nil }
            }
            p.y = floor; show(thing, HappenArt.dustbunny(a, left: phase == 0 ? from > 0 : spot < p.x, poof: poof), at: p); return p
        // MARK: Antics
        case .stare:
            switch phase {
            case 0: if at(1.2, dt) { say(["...", "...do you see that?", "*stares*"]) }; if a > 6.5 { next(); pet.start(.startle, 1); pet.hop(70); Sound.shared.play(.eek); say(["NOPE.", "It moved. It MOVED.", "I'm leaving."]); hold(3, clampX(s.pos.x - from * 260)) }; return p
            default: if a > 3.5 { stop(); say(["...it was nothing. Probably :3", "We don't talk about that spot.", "Okay. I'm fine. I'm fine."]) }; return nil
            }
        case .loaf:
            if phase == 0 { next(); pet.start(.purr, 9); say(["Loaf mode :3", "I am a loaf now. Do not disturb the loaf.", "*tucks feet in*"]) }
            if a > 9.5 { stop() }; return nil
        case .knock:
            switch phase {
            case 0: pet.flip = from < 0; if at(1.6, dt) { say(["...", "*looks at you*", "*looks at the cup*"]) }; if a > 3.6 { next(); pet.squashV += 4; v.dx = from * 80 }
                show(thing, HappenArt.cup(tipped: false), at: p); return a < 1.6 || a > 3 ? p : nil
            case 1: p.x += v.dx * dt; if a > 0.35 { next(); Sound.shared.play(.crack); for _ in 0..<6 { pet.particles.append(Particle(kind: .drop, x: from * 30 + .random(in: -4...4), y: -6, vx: from * .random(in: 10...40), vy: -.random(in: 10...30), life: 0.7)) } }
                show(thing, HappenArt.cup(tipped: false), at: p); return p
            default: if at(0.6, dt) { pet.start(.giggle, 1.6); say(["Oops :3", "It was like that when I got here.", "No regrets."]) }; if a > 3 { puff(CGPoint(x: p.x, y: p.y + 6)); stop(); return nil }
                show(thing, HappenArt.cup(tipped: true), at: p); return p
            }
        case .mrrp:
            if phase == 0 { next(); Sound.shared.play(.chirp); pet.start(.purr, 2.6); if Bool.random() { pet.burst(.heart, 2, y: -36) }; say(["mrrp?", "mrrp :3", "prrrrr.", "mrrrow?"]) }
            if a > 3 { stop() }; return nil
        case .tail:
            if phase == 0 { next(); say(["Wait. Something's behind me.", "My glow! It's following me!", "Who's back there?!"]) }
            else if phase == 1 { if a > 0.8, every(0.2, dt) { pet.flip.toggle(); pet.squashV += 2 }; if a > 3.6 { next(); pet.start(.dizzy, 2.2); say(["Almost had it.", "It's too fast :3", "I'll get it next time. I always say that."]) } }
            else if a > 2.4 { stop() }; return nil
        case .count:
            if at(0.2, dt) { say(["1... 2... 3..."]) }; if at(3, dt) { say(["4... 5... 6..."]) }
            if at(6, dt) { pet.start(.startle, 0.6); say(["...what was I counting?", "...I forgot what I was counting :3", "...7? Is it 7? Sure. 7."]) }
            if a > 8.5 { stop() }; return nil
        case .faces:
            let faces = [">:3", ":D", "owo", "^-^", ":0", "=w=", "o3o", ":P"]
            if n == 0 || every(1.7, dt) { n += 1; pet.hop(26); if n <= 3 { say([faces[(Int(seed * 8) + n * 3) % faces.count]]) } else if n == 4 { say([":3"]) } else { pet.start(.happy, 1.4); say(["Perfect. ':3' is the one.", "Nailed it. :3 forever.", "That's my good side :3"]); stop() } }
            return nil
        }
    }
}
