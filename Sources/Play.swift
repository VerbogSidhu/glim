import AppKit

/// Ways to play with Glim on the desktop, all started by you: boops, squishes, scrolling him, shaking him, the pointer as a
/// laser dot, nuzzles and slow blinks, little games from his menu, and presents he brings back when he's been loved on.
/// Only where the pointer is and what it does to him is used. Nothing is clicked, typed or read.
@MainActor final class Play: NSObject {
    enum Game: String, CaseIterable {
        case fetch, laser, hide, sneak, stare, treat
        var title: String { switch self { case .fetch: "Fetch"; case .laser: "Laser pointer"; case .hide: "Hide and seek"; case .sneak: "Sneak up on me"; case .stare: "Staring contest"; case .treat: "Toss a treat" } }
    }
    enum Gift: CaseIterable { case leaf, pebble, flower, bug, button, drawing }
    private unowned let d: DesktopPet
    private var p: Puppet { d.puppet }
    private(set) var game: Game?
    /// Something of ours is going on that wants every frame.
    var busy: Bool { game != nil || hunt > 0 || treat != nil || pressAt != nil }
    private var gAge = 0.0, gPhase = 0, gN = 0, gNext = 0.0, gGrace = 0.0, gLooking = false
    private var lastM = NSEvent.mouseLocation, still = 0.0, boops: [Double] = [], pressAt: Double?, scrollSum = 0.0, scrollLine = -99.0, snoozeAt = -99.0
    private var heldAt: Double?, shakeDir = 0.0, lastCarry = CGPoint.zero, flips: [Double] = [], shaken = 0, comfy = 0.0, saidComfy = false, coinAt = -9999.0
    private var nuzzleAt = -99.0, blinkAt = -99.0, jit: [Double] = [], jDir = 0.0, hunt = 0, huntAge = 0.0, huntN = 0, huntAt = -99.0
    private var idleIn = 0.0, afk = false, lastLedge: CGRect?, quake = 0.0, quakeAt = -99.0, fellOff = false
    private let giftSprite = Sprite(), treatSprite = Sprite()
    private var gift: Gift?, giftPos = CGPoint.zero, giftAge = 0.0, petsSeen = -1, nextGift = 900.0
    private var brought = 0, caught = false
    private var treat: CGPoint?, treatVY = 0.0, treatDown = false, treatAge = 0.0, treats: [Double] = []
    init(_ d: DesktopPet) { self.d = d }
    private var now: Double { d.now }
    private var said: Set<String> = []
    /// Never the same line twice running from the same handful.
    private func say(_ lines: [String]) { let fresh = lines.filter { !said.contains($0) }, l = (fresh.isEmpty ? lines : fresh).randomElement()!; said.subtract(lines); said.insert(l); d.say([l]) }
    private func roll(_ c: Double) -> Bool { DesktopPet.twisty || Double.random(in: 0...1) < c }
    /// Holds a face for a moment. It wins over whatever else he's doing.
    private func face(_ e: Eyes, _ m: Mouth, _ s: Double = 0.12) { p.face = (e, m); p.faceLeft = s }
    private func clampX(_ x: Double) -> Double { guard let f = d.floorFrame else { return x }; return max(f.minX + 40, min(f.maxX - 40, x)) }

    func update(_ dt: Double, _ m: CGPoint) {
        let speed = hypot(m.x - lastM.x, m.y - lastM.y) / max(dt, 0.01); defer { lastM = m }
        still = speed < 25 ? still + dt : 0; scrollSum = max(0, scrollSum - 300 * dt)
        runTreat(dt); runGift(dt, m)
        guard d.able else { if game != nil { stop() }; hunt = 0; if afk { afk = false; d.unwait() }; return } // or an hour's wait outlives his nap
        if d.held { if game == .hide, gPhase == 2 { found() } else if game != nil { stop() }; hunt = 0; fellOff = false; holding(dt, speed); return }
        windows(dt); jitter(m)
        if let g = game { gAge += dt; run(g, dt, m, speed); return }
        squish(dt)
        if hunt > 0 { stalk(dt, m, game: false); return }
        away(dt, m); if afk { return }
        pointer(dt, m); presents(dt)
    }

    // MARK: Hands on

    func pressed() { pressAt = now }
    /// Hold the button down on him and he squishes flat. Let go and he springs back.
    private func squish(_ dt: Double) {
        guard let t = pressAt else { return }
        guard NSEvent.pressedMouseButtons & 1 != 0, d.onFloor else { pressAt = nil; return }
        let a = now - t; guard a > 0.35 else { return }
        if a - dt <= 0.35 { Sound.shared.play(.squelch) }
        p.squash = min(0.75, (a - 0.35) * 2.2); p.squashV = 0; face(.closed, .small)
    }
    /// A click on him. True if it was used up here, so it isn't also a pat.
    func tapped(_ count: Int) -> Bool {
        let held = pressAt.map { now - $0 } ?? 0; pressAt = nil
        if game == .hide { if gPhase == 2 { found() }; return true }
        if game == .sneak || game == .stare { return true }
        if d.store.s.asleep { if count == 1, now - snoozeAt > 30 { snoozeAt = now; say(["mrr... five more minutes", "zzz...", "*sleepy blep*"]) }; return false }
        guard d.able else { return false }
        if held > 0.5, count == 1 { p.squashV -= 16; p.hop(90); Sound.shared.play(.boing); p.burst(.heart, 3, y: -34); d.store.pet(); say(["Sproing!", "Again! Again!", "I'm squishy. It's true.", "mlem"]); return true }
        boops.append(now); boops.removeAll { now - $0 > 2.5 }
        if count == 2 { return false } // a double-click still opens his lantern
        switch boops.count {
        case 1: if roll(0.25) { say(["boop", "mrrp!", "*boop received*", "hehe. boop.", "Finally. My nose."]) }; return false
        case 3: say(["boop boop boop!", "That's a lot of boops.", "Boop overload."]); return false
        case 5: p.start(.refuse, 1); face(.open, .flat, 1.4); Sound.shared.play(.knock); say(["Hey. HEY. >:3", "One more boop and I'm getting you.", "I'm warning you."]); return true
        case 6: return true
        case 7...: boops = []; d.hugPointer(); p.burst(.heart, 4, y: -30); Sound.shared.play(.chirp); say(["GOTCHA!", "Now YOU'RE booped!", "Mine now. Finders keepers!", "Revenge! Cuddly revenge!"]); return true
        default: return false
        }
    }
    /// Scrolling over him stretches him tall and squashes him flat.
    func scrolled(_ dy: Double) {
        guard d.able, d.onFloor, game == nil else { return }
        p.squashV += max(-7, min(7, -dy * 0.5)); scrollSum += abs(dy)
        guard scrollSum > 500, now - scrollLine > 8 else { return }
        scrollLine = now
        if scrollSum > 1400 { p.start(.dizzy, 2); say(["Too much scrolling...", "I'm not a web page!"]) } else { say(["I'm a slinky!", "Boing boing boing", "Stretchy Glim!", "Up, down, up, down..."]) }
    }
    /// Being carried: shake him and things fall out; hold him still and he gets comfy.
    private func holding(_ dt: Double, _ speed: Double) {
        if heldAt == nil { heldAt = now; flips = []; shaken = 0; comfy = 0; saidComfy = false }
        comfy = speed < 40 ? comfy + dt : max(0, comfy - dt * 3)
        if comfy > 3 { face(.happy, .smile); if Double.random(in: 0...1) < dt * 0.8 { p.burst(.heart, 1, y: -34) } }
        if comfy > 6, !saidComfy { saidComfy = true; say(["comfy.", "*purrs in your hand*", "Carry me forever. That's an order.", "I could nap here."]) }
    }
    func carried(_ m: CGPoint) {
        let dx = m.x - lastCarry.x; lastCarry = m
        guard heldAt != nil, abs(dx) > 5 else { return }
        let k: Double = dx > 0 ? 1 : -1; if k != shakeDir { shakeDir = k; flips.append(now) }
        flips.removeAll { now - $0 > 1.2 }; guard flips.count >= 6 else { return }
        flips = []; shaken += 1; comfy = 0; Sound.shared.play(.tick); face(.dizzy, .small, 1.6)
        if shaken == 1 { say(["WAAAAH", "The room is SPINNING", "mrrrrrrrrrp!", "I'm not a snow globe!"]) }
        else if shaken == 3, now - coinAt > 900 { coinAt = now; d.store.s.coins += 1; Sound.shared.play(.coin); p.burst(.spark, 8, color: 0xF2C14E); say(["A coin fell out of me?!", "That was my lunch money.", "Fine. ONE coin. Now stop."]) }
    }
    func released() {
        defer { heldAt = nil; comfy = 0; flips = []; shaken = 0; pressAt = nil }
        if shaken >= 2 { p.start(.dizzy, 2.6); d.later(1.8) { [self] in say(["Everything's still spinning.", "Which way is down? Oh. That way."]) } }
        else if comfy > 6 { say(["Nooo. Again! Again!", "Aww. Over already?"]) }
    }

    // MARK: The pointer

    /// The pointer wiggling about on the floor in front of him is a laser dot, obviously.
    private func jitter(_ m: CGPoint) {
        let me = d.spot
        if d.onFloor, m.y > me.y - 12, m.y < me.y + 60, abs(m.x - me.x) > 30, abs(m.x - me.x) < 520, abs(m.x - lastM.x) > 2 { let k: Double = m.x > lastM.x ? 1 : -1; if k != jDir { jDir = k; jit.append(now) } }
        jit.removeAll { now - $0 > 1.6 }
    }
    private func pointer(_ dt: Double, _ m: CGPoint) {
        guard d.unoccupied, !d.store.s.asleep, Feature.pointerPlay.on else { jit = []; return }
        let me = d.spot, far = hypot(m.x - me.x, m.y - me.y - 45), over = d.touching(m)
        if jit.count >= 5, now - huntAt > 15 { jit = []; hunt = 1; huntAge = 0; huntN = 0; return }
        // Resting the pointer on his head: he pushes up into it.
        if over, still > 1.2, now - nuzzleAt > 3.5, NSEvent.pressedMouseButtons == 0 {
            nuzzleAt = now; p.start(.purr, 1.6); p.hop(30); p.squashV -= 4; p.burst(.heart, 1, y: -36); d.store.pet()
            if roll(0.35) { say(["*headbutt*", "mrrp.", "*nuzzles your pointer*", "scritches pls", "more. MORE."]) }
        }
        // Resting it nearby, calm: a slow blink, which is how cats say it.
        if !over, far > 60, far < 240, still > 6, now - blinkAt > 50 {
            blinkAt = now; face(.closed, .smile, 1.1); d.later(1.2) { [self] in p.burst(.heart, 1, y: -34) }
            if roll(0.3) { say(["*slow blink*", "(a slow blink means I trust you)"]) }
        }
    }
    /// Crouch, wiggle, pounce. The pointer is the dot.
    private func stalk(_ dt: Double, _ m: CGPoint, game: Bool) {
        huntAge += dt; let me = d.spot
        if hunt == 1 {
            guard d.onFloor else { if huntAge > 4 { hunt = 0 }; return }
            d.wait(0.5); p.flip = m.x < me.x; if case .crouch = p.act {} else { p.start(.crouch, 3) }; p.squash += sin(now * 34) * 0.03
            if huntAge > (game ? 0.6 : 0.9) { hunt = 2; huntAge = 0; p.start(.idle, 0); d.pounce(to: clampX(me.x + max(-380, min(380, m.x - me.x)))) }
            return
        }
        guard d.onFloor, huntAge > 0.15 else { if huntAge > 4 { hunt = 0 }; return }
        huntN += 1; huntAt = now
        if abs(m.x - me.x) < 44, m.y < me.y + 90, m.y > me.y - 30 { Sound.shared.play(.pop); p.start(.happy, 1); p.burst(.heart, 2, y: -30); if roll(0.6) { say(["GOT IT!", "Caught the dot!", "I got it! ...I think? *checks paws*", "Mine. :3"]) } }
        else if roll(0.3) { say(["It's too FAST!", "Where'd it go??", "Sneaky dot.", ">:3"]) }
        let more = game ? gAge < 25 : now - (jit.last ?? -9) < 2 && huntN < 6
        if more { hunt = 1; huntAge = 0 } else { hunt = 0; if !game, huntN >= 6 { say(["I'll get it next time >:3", "Okay. Break. That dot is GOOD."]) } }
    }
    /// Gone a while? He sits under the pointer and waits. Back? He's thrilled.
    private func away(_ dt: Double, _ m: CGPoint) {
        idleIn -= dt
        if idleIn <= 0 {
            idleIn = 1; let idle = Senses.idleSeconds
            if !afk, idle > 300, d.unoccupied, Feature.afkWait.on { afk = true; d.wait(3600, to: clampX(m.x)) }
            else if afk, idle < 2 || !d.waiting || !Feature.afkWait.on { afk = false; d.unwait(); guard idle < 2 else { return }; p.start(.happy, 1.6); p.hop(80); p.burst(.heart, 5, y: -30); Sound.shared.play(.chirp); say(["You're back!", "I waited SO long. (I napped.)", "Welcome back! I guarded your pointer.", "There you are! Take your time next time. I'll wait."]) }
        }
        if afk, d.arrived { face(.closed, .smile, 0.3); p.look = (0, -1); if Double.random(in: 0...1) < dt * 0.7 { p.particles.append(Particle(kind: .zed, x: 10, y: -32, vx: 5, vy: -9, life: 2, color: 0xC9D6FF)) } }
    }

    // MARK: The desktop

    /// Riding a window you're dragging, and falling when one goes away under him.
    private func windows(_ dt: Double) {
        let r = d.ledgeRect; defer { lastLedge = r }
        if let r, let was = lastLedge, abs(r.width - was.width) < 1, abs(r.height - was.height) < 1 { quake = quake * pow(0.1, dt) + hypot(r.minX - was.minX, r.maxY - was.maxY) } else { quake = 0 }
        if quake > 90, d.onFloor { p.squashV += sin(now * 40) * 1.2; face(.wide, .small); if now - quakeAt > 12 { quakeAt = now; say(["EARTHQUAKE!", "Wheee! Window ride!", "Where are we going?!", "Hold on tight!"]) } }
        if lastLedge != nil, r == nil, d.inAir, abs(d.vy) < 1 { fellOff = true }
        if fellOff, d.onFloor { fellOff = false; p.start(.dizzy, 1.4); say(["HEY. I was sitting there!", "Who moved my window?!", "Rude. I was napping up there."]) }
    }

    // MARK: Presents

    /// After lots of love he brings you something. Point at it to take it.
    private func presents(_ dt: Double) {
        let pets = d.store.s.pets; if petsSeen < 0 { petsSeen = pets }
        guard gift == nil, Feature.presents.on, now > nextGift, pets - petsSeen >= 12, d.unoccupied, d.onFloor, roll(dt * 0.2) else { return }
        petsSeen = pets; nextGift = now + .random(in: 900...1800)
        let k = Gift.allCases.randomElement()!, x = clampX(d.spot.x + (p.flip ? -34 : 34))
        d.wait(3); p.start(.sniff, 1.2); say(["I got you something!", "Wait there. I have a present.", "Close your eyes! ...okay, open."])
        d.later(1.4) { [self] in
            gift = k; giftAge = 0; giftPos = CGPoint(x: x, y: d.spot.y + 14); giftSprite.draw(PlayArt.gift(k), at: giftPos)
            Sound.shared.play(.gift); p.start(.happy, 1.2); say(["This is for you. Point at it to take it.", "Take it! It's yours!"])
        }
    }
    private func runGift(_ dt: Double, _ m: CGPoint) {
        guard let k = gift else { return }
        giftAge += dt
        if hypot(m.x - giftPos.x, m.y - giftPos.y) < 24 {
            gift = nil; giftSprite.hide(); Sound.shared.play(.coin)
            let s = d.store; s.s.joy = min(100, s.s.joy + 3); s.s.bond = min(100, s.s.bond + 1); s.s.coins += k == .button ? 3 : 1
            guard d.able else { return }; p.start(.happy, 1.6); p.burst(.heart, 4, y: -30)
            let lines: [String] = switch k {
            case .leaf: ["A leaf! The best one outside.", "It's a leaf. I chose it personally."]
            case .pebble: ["A smooth rock. Keep it safe.", "Pebble! My favourite rock. Now it's yours."]
            case .flower: ["I picked you a flower. Don't tell the garden.", "A flower! For being nice to me."]
            case .bug: ["A bug! It's (mostly) not moving. You're welcome.", "I caught it myself. Don't ask questions."]
            case .button: ["A shiny button! 3 coins' worth. Don't ask where from.", "Found it in the couch. Pennies everywhere if you look."]
            case .drawing: ["I drew you! That's you. With the big head.", "A portrait! I got your good side."]
            }
            say(lines)
        } else if giftAge > 45 { gift = nil; giftSprite.hide(); if d.able { say(["I'm keeping it anyway.", "Fine. It's MY present now."]) } }
    }

    // MARK: Games

    func begin(_ g: Game) {
        guard d.able else { return }
        stop(); d.calm(); afk = false
        if g == .treat { toss(); return }
        game = g; gAge = 0; gPhase = 0; gNext = 0; gGrace = 0
        switch g {
        case .fetch: gN = d.ball.throwsSeen; brought = 0; d.bringBall(); say(["Fetch! Throw it! Throw it throw it throw it.", "BALL! Throw the ball and I'll bring it back!", "Ready! Throw it as far as you like."])
        case .laser: hunt = 1; huntAge = 0; huntN = 0; say(["Wiggle your pointer on the floor! Where's the dot?!", "Laser pointer! I'm SO ready."])
        case .hide: d.wait(60); say(["Hide and seek! Count to ten. No peeking!", "Close your eyes! Don't look yet!"])
        case .sneak: gN = 3; gLooking = false; gNext = 2.5; say(["I'm not looking...", "Bet you can't sneak up on me. Touch me with your pointer!"])
        case .stare: gNext = 4; say(["Staring contest. Keep your pointer still. GO.", "Don't move your pointer. Don't blink. Starting... now."])
        case .treat: break
        }
    }
    func stop() {
        guard game != nil || hunt > 0 else { return }
        if game == .hide { p.smallLeft = 0; d.hidden = false }
        if game == .fetch { d.ballAway() }
        game = nil; hunt = 0; p.face = nil; p.faceLeft = 0; d.unwait()
    }
    /// Everything of his put away, for when he leaves the desktop or naps. A present waits in his pocket for next time.
    func tidy() { stop(); treat = nil; treatSprite.hide(); if gift != nil { gift = nil; giftSprite.hide(); petsSeen = max(0, petsSeen - 12); nextGift = min(nextGift, now + 60) } }

    /// You throw the ball, he runs after it and brings it back to your pointer. `gPhase`: 0 waits, 1 runs after it, 2 brings it.
    private func fetch(_ dt: Double, _ m: CGPoint) {
        let b = d.ball, me = d.spot, gap = b.pos.x - me.x
        guard b.out else { if gAge > 0.5 { stop(); say(["Ball's away. Good game.", "Aww. More later, please."]) }; return }
        d.wait(0.5); gNext += dt
        func go(_ n: Int) { if DesktopPet.trace { print("FETCH \(n)") }; gPhase = n; gNext = 0 }
        if b.inHand { // wound up, watching your hand
            gPhase = 0; gNext = 0; guard d.onFloor else { return }
            p.walking = false; p.flip = m.x < me.x; p.squash += sin(now * 34) * 0.02; face(.wide, .grin); return
        }
        if b.throwsSeen != gN { gN = b.throwsSeen; go(1); if roll(0.35) { say(["ON IT!", "Mine mine mine!", "I'll get it!", "Wheee!"]) } }
        if gPhase == 2 { b.carried = CGPoint(x: me.x + (p.flip ? -1 : 1) * 20 * p.size, y: me.y + p.tall * DesktopPet.scale * p.size * 0.34 + p.lift * DesktopPet.scale) }
        guard d.onFloor else { return }
        switch gPhase {
        case 1:
            let up = b.pos.y - me.y
            if abs(gap) < 30, up < 74, up > -20 {
                caught = abs(b.vel.dy) > 120; b.carried = b.pos; go(2); p.walking = false; p.hop(caught ? 90 : 40); Sound.shared.play(.boop)
                if caught { p.burst(.spark, 6); say(["Caught it! In the AIR!", "Did you SEE that?!"]) }
            } else if gNext > 15 { go(0); say(["I can't reach it! Help?", "It's too far up. Bring it down?"]) }
            else if abs(gap) > 12 { _ = d.walk(to: b.pos.x, 300, dt) } else { p.walking = false } // right underneath, waiting for it to come down
        case 2:
            face(.happy, .grin)
            if abs(m.x - me.x) < 44 || gNext > 12 || d.walk(to: clampX(m.x + (me.x < m.x ? -36 : 36)), 180, dt) {
                let k: Double = m.x < me.x ? -1 : 1
                brought += 1; b.drop(CGVector(dx: k * 70, dy: 170)); go(0); p.walking = false; p.flip = k < 0; p.hop(60); Sound.shared.play(.chirp)
                let s = d.store; s.s.joy = min(100, s.s.joy + 1); s.bumpedBall()
                if brought % 4 == 0 { p.burst(.heart, 4, y: -30) }
                if brought == 1 || roll(0.45) { say(["Here! Again!", "Ball delivered.", "*drops it at your pointer* Again?", "I brought it back! It's a bit soggy.", "Fetched! Who's good? Me. I'm good."]) }
            }
        default:
            p.walking = false; p.flip = gap < 0
            if DesktopPet.trace, gNext > 2 { b.pitch(CGVector(dx: Bool.random() ? 700 : -700, dy: 700)) }
            if gNext > 45 { let n = brought; stop(); say(n > 0 ? ["\(n) fetch\(n == 1 ? "" : "es")! Good arm.", "Phew. Best game. Nap soon."] : ["No throw? Okay. Later."]) }
        }
    }
    private func run(_ g: Game, _ dt: Double, _ m: CGPoint, _ speed: Double) {
        switch g {
        case .fetch: fetch(dt, m)
        case .laser:
            if hunt == 0 { if gAge < 25 { hunt = 1; huntAge = 0 } else { stop(); say(["I'll get it next time >:3", "Best game. 10 out of 10."]); return } }
            stalk(dt, m, game: true)
        case .hide:
            if gPhase == 0, gAge > 1.4 { gPhase = 1; d.puff(); Sound.shared.play(.pop); d.hidden = true }
            else if gPhase == 1, gAge > 3 { gPhase = 2; gAge = 0; d.hideSomewhere(); p.smallTo = 0.4; p.smallLeft = 999; d.wait(60); d.hidden = false }
            else if gPhase == 2 {
                d.shush() // a speech bubble would give him away
                p.walking = false; if !d.waiting { d.wait(60) }
                if gAge > 15, Int(gAge / 5) != Int((gAge - dt) / 5) { p.burst(.note, 1, color: 0xFFD74F, y: -16) } // a giggle, for a hint
                if gAge > 50 { stop(); p.hop(90); p.start(.happy, 1.4); say(["I win. Obviously.", "Too good at hiding. It's a curse.", "Here I am! You'd NEVER have found me."]) }
            }
        case .sneak:
            guard d.onFloor else { return }
            d.wait(1); let me = d.spot, toward = m.x < me.x, near = hypot(m.x - me.x, m.y - me.y - 40) < 520
            if gAge > gNext { gLooking.toggle(); gNext = gAge + (gLooking ? 1.3 : .random(in: 1.8...4.5)); if gLooking { Sound.shared.play(.tick) } }
            p.flip = gLooking ? toward : !toward; face(gLooking ? .wide : .closed, gLooking ? .small : .smile)
            if d.touching(m), !gLooking {
                stop(); p.start(.startle, 1); p.hop(100); Sound.shared.play(.eek); d.store.s.coins += 3; d.later(1.2) { [self] in p.start(.giggle, 1.6); Sound.shared.play(.coin) }
                say(["EEP! You got me! 3 coins.", "AAH! How are you so QUIET?", "I didn't hear a THING. Take 3 coins."]); return
            }
            if near, gAge > gGrace, gLooking ? speed > 60 : speed > 1600 {
                gN -= 1; gLooking = true; gNext = gAge + 1.6; gGrace = gAge + 1.6; p.hop(40)
                if gN <= 0 { stop(); p.start(.giggle, 1.6); say(["I win! Sneakiness: zero :3", "Too loud! I always know."]) }
                else { say(["I SAW that.", "Caught you! \(gN) tries left.", "Freeze! ...too late."]) }
            }
            if gAge > 90 { stop() }
        case .stare:
            d.wait(1); face(.wide, .flat)
            if gAge > 1.5, speed > 15 { stop(); p.start(.happy, 1.4); say(["You moved! I win. Obviously.", "Ha! Staring champion :3", "Weak. Very weak."]); return }
            if gAge > gNext, gAge < 13 {
                gNext = gAge + .random(in: 2.5...3.5)
                switch Int.random(in: 0..<5) {
                case 0: p.squashV -= 8; say(["*wiggles*", "*wiggle wiggle*"])
                case 1: say(["...boop?", "Look! A bird! ...no?"])
                case 2: p.hop(50); say(["Hehe.", "Don't laugh. DON'T LAUGH."])
                case 3: p.burst(.spark, 6); say(["*sparkles distractingly*"])
                default: say([":3", ">:3", "-w-"])
                }
            }
            if gAge > 14 { stop(); face(.closed, .frown, 0.8); d.store.s.coins += 2; Sound.shared.play(.coin); d.later(0.6) { [self] in say(["NOOO I blinked! 2 coins for you.", "My eyes were DRY. You win. 2 coins."]) } }
        case .treat: game = nil
        }
    }
    private func found() {
        let n = max(1, 5 - Int(gAge / 10)); stop()
        p.hop(90); p.start(.happy, 1.6); p.burst(.heart, 5, y: -30); d.store.s.coins += n; Sound.shared.play(.coin)
        say(["You found me! \(n) coin\(n == 1 ? "" : "s").", "How did you KNOW? Fine. \(n) coin\(n == 1 ? "" : "s").", "Again! I'll hide better next time!"])
    }
    /// A little fish treat drops from where you clicked, and he runs for it. Catches it in the air if he can.
    private func toss() {
        treats.removeAll { now - $0 > 3600 }
        guard treats.count < 6 else { say(["Too full. So round. Maybe later.", "No more treats. ...okay ONE more. No! Later."]); return }
        treats.append(now); let m = NSEvent.mouseLocation
        treat = CGPoint(x: clampX(m.x), y: max(m.y, d.spot.y + 160)); treatVY = 60; treatDown = false; treatAge = 0; Sound.shared.play(.tap)
        say(["A TREAT?!", "Is that for me? It's for me.", "Treat treat treat treat"])
    }
    private func runTreat(_ dt: Double) {
        guard var t = treat, let f = d.floorFrame else { return }
        treatAge += dt
        if !treatDown {
            let rest = d.ledgeRect.flatMap { r in t.x > r.minX + 6 && t.x < r.maxX - 6 && t.y >= r.maxY + 8 ? r.maxY : nil } ?? f.minY
            treatVY -= 1500 * dt; t.y += treatVY * dt
            if t.y <= rest + 8 { t.y = rest + 8; treatDown = true; Sound.shared.play(.tap) }
            treat = t; treatSprite.draw(PlayArt.treat(), at: t)
        }
        guard treatAge < 30 else { treat = nil; treatSprite.hide(); return }
        guard d.able, d.onFloor, game == nil else { return }
        let me = d.spot; d.wait(0.5)
        if abs(t.x - me.x) < 22, t.y < me.y + 80, t.y > me.y - 10 {
            treat = nil; treatSprite.hide(); p.start(.eat(.toast), 1.6); Sound.shared.play(.eat)
            let s = d.store; s.s.food = min(100, s.s.food + 3); s.s.joy = min(100, s.s.joy + 1)
            if !treatDown { p.hop(90); p.burst(.spark, 6); say(["Caught it! In the AIR!", "Nice throw!", "Did you SEE that catch?"]) } else { say(["Nom nom.", "Crunchy!", "Fish-shaped. My favourite shape."]) }
            return
        }
        _ = d.walk(to: t.x, 260, dt)
    }

    // MARK: Menu

    func menu(_ name: String) -> NSMenuItem {
        let top = NSMenuItem(title: "Play with \(name)", action: nil, keyEquivalent: ""), m = NSMenu()
        for g in Game.allCases { let i = NSMenuItem(title: g.title, action: #selector(chose(_:)), keyEquivalent: ""); i.target = self; i.representedObject = g.rawValue; i.state = game == g ? .on : .off; m.addItem(i) }
        if game != nil { m.addItem(.separator()); let s = NSMenuItem(title: "Stop Playing", action: #selector(quit), keyEquivalent: ""); s.target = self; m.addItem(s) }
        m.addItem(.separator()); m.addItem(NSMenuItem(title: "Psst: hold me, scroll on me, shake me.", action: nil, keyEquivalent: ""))
        top.submenu = m; return top
    }
    @objc private func chose(_ i: NSMenuItem) { if let r = i.representedObject as? String, let g = Game(rawValue: r) { begin(g) } }
    @objc private func quit() { stop() }
}

/// Small things for play, 40 x 40, drawn round the middle like the visitors. Things on the floor sit on about y 27.
enum PlayArt {
    /// A fish-shaped cracker, sideways.
    static func treat() -> PixelCanvas {
        let c = PixelCanvas(40, 40); c.ellipse(18, 20, 6, 3.6, 0xF2A65A); c.ellipse(17, 19, 4, 2, 0xF7C07E); c.poly([(23, 20), (28, 16), (28, 24)], 0xE08E44)
        c.set(15, 19, Ink.dark); c.line(19, 18, 19, 22, 0xD9853F); c.outline(Ink.dark); return c
    }
    static func gift(_ k: Play.Gift) -> PixelCanvas {
        let c = PixelCanvas(40, 40)
        switch k {
        case .leaf: c.ellipse(20, 24, 6.5, 3.5, 0x6FB35A); c.line(14, 24, 26, 24, 0x4E8A3E); c.line(26, 24, 29, 21, 0x7A5638)
        case .pebble: c.ellipse(20, 24, 5.5, 3.5, 0x9A97A6); c.ellipse(18.5, 23, 2, 1.2, 0xC6C3D0)
        case .flower:
            c.line(20, 27, 20, 18, 0x4E8A3E); c.ellipse(22, 23, 2, 1, 0x6FB35A)
            for k in 0..<5 { let a = Double(k) * 1.2566; c.ellipse(20 + cos(a) * 2.6, 16 + sin(a) * 2.6, 1.8, 1.8, 0xFF9DB4) }; c.ellipse(20, 16, 1.4, 1.4, 0xFFD74F)
        case .bug: c.line(17, 23, 15, 19, Ink.dark); c.line(20, 22, 20, 18, Ink.dark); c.line(23, 23, 25, 19, Ink.dark); c.ellipse(20, 25, 4.5, 3, 0x3E5C9A); c.ellipse(19, 24, 1.6, 1, 0x7FA0E0)
        case .button: c.ellipse(20, 23, 4.5, 4.5, 0xE5483A); for (x, y) in [(19, 22), (21, 22), (19, 24), (21, 24)] { c.set(x, y, 0x8A2020) }
        case .drawing: c.rect(13, 14, 14, 13, 0xFFFDF4); c.ellipse(20, 19, 3, 3, 0xFFC65C); c.line(20, 22, 20, 25, 0x3E7CC9); c.line(17, 23, 23, 23, 0x3E7CC9); c.set(24, 16, 0xF2527D); c.set(25, 16, 0xF2527D)
        }
        c.outline(Ink.dark); return c
    }
}
