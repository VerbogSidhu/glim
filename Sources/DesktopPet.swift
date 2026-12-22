import AppKit
import SwiftUI

/// The free-roaming pet: a see-through panel that walks on the Dock line and on
/// top of other windows, and can be picked up and thrown.
@MainActor final class DesktopPet {
    static let cw = 120, ch = 120, scale = 2.0
    /// Bigger adventures that take him across the screen.
    enum Caper: String, CaseIterable {
        case climb, balloon, tunnel, peek, zoomies, pounce, plane, parade, magic, moonwalk, joke, statue, pose
        var title: String { switch self { case .climb: "Climb the walls"; case .balloon: "Ride a balloon"; case .tunnel: "Dig a tunnel"; case .peek: "Play peekaboo"; case .zoomies: "Get the zoomies"; case .pounce: "Pounce on my pointer"; case .plane: "Throw a paper plane"; case .parade: "Hold a parade"; case .magic: "Do a magic trick"; case .moonwalk: "Moonwalk"; case .joke: "Tell me a joke"; case .statue: "Be a statue"; case .pose: "Strike a fiery pose" } }
    }
    private let world: World, panel: NSPanel, view: PetView, bubblePanel: NSPanel
    private struct Ledge { var id: Int, rect: CGRect }
    private enum State { case ground, air, held, wall, roof, balloon, tunnel, peek, cling }
    private var state = State.air, pos: CGPoint, vel = CGVector.zero, ledge: Ledge?, ledges: [Ledge] = []
    private var goal: Double?, thinkIn = 2.0, scanIn = 0.0, trail: [(CGPoint, Double)] = [], clock = 0.0, spoke: String?, shown = false
    private var pet: Puppet { world.deskPet }
    var menu: () -> NSMenu = { NSMenu() }
    let ball = DeskBall()
    /// Boops, squishes, the laser dot, games and presents. See Play.swift.
    private(set) lazy var play = Play(self)
    /// Toys on the desktop, and sitting on the window you're typing in. See Toys.swift and Perch.swift.
    private(set) lazy var toys = Toys(self)
    /// Cooking together, from his menu. See DeskKitchen.swift.
    private(set) lazy var kitchen = Kitchen(self)
    /// Drawing doodles and leaving them on the desktop. See Doodler.swift.
    private(set) lazy var doodles = Doodler(self)
    /// His desk plant, out on the floor. See DeskPlant.swift.
    private(set) lazy var plant = DeskPlant(self)
    private let chicken = Chicken()
    private let plane = Sprite()
    private var planeLeft = 0, planeOut = false, planeLanded = false, planePos = CGPoint.zero, planeVel = CGVector.zero, planeAge = 0.0
    private var paradeLeft = 0.0, paradeDir = 1.0, drumIn = 0.0, magnetLeft = 0.0, gumLeft = 0.0, wasSmall = false, testAsked = false
    /// Set in test runs to make every surprise happen.
    static let twisty = trace && ProcessInfo.processInfo.environment["GLIM_TWIST"] != nil
    let music = MusicListener()
    private var poseLeft = 0.0, heldLeft = 0.0, listened = 0.0, dropsSeen = 0, saidQuiet = false, changesSeen = 0, singQueue: [Lyrics.Line] = [], sangFor: MusicListener.Song?, rainy = false
    /// Dressing for the album that's on (Releases.swift): how long to keep it on through a pause, when he last said so, and today's birthday album.
    private var eraLinger = 0.0, eraWait = 0.0, eraSaid: [Era: Double] = [:], eraDay: (stamp: Double, era: Era?) = (-1, nil)
    private var listens = ListenLog.load()
    /// Haiku about songs he hears, kept so you can read them back from the menu. See Poems.swift.
    private(set) var poems = PoemBook.load()
    /// His song of the day (SongOfTheDay.swift): picked once each morning from songs he's heard. Shown only in the Music menu.
    var songDay = SongOfTheDay.load()
    private var songDayCheck = -1e9
    private var vibing = false, vibeSince = 0.0, lastPhase = 0.0, beatNo = 0, lastBeatAt = -9.0, songSaid: MusicListener.Song?, dropSaidFor: MusicListener.Song?, toldTempo = false, headbang = 0
    // Big moments inside a song (Moments.swift): what's been seen, how often he's reacted this song, and where the words come back.
    private var cutsSeen = 0, switchesSeen = 0, momentPace = Moments.Pace(), braced: Set<Int> = [], warned = false, warnAt = 0.0, momentKey = "", keyFor: MusicListener.Song?, wordsBack: [Double] = [], wordsBackFor: MusicListener.Song?, lastPos = 0.0
    private var greeted = false, opener: String?, plainKicks = 0, skate = 0.0
    private var cues: [(Double, () -> Void)] = [], holdUntil = 0.0, holdGoal: Double?, vanished = false, moonLeft = 0.0, moonDir = 1.0, gaze: CGPoint?
    private let guest = Sprite(), sky = Sprite(260)
    /// Surprises that aren't visits: friends, finds, rare sights, little adventures and silliness.
    private lazy var happen: DeskHappenings = { let h = DeskHappenings(world.deskPet, world.store); h.say = { [unowned self] in self.talk($0, always: true) }; h.hold = { [unowned self] s, x in if s <= 0 { self.holdUntil = self.clock; self.holdGoal = nil } else { self.hold(s, to: x) } }; h.puff = { [unowned self] in self.ball.effect.puff(at: $0) }; h.song = { [unowned self] in self.music.playing ? self.music.song.map { ($0.name, $0.length, self.music.position) } : nil }; return h }()
    private var visit: Visit?, vAge = 0.0, vPos = CGPoint.zero, vVel = CGVector.zero, vPhase = 0, vSeed = 0.0, vLeft = false, nextVisit = 420.0, visitBag: [Visit] = [], testVisited = false, told: [Int] = []
    private var toasted = false, dazed = false, worried = false, crowded = false, bonked = false, charge = false, bombKicks = 0, notesIn = 0.0
    private var restUntil = 0.0
    private var napping = false, napFor = 0.0, lookIn = 2.0, seen = 0
    private var pending: Caper?, pendingAge = 0.0, pendingHabit: Habit?, age = 0.0, side = 1.0, target = 0.0, pause = 0.0, phase = 0, rounds = 0
    private var through = false, glide = false, pouncing = false, slide = false, sprint = 0, drift = 0.0
    private var nextCaper = 240.0, nextPounce = 60.0, nextCoin = 60.0, recent: [String] = []
    private var mouseAt = -9.0, lastMouse = NSEvent.mouseLocation, rub = 0.0, rubTime = 0.0, lastPat = -9.0, whirl = 0.0, bearing: Double?, nextFright = 10.0
    /// How much he gets up to without being asked. Chill is the default: he's company, not a show.
    enum Energy: Int, CaseIterable { case chill, playful, wild; var title: String { switch self { case .chill: "Chill"; case .playful: "Playful"; case .wild: "Wild" } } }
    var energy = Energy(rawValue: DesktopPet.trace ? Int(ProcessInfo.processInfo.environment["GLIM_ENERGY"] ?? "") ?? 0 : UserDefaults.standard.integer(forKey: "deskEnergy")) ?? .chill {
        didSet { UserDefaults.standard.set(energy.rawValue, forKey: "deskEnergy"); nextCaper = clock + (energy == .wild ? 5 : 240); thinkIn = min(thinkIn, 4) }
    }
    private var askedUntil = 0.0, drawIn = 0.0, drawnAs = Puppet.Stance.up, drawnFishing = false, drawn = 0, sent = 0, ticks = 0
    private let gravity = 1800.0

    init(_ w: World) {
        world = w
        let size = NSSize(width: Double(Self.cw) * Self.scale, height: Double(Self.ch) * Self.scale)
        func make(_ s: NSSize) -> NSPanel {
            let p = NSPanel(contentRect: NSRect(origin: .zero, size: s), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.level = .floating; p.hidesOnDeactivate = false
            p.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]; p.isReleasedWhenClosed = false
            return p
        }
        panel = make(size); bubblePanel = make(NSSize(width: 230, height: 80)); bubblePanel.ignoresMouseEvents = true
        view = PetView(frame: NSRect(origin: .zero, size: size)); panel.contentView = view
        let f = NSScreen.main?.visibleFrame ?? .zero
        pos = CGPoint(x: f.midX + f.width * 0.2, y: f.minY + 260)
        if Self.trace, let a = ProcessInfo.processInfo.environment["GLIM_AT"]?.split(separator: ",").compactMap({ Double($0) }), a.count == 2 { pos = CGPoint(x: a[0], y: a[1]) }
        view.owner = self
        ball.tell = { [weak self] in self?.heard($0) }
        chicken.onPeck = { [weak self] in self?.pecked() }
        chicken.onDone = { [weak self] in self?.settled($0) }
        w.dreams.hearing = { [weak self] in self.flatMap { $0.music.playing ? $0.music.song?.name : nil } }
        if Self.trace { panel.alphaValue = 0; bubblePanel.alphaValue = 0 } // test runs stay off the user's screen
    }

    private func screen(at p: CGPoint) -> NSScreen? {
        NSScreen.screens.first { $0.frame.insetBy(dx: -1, dy: -1).contains(p) } ?? NSScreen.screens.first { $0.frame.minX <= p.x && $0.frame.maxX >= p.x } ?? NSScreen.main
    }

    /// Window outlines only. Titles and contents are never read.
    private func scan() {
        guard world.store.s.climbs, let top = NSScreen.screens.first?.frame.maxY,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { ledges = []; return }
        let me = Int(ProcessInfo.processInfo.processIdentifier)
        ledges = list.compactMap { d in
            guard d[kCGWindowLayer as String] as? Int == 0, d[kCGWindowOwnerPID as String] as? Int != me, (d[kCGWindowAlpha as String] as? Double ?? 1) > 0.1,
                  let id = d[kCGWindowNumber as String] as? Int, let b = d[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: b), r.width > 160, r.height > 60 else { return nil }
            return Ledge(id: id, rect: CGRect(x: r.minX, y: top - r.maxY, width: r.width, height: r.height))
        }
        if Self.trace { ledges.insert(Ledge(id: -1, rect: CGRect(x: 700, y: 200, width: 700, height: 220)), at: 0) } // a pretend window for test runs
    }
    /// A window's top edge counts only where nothing in front covers it and there is headroom.
    private func standable(_ i: Int, x: Double) -> Bool {
        let l = ledges[i], p = CGPoint(x: x, y: l.rect.maxY + 3)
        guard x > l.rect.minX + 6, x < l.rect.maxX - 6, let s = screen(at: p), l.rect.maxY < s.visibleFrame.maxY - 80, l.rect.maxY > s.visibleFrame.minY + 30 else { return false }
        return !ledges[..<i].contains { $0.rect.contains(p) }
    }

    func update(_ dt: Double) {
        let s = world.store.s
        if Self.trace, clock < 1, ProcessInfo.processInfo.environment["GLIM_TRACE"].flatMap(BallKind.init(rawValue:)) != nil { world.ballOut = true }
        if world.ballOut != ball.out { if world.ballOut { ball.bombChance = world.store.s.bombChance; bombKicks = 0; plainKicks = 0; greeted = false; opener = nil; worried = false; crowded = false; bonked = false; charge = false; ball.show(near: shown ? pos : CGPoint(x: NSScreen.main?.visibleFrame.midX ?? 400, y: NSScreen.main?.visibleFrame.minY ?? 0)) } else { ball.hide() } }
        ball.threat = able && world.store.mood != .sick && state != .held ? pos : nil
        if ball.out, magnetLeft > 0 || gumLeft > 0 { let k = pet.flip ? -1.0 : 1; ball.anchor = magnetLeft > 0 ? CGPoint(x: pos.x + k * 22 * pet.size, y: pos.y + world.headHeight * Self.scale * 0.5 * pet.size) : CGPoint(x: pos.x + k * 16 * pet.size, y: pos.y + 10) }
        ball.update(dt); flyPlane(dt); chicken.update(dt, prey: able && state != .held && state != .tunnel ? pos : nil)
        if ball.out, ball.phase > 0 || ball.kicks > 0 || ball.fuse != nil { world.store.met(ball.kind) }
        let here = s.roams && !world.store.away
        if here != shown { shown = here; if shown { panel.orderFrontRegardless() } else { panel.orderOut(nil); bubblePanel.orderOut(nil); spoke = nil; happen.stop(); tidy() }; toys.tuck(shown); plant.tuck(shown); doodles.tuck(shown) }
        guard shown, !NSScreen.screens.isEmpty else { return } // displays can all vanish for a moment while they rearrange
        clock += dt; scanIn -= dt; watchScreen(dt)
        if Self.trace, let h = ProcessInfo.processInfo.environment["GLIM_HIDE"].flatMap(Double.init), clock > h {
            func out(_ t: String) { print("\(t) panels out: \(NSApp.windows.filter { $0.isVisible && $0.level == .floating }.count)"); fflush(stdout) }
            out("HIDE"); world.store.s.roams = false; DispatchQueue.main.asyncAfter(deadline: .now() + 1) { out("HIDDEN") }
        }
        music.update(dt); Chatter.tune = music.playing ? music.song.map { ($0.name, $0.artist, music.genre) } : nil; Chatter.perched = ledge != nil
        // Asking where the windows are is the costliest thing he does, so only when it matters.
        if state == .air || ledge != nil { if scanIn <= 0 { scanIn = ledge == nil ? 0.2 : NSEvent.pressedMouseButtons == 0 ? 0.6 : 0.1; scan() } } else { scanIn = 0 }
        let mood = napping && state == .ground && world.store.mood != .dim ? .asleep : world.store.mood
        age += dt; pet.tall = world.headHeight
        pet.dangling = state == .held || state == .cling; pet.cling = state == .cling
        if Self.trace, ProcessInfo.processInfo.environment["GLIM_TRACE"] == "tour" { nextCaper = .infinity; guide() }
        let mouse = NSEvent.mouseLocation
        if mouse != lastMouse { mouseAt = clock }
        feel(mouse, dt, mood)
        switch state {
        case .held: pet.walking = false
        case .wall: wall(dt, mood)
        case .roof: roof(dt, mood)
        case .balloon: ride(dt, mood)
        case .tunnel: dig(dt)
        case .peek: peek(dt)
        case .cling: hang(mouse, dt)
        case .air: fall(dt)
        case .ground: stand(dt, mood)
        }
        singed(); antics(dt); oddities()
        play.update(dt, mouse); toys.update(dt, mouse); kitchen.update(dt); plant.update(dt, mouse); doodles.update(dt, mouse)
        gaze = nil; runVisit(dt); runCues(); groove(dt); dressForEra(dt)
        if !able, happen.on { happen.stop() } // nothing carries on while he sleeps
        if let g = happen.tick(dt, .init(pos: pos, frame: screen(at: pos)?.visibleFrame ?? .zero, head: world.headHeight * Self.scale * pet.size, calm: able && state == .ground && !ball.out && play.game == nil, free: able && state == .ground && play.game == nil && !vanished && visit == nil && !pet.busy && !ball.out && !chicken.out && !vibing && pending == nil && pendingHabit == nil && clock >= holdUntil && clock > askedUntil && mood != .sick, low: ledge == nil, night: isNight, energy: energy.rawValue)) { gaze = g }
        if clock > nextVisit { nextVisit = clock + (energy == .wild ? .random(in: 70...160) : energy == .playful ? .random(in: 200...420) : .random(in: 360...780)); if visit == nil, Feature.visitors.on, !happen.on, able, state == .ground, !pet.busy, !ball.out, !chicken.out, mood != .sick, play.game == nil, clock >= holdUntil, !vanished { invite(nil) } }
        if Self.trace, !testVisited, clock > 3, let v = ProcessInfo.processInfo.environment["GLIM_VISIT"].flatMap(Visit.init(rawValue:)) { testVisited = true; invite(v) }
        if Self.trace, !testAsked, clock > 3, let c = ProcessInfo.processInfo.environment["GLIM_ASK"].flatMap(Caper.init(rawValue:)) { testAsked = true; print("ASK \(c)"); ask(c) }
        if Self.trace, !testAsked, clock > 3, let g = ProcessInfo.processInfo.environment["GLIM_PLAY"].flatMap(Play.Game.init(rawValue:)) { testAsked = true; print("PLAY \(g)"); play.begin(g) }
        if Self.trace, !testAsked, clock > 3, ProcessInfo.processInfo.environment["GLIM_COOK"] != nil { testAsked = true; print("COOK"); kitchen.begin([]) }
        pet.update(dt, mood: mood)

        let eye = gaze ?? mouse, lx = max(-1, min(1, (eye.x - pos.x) / 220)), ly = max(-1, min(1, (pos.y + 45 - eye.y) / 160))
        pet.look = switch pet.stance { case .up: (lx, ly); case .rightWall: (-ly, lx); case .leftWall: (ly, -lx); case .roof: (-lx, -ly) }
        var fishing = false; if case .habit(.fishing) = pet.act { fishing = true }
        let (ax, ay): (Double, Double) = switch pet.stance { case .up: (60, fishing ? 78 : 108); case .rightWall: (108, 60); case .leftWall: (12, 60); case .roof: (60, 12) }
        // 60 a second whenever he's doing anything. Only breathing, or sat on a window, he gets 30. Asleep, 15.
        let asleep = mood == .asleep; var sat = false; if case .habit(.sit) = pet.act { sat = true }
        ticks += 1
        drawIn -= dt
        if drawIn <= dt / 2 || state != .ground || pet.walking || pet.lift > 0 || drawnAs != pet.stance || drawnFishing != fishing {
            drawnFishing = fishing
            drawIn = pet.busy && !sat || !asleep && clock - mouseAt < 0.5 && hypot(mouse.x - pos.x, mouse.y - pos.y) < 200 || abs(pet.squash) > 0.02 || pet.particles.contains { $0.kind != .zed } ? 0 : asleep ? 1 / 15.0 : 1 / 31.0; drawn += 1; drawnAs = pet.stance
            let c = PixelCanvas(Self.cw, Self.ch)
            if !vanished { pet.draw(c, s, mood, custom: world.store.custom, fx: ax, fy: ay, focusing: world.store.focusEnd != nil); if pet.stance == .up { world.dreams.draw(c, fx: ax, top: ay - world.headHeight * pet.size, t: pet.t) } }
            if !c.same(as: view.canvas) { view.canvas = c; view.layer?.contents = c.image(); sent += 1 }
        }
        let o = CGPoint(x: (pos.x - ax * Self.scale).rounded(), y: (pos.y - (Double(Self.ch) - ay) * Self.scale).rounded())
        if panel.frame.origin != o { panel.setFrameOrigin(o) }
        // Clicks pass straight through everywhere except the pet itself.
        if state != .held { let through = Self.trace || state == .cling || !view.solid(CGPoint(x: mouse.x - o.x, y: mouse.y - o.y)); if panel.ignoresMouseEvents != through { panel.ignoresMouseEvents = through } }
        bubble()
        if Self.trace, Int(clock * 2) != Int((clock - dt) * 2) { print("fps ticks=\(ticks * 2) drawn=\(drawn * 2) sent=\(sent * 2)"); ticks = 0; drawn = 0; sent = 0; print("t=\(Int(clock)) \(state) x=\(Int(pos.x)) y=\(Int(pos.y)) onWindow=\(ledge != nil) walking=\(pet.walking) act=\(pet.act) stance=\(pet.stance) ledges=\(ledges.count) ball=\(ball.out ? "\(Int(ball.pos.x)),\(Int(ball.pos.y))" : "-") visit=\(visit.map { "\($0)/\(vPhase)" } ?? "-") bumps=\(world.store.s.life.counts["ball"] ?? 0)"); fflush(stdout) }
    }
    private var tour: [Caper] = [.zoomies, .climb], tourAt = 3.0
    private func guide() { if !tour.isEmpty, clock > tourAt, state == .ground, pending == nil, !pet.busy, sprint == 0 { tourAt = clock + 6; let c = tour.removeFirst(); print("ASK \(c)"); ask(c) } else if clock > tourAt, tour.isEmpty, state == .ground { tourAt = .infinity; print("ASK fishing"); ask(.fishing) } }
    private static let jumpy = ProcessInfo.processInfo.environment["GLIM_TRACE"] == "jumpy"
    static let trace = ProcessInfo.processInfo.environment["GLIM_TRACE"] != nil

    private func bubble() {
        if world.bubble != spoke {
            spoke = world.bubble
            if let t = spoke {
                let host = NSHostingView(rootView: SpeechBubble(text: t)); let z = host.fittingSize
                bubblePanel.setContentSize(z); bubblePanel.contentView = host; bubblePanel.orderFrontRegardless()
            } else { bubblePanel.orderOut(nil) }
        }
        guard spoke != nil, let f = screen(at: pos)?.visibleFrame else { return }
        let z = bubblePanel.frame.size, tall = world.headHeight * Self.scale
        let at: CGPoint = switch pet.stance {
        case .up: CGPoint(x: pos.x - z.width / 2, y: pos.y + tall + (pet.gear == nil ? 0 : 44))
        case .roof: CGPoint(x: pos.x - z.width / 2, y: pos.y - tall - z.height - 8)
        case .rightWall: CGPoint(x: pos.x - z.width - 30, y: pos.y + 44)
        case .leftWall: CGPoint(x: pos.x + 30, y: pos.y + 44)
        }
        let o = CGPoint(x: max(f.minX + 6, min(f.maxX - z.width - 6, at.x)).rounded(), y: max(f.minY, min(f.maxY - z.height, at.y)).rounded())
        if bubblePanel.frame.origin != o { bubblePanel.setFrameOrigin(o) }
    }

    private func fall(_ dt: Double) {
        let before = pos.y
        vel.dy -= gravity * dt
        if glide, vel.dy < -100 { if pet.gear == nil { pet.gear = .parasol; Sound.shared.play(.tap) }; vel = CGVector(dx: sin(clock * 1.6) * 60, dy: -100); pet.flip = vel.dx < 0 }
        pos.x += vel.dx * dt; pos.y += vel.dy * dt
        pet.walking = false
        let lo = NSScreen.screens.map(\.frame.minX).min()! + 30, hi = NSScreen.screens.map(\.frame.maxX).max()! - 30
        if pos.x < lo || pos.x > hi, abs(vel.dx) > 800, stick(pos.x < lo ? -1 : 1) { return }
        if pos.x < lo { pos.x = lo; vel.dx = abs(vel.dx) * 0.6; pet.squashV += 4 }; if pos.x > hi { pos.x = hi; vel.dx = -abs(vel.dx) * 0.6; pet.squashV += 4 }
        if pouncing {
            let m = NSEvent.mouseLocation
            if hypot(m.x - pos.x, m.y - pos.y - world.headHeight * 1.5) < 62, NSEvent.pressedMouseButtons == 0 { pouncing = false; state = .cling; age = 0; vel = .zero; pet.burst(.heart, 4, y: -30); Sound.shared.play(.chirp); talk(["Got you!", "Mine now.", "Carry me!"], always: true); return }
        }
        guard vel.dy < 0 else { return }
        for i in ledges.indices where !through && before >= ledges[i].rect.maxY - 1 && pos.y <= ledges[i].rect.maxY && standable(i, x: pos.x) { land(ledges[i].rect.maxY, ledges[i]); return }
        let ground = screen(at: CGPoint(x: pos.x, y: before))?.visibleFrame.minY ?? 0
        if pos.y <= ground { land(ground, nil) }
    }
    private func land(_ y: Double, _ l: Ledge?) {
        pos.y = y; pet.squashV += min(11, -vel.dy / 110)
        if vel.dy < -750 { vel.dy *= -0.38; vel.dx *= 0.7; Sound.shared.play(.boing); return }
        vel = .zero; ledge = l; state = .ground; thinkIn = energy == .chill ? .random(in: 15...40) : .random(in: 1...3); goal = nil; through = false
        if pet.gear != nil { pet.gear = nil; glide = false; pet.start(.happy, 1) }; glide = false
        if pouncing { pouncing = false; pet.start(.dizzy, 1.4); talk(["So close!", "It moved!", "I meant to do that."], always: true) }
        if l != nil { world.store.unlock("window") }
        if toasted { toasted = false; pet.start(.singed, 3.7); pet.burst(.smoke, 5, color: 0x7A7690) }
        if dazed { dazed = false; pet.start(.dizzy, 2.8); talk(["I'm fine.", "I won.", "Which way is up?"], always: true) }
    }

    // MARK: The other kind of ball

    private func heard(_ n: DeskBall.News) {
        switch n {
        case .boom(let p, let low): boom(p, low)
        case .dud(let p):
            if Self.trace { print("DUD") }
            world.ballOut = false; guard able, state == .ground else { return }
            goal = nil; pet.flip = p.x < pos.x; pet.start(.startle, 1); restUntil = clock + 2.5
            cue(1.2) { [self] in if let l = world.store.recall("dud", "dud bomb") { talk([l], always: true) } else { talk(["...that's it?", "Pff. I want a refund.", "Most disappointing explosion ever.", "Was that... a dud?"], always: true) } }
        case .gone: if Self.trace { print("GONE") }; world.ballOut = false
        case .hatched(let p):
            if Self.trace { print("HATCHED") }
            let nice = ball.twist; world.ballOut = false; chicken.hatch(at: p, friendly: nice); guard able else { return }
            goal = nil; pet.flip = p.x < pos.x; pet.start(.startle, 0.9); pet.hop(70)
            if nice { _ = world.store.recall("chick", "chick"); talk(["Aww, it LIKES me!", "A baby! And it's not angry!", "I'm a mother! For real this time!"], always: true) }
            else if let l = world.store.recall("chicken", "chicken", chance: 0.8), world.store.s.life.memories["chicken"]!.count > 1 { talk(["Oh no. Not again.", l], always: true) } else { talk(["Awww! A baby!", "Hello, tiny friend!", "I'm a mother!"], always: true) }
        }
    }
    private func pecked() {
        if Self.trace { print("PECK") }
        pet.hop(95); pet.squashV -= 4; pet.burst(.crumb, 5, color: 0xFFF3C4, y: -14)
        if chicken.pecks % 2 == 1 { talk(["OW!", "Not the tail!", "I'm telling!", "It BITES!", "Help! Poultry!"], always: true) }
    }
    private func settled(_ p: CGPoint) {
        ball.effect.puff(at: p); Sound.shared.play(.pop); guard able, state == .ground else { return }
        if chicken.friendly { pet.start(.happy, 1.4); talk(["Bye, little one!", "Write to me!", "They grow up so fast."], always: true); return }
        pet.walking = false; pet.start(.dizzy, 2); talk(["Beaten up by a SNACK.", "We do not speak of this.", "I used to like eggs."], always: true)
    }
    /// Runs from the chicken, vaulting over it when he's out of floor.
    private func flee(_ dt: Double) {
        goal = nil; guard let f = screen(at: pos)?.visibleFrame else { return }
        let away = chicken.pos.x < pos.x ? 1.0 : -1, room = away > 0 ? f.maxX - 46 - pos.x : pos.x - f.minX - 46
        pet.walking = true; pet.flip = away < 0
        if room < 6 { pet.walking = false; pet.flip.toggle(); state = .air; ledge = nil; through = true; vel = CGVector(dx: -away * 540, dy: 960); pet.squashV -= 6; Sound.shared.play(.jump); return }
        pos.x += away * 250 * dt
        if Double.random(in: 0...1) < dt * 16 { pet.particles.append(Particle(kind: .crumb, x: -away * 12, y: -2, vx: -away * 24, vy: -26, life: 0.4, color: 0xE9DFC8)) }
    }
    /// Contact with the ball. What happens next depends on what it really is.
    private func meet(_ gap: Double) {
        let dir = gap < 0 ? -1.0 : 1, twist = ball.twist
        goal = nil; pet.walking = false; pet.flip = gap < 0
        if Self.trace { print("MEET \(ball.kind) phase=\(ball.phase) kicks=\(ball.kicks) twist=\(twist)") }
        func whack() { ball.kick(dir); pet.squashV += 5; pet.hop(40); Sound.shared.play(.boing); world.store.bumpedBall() }
        if !greeted { greeted = true; opener = ball.kind == .ball || ball.kind == .bomb ? nil : opening(ball.kind) }
        /// The first thing he says to a ball can be a callback to last time, or about right now.
        func say(_ l: [String]) { if let o = opener { opener = nil; talk([o], always: true) } else { talk(l, always: true) } }
        func greet() { if let o = opener { opener = nil; talk([o], always: true) } }
        switch ball.kind {
        case .ball:
            if twist, plainKicks == 3 { // the trick shot
                ball.twist = false; plainKicks += 1; ball.blast(CGVector(dx: dir * 420, dy: 1500)); world.store.bumpedBall(); Sound.shared.play(.boing); pet.start(.trick(.backflip, true), Trick.backflip.length); restUntil = clock + 2.6
                cue(1.3) { [self] in pet.burst(.spark, 10); talk(["Did you SEE that?!", "GOOOAL! ...wait, where's the goal?", "Bicycle kick! I don't even own a bicycle!"], always: true) }
            } else { whack(); restUntil = clock + .random(in: 0.35...1.1); plainKicks += 1 }
        case .bomb:
            whack(); restUntil = clock + .random(in: 0.2...0.5); bombKicks += 1
            if bombKicks == 1 { talk(["Ooh! A FANCY ball!", "This one's smiling!", "It's all warm!"], always: true) } else if bombKicks == 3 { talk(["It's ticking! Cute!", "Why is it hissing?", "Best ball EVER."], always: true) }
        case .whoopee:
            whack(); restUntil = clock + 1; greet()
            if twist { ball.twist = false; cue(1.5) { [self] in Sound.shared.play(.parp(2)); pet.start(.giggle, 1.8); talk(["Two can play at that game.", "Excuse ME.", "Hehe. Beat that, balloon."], always: true) } }
        case .bowling:
            if twist { whack(); restUntil = clock + 0.6; if ball.kicks == 1 { say(["It's... foam?", "A FAKE bowling ball!", "It's squishy! I've been lied to."]) } else if ball.kicks >= 5 { ball.burst(); talk(["It popped. Foam balls POP?", "I broke the fake ball. Oops."], always: true) }; return }
            ball.kick(dir); Sound.shared.play(.thud); world.store.bumpedBall()
            if charge { // head first
                charge = false; ball.smash(); state = .air; ledge = nil; dazed = true; vel = CGVector(dx: -dir * 460, dy: 640); pet.squashV += 9; pet.start(.blasted, 5); pet.burst(.spark, 10); talk(["BONK."], always: true); return
            }
            pet.start(.ouch, 2.3); pet.burst(.spark, 5, y: -6); say(ball.kicks == 1 ? ["OW! MY TOE!", "WHO MADE THIS ONE?!"] : ["OW! AGAIN!", "That's IT.", "Same toe!"])
            restUntil = clock + 2.4; if ball.kicks >= 2 { charge = true; backUp(from: dir) }
        case .egg: whack(); restUntil = clock + 0.7; if ball.kicks == 1 { talk(["Funny shape.", "It went crack!"], always: true) } else if ball.kicks == 2 { talk(twist ? ["It's peeping! Sweetly!", "Something nice is in there."] : ["It's peeping?", "Something moved."], always: true) }
        case .jelly:
            ball.kick(dir)
            if ball.kicks == 1 { pet.squashV += 4; pet.hop(40); world.store.bumpedBall(); say(["Eww! It's WET!", "It wobbled at me."]); restUntil = clock + 1.2; return }
            let s = world.store.s; world.store.s.food = min(100, s.food + 4); world.store.s.joy = min(100, s.joy + 1)
            pet.start(.eat(.pudding), 1.7); Sound.shared.play(.eat); restUntil = clock + 1.9
            if ball.kicks == 3, twist { // chilli jelly
                cue(1.0) { [self] in pet.tint = 0xE5483A; pet.tintLeft = 4; pet.start(.startle, 1.2); pet.hop(90); Sound.shared.play(.eek); for _ in 0..<10 { pet.particles.append(Particle(kind: .smoke, x: pet.flip ? -8 : 8, y: -30, vx: (pet.flip ? -1 : 1) * .random(in: 20...60), vy: .random(in: -50...(-20)), life: 1, color: 0xFF8A4A)) }
                    talk(["SPICY! It's SPICY JELLY!", "WHO MAKES CHILLI JELLY?!", "Water. WATER."], always: true) }
            } else { talk(ball.kicks == 2 ? ["...wait.", "Hang on. *lick*"] : ball.kicks == 3 ? ["It's LIME!", "Don't tell anyone."] : ["What ball?", "There was never a ball."], always: true) }
        case .runner:
            if ball.phase == 2 {
                ball.hugged(); pet.start(.purr, 2.8); pet.burst(.heart, 5, y: -30); world.store.bumpedBall(); restUntil = clock + 3
                if twist { world.store.s.coins += 5; Sound.shared.play(.coin); talk(["It gave me 5 coins! BEST friends.", "A thank-you gift! 5 coins!"], always: true) } else { talk(["Got you! Friends?", "I only wanted a hug!"], always: true) }
            }
            else if ball.phase == 0 { whack(); restUntil = clock + 0.5; say(["IT HAS LEGS!", "COME BACK!", "Why's it SCREAMING?"]) }
            else { pet.hop(50); restUntil = clock + 0.6 }
        case .many: whack(); restUntil = clock + 0.8; if ball.kicks == 0, ball.crowd == 2 { say(["Two! Even better!", "Buy one, get one!"]) } else if ball.crowd == 8 { talk(["Um.", "That's plenty, thanks."], always: true) } else { greet() }
        case .magnet: ball.stick(); magnetLeft = 8; restUntil = clock + 9; say(["It's stuck to my NOSE!", "It wants your mouse!", "I can't stop walking!"])
        case .gum: ball.stick(); gumLeft = 4.5; pet.start(.stuck, 4.5); restUntil = clock + 5; say(["EW! It's STUCK!", "Get it OFF!", "My foot! My beautiful foot!"])
        case .paint:
            let (col, name) = [(RGB(0xE5483A), "red"), (0x3E7CC9, "blue"), (0x66B155, "green"), (0xFFD74F, "yellow"), (0xE86A92, "pink"), (0x2FA58C, "teal"), (0xF2832E, "orange")].randomElement()!
            ball.burst(); pet.tint = col; pet.tintLeft = 14; pet.rainbow = twist; Sound.shared.play(.squelch); for _ in 0..<14 { pet.particles.append(Particle(kind: .crumb, x: .random(in: -14...14), y: .random(in: -40...(-6)), vx: .random(in: -70...70), vy: .random(in: -70...(-10)), life: 0.8, color: col)) }
            say(twist ? ["I'm EVERY colour!", "RAINBOW MODE!", "I'm a disco now."] : ["Am I... \(name) now?", "I'm \(name)! I LOVE it.", "Is \(name) my colour?"]); world.store.s.life.memories["paint"]?.note = twist ? "every colour" : name; restUntil = clock + 2
        case .shrink:
            ball.burst(); pet.smallTo = twist ? 0.3 : 0.5; pet.smallLeft = 12; wasSmall = true; Sound.shared.play(.tone(3)); restUntil = clock + 1
            say(twist ? ["I'm a SPECK!", "Hello? I'm down here!", "Don't vacuum. Please don't vacuum."] : ["Who made the room BIGGER?", "I'm tiny! Look how tiny!", "Everything's so far away."])
        case .ice:
            ball.burst(); pet.ice = 3.5; pet.walking = false; Sound.shared.play(.crack); restUntil = clock + 5
            if twist { skate = (gap < 0 ? 1 : -1) * 300; say(["Wheeee- I mean, brrr!", "I'm an ice cube! On the move!"]) } else { say(["Brrr-", "Cold cold cold-"]) }
        case .disco:
            whack(); restUntil = clock + 1; pet.start(.trick(.dance, true), 9)
            if twist { restUntil = clock + 9; say(["DANCE-OFF! You're going down, ball!", "Oh, it's a DANCE-OFF."]); cue(3) { [self] in pet.start(.trick(.spin, true), Trick.spin.length) }; cue(4.6) { [self] in pet.start(.trick(.backflip, true), Trick.backflip.length) }; cue(6.2) { [self] in pet.start(.trick(.dance, true), 3); talk(["I win. Obviously.", "Flawless victory."], always: true) } }
            else { say(["Oh, it's THAT kind of ball.", "This is my song!", "Everybody move!"]) }
        }
    }
    /// A run-up, for charging at things he shouldn't.
    private var runUp: Double?
    private func backUp(from dir: Double) { guard let f = screen(at: pos)?.visibleFrame else { return }; runUp = max(f.minX + 50, min(f.maxX - 50, pos.x - dir * 260)) }
    /// Small things that go on while a joke ball is about.
    private func antics(_ dt: Double) {
        guard ball.out, able else { runUp = nil; return }
        if ball.kind == .many, ball.phase == 1, !crowded { crowded = true; if state == .ground { goal = nil; pet.start(.startle, 2.4); pet.hop(90) }; talk(["TOO MANY BALLS!", "WHO ORDERED THESE?!", "Make it stop!"], always: true) }
        if ball.kind == .whoopee, ball.phase == 1, state == .ground, !pet.busy { goal = nil; pet.start(.giggle, 3.6); talk(["HAHAHA! It FARTED!", "That wasn't me!", "Pardon you!"], always: true) }
        if ball.kind == .disco, ball.phase == 1 { notesIn -= dt; if notesIn <= 0 { notesIn = 0.45; pet.burst(.note, 1, color: JokeArt.hues.randomElement()!, y: -34) } }
        // Dropped on his head from a height.
        if ball.kind == .bowling, ball.phase == 0, !bonked, state == .ground, ball.vel.dy < -700, abs(ball.pos.x - pos.x) < 34, ball.pos.y - pos.y < 70, ball.pos.y > pos.y { bonked = true; goal = nil; pet.walking = false; pet.start(.splat, 2.2); pet.squashV += 9; pet.burst(.spark, 8); Sound.shared.play(.thud); talk(["hhhhhggg", "Heavy. Ball. Heavy."], always: true) }
    }

    /// The new odd things: stuck magnets and gum, the paper plane and the parade. True while one has him.
    private func busyWithOddity(_ dt: Double) -> Bool {
        if magnetLeft > 0 {
            guard ball.out, ball.kind == .magnet else { magnetLeft = 0; return false }
            magnetLeft -= dt; let m = NSEvent.mouseLocation, d = m.x - pos.x
            if abs(d) > 24 { pet.flip = d < 0; pos.x += (d < 0 ? -1 : 1) * min(abs(d), 150 * dt); pet.start(.dragged, 0.2); if Double.random(in: 0...1) < dt * 20 { pet.particles.append(Particle(kind: .crumb, x: pet.flip ? 10 : -10, y: -2, vx: pet.flip ? 30 : -30, vy: -20, life: 0.4, color: 0xE9DFC8)) } } else { pet.walking = false }
            if magnetLeft <= 0 { ball.unstick(CGVector(dx: (pet.flip ? -1 : 1) * 220, dy: 320)); Sound.shared.play(.tick); pet.start(.dizzy, 1.4)
                if ball.twist { world.store.s.coins += 3; Sound.shared.play(.coin); pet.burst(.spark, 10, color: 0xF2C14E); talk(["It pulled 3 coins out of your desktop!", "Magnet's gift: 3 coins!"], always: true) } else { talk(["Finally. My nose.", "I have a magnetic personality."], always: true) } }
            return true
        }
        if gumLeft > 0 {
            guard ball.out, ball.kind == .gum else { gumLeft = 0; return false }
            gumLeft -= dt; if case .stuck = pet.act {} else { pet.start(.stuck, gumLeft) }
            if ball.twist { pet.gum = max(0, min(1, (1.6 - gumLeft) / 1.3)) }
            if gumLeft <= 0, ball.twist { pet.gum = 0; ball.burst(); Sound.shared.play(.pop); pet.tint = 0xF58BB4; pet.tintLeft = 3; pet.start(.dizzy, 1.4); talk(["...I panicked.", "I blew a bubble. Why did I do that.", "It's on my FACE now."], always: true); return true }
            if gumLeft <= 0 { ball.unstick(CGVector(dx: (pet.flip ? -1 : 1) * .random(in: 700...1000), dy: .random(in: 600...900))); pet.start(.happy, 1.2); pet.hop(70); Sound.shared.play(.jump); talk(["FREEDOM!", "Yoink! Off!", "And STAY off."], always: true) }
            return true
        }
        if poseLeft > 0 { runPose(dt); return true }
        if moonLeft > 0 {
            moonLeft -= dt; guard let f = screen(at: pos)?.visibleFrame else { moonLeft = 0; return false }
            if pos.x < f.minX + 50 { moonDir = 1 } else if pos.x > f.maxX - 50 { moonDir = -1 }
            pet.walking = true; pet.flip = moonDir > 0; pos.x += moonDir * 60 * dt
            if Double.random(in: 0...1) < dt * 8 { pet.particles.append(Particle(kind: .spark, x: .random(in: -10...10), y: -2, vx: 0, vy: -20, life: 0.6, color: 0xFFE27A)) }
            if moonLeft <= 0 { pet.walking = false
                if Self.twisty || Double.random(in: 0...1) < 0.2 { pet.start(.splat, 1.6); Sound.shared.play(.thud); talk(["I meant to do that.", "The floor moved.", "...nobody saw that."], always: true) }
                else { pet.start(.trick(.spin, true), Trick.spin.length); talk(["Hee-hee!", "Smooth.", "Like butter."], always: true) } }
            return true
        }
        if paradeLeft > 0, pet.gear != .flag { paradeLeft = 0 } // lost his flag in a fall. Without this he'd count as busy for good
        if paradeLeft > 0 {
            paradeLeft -= dt; drumIn -= dt; guard let f = screen(at: pos)?.visibleFrame else { return false }
            if drumIn <= 0 { drumIn = 0.5; Sound.shared.play(.thud); pet.squashV += 2 }
            if pos.x < f.minX + 60 { paradeDir = 1 } else if pos.x > f.maxX - 60 { paradeDir = -1 }
            pet.walking = true; pet.flip = paradeDir < 0; pos.x += paradeDir * 72 * dt
            if paradeLeft <= 0 { pet.gear = nil; pet.walking = false; pet.start(.happy, 2); pet.burst(.note, 5, color: 0xFFD74F); Sound.shared.play(.done); talk(["Thank you, thank you.", "Same time tomorrow!", "Best parade ever."], always: true) }
            return true
        }
        if planeLeft > 0 {
            if !planeOut { if !pet.busy { throwPlane() }; return true }
            let x = planePos.x
            if planeLanded { if stroll(to: x, 170, dt) { planeOut = false; plane.hide(); planeLeft -= 1; Sound.shared.play(.click); if planeLeft > 0 { pet.start(.crouch, 0.8); talk(["Again!", "One more!"]) } else { pet.start(.happy, 1.6); talk(["Nailed the landing.", "Best flight ever."]) } } }
            else if abs(x - pos.x) > 30 { _ = stroll(to: x, 210, dt) } else { pet.walking = false; pet.look = (0, -1) }
            return true
        }
        return false
    }
    private func throwPlane() {
        guard let f = screen(at: pos)?.visibleFrame else { planeLeft = 0; return }
        let dir = pos.x < f.midX ? 1.0 : -1; pet.flip = dir < 0
        planePos = CGPoint(x: pos.x + dir * 24, y: pos.y + 60); planeVel = CGVector(dx: dir * 320, dy: 170); planeAge = 0; planeOut = true; planeLanded = false; pet.squashV -= 5; Sound.shared.play(.jump)
    }
    /// The plane glides on its own, whatever he's up to.
    private func flyPlane(_ dt: Double) {
        guard planeOut else { return }
        planeAge += dt; guard let f = screen(at: planePos)?.visibleFrame, planeAge < 30 else { planeOut = false; planeLeft = 0; plane.hide(); return }
        if !planeLanded {
            planeVel.dy = max(-110, planeVel.dy - 140 * dt + sin(planeAge * 2.6) * 120 * dt); planePos.x += planeVel.dx * dt; planePos.y += planeVel.dy * dt
            if planePos.x < f.minX + 20 || planePos.x > f.maxX - 20 { planeVel.dx = -planeVel.dx * 0.8; planePos.x = max(f.minX + 20, min(f.maxX - 20, planePos.x)) }
            if planePos.y <= f.minY + 8 { planePos.y = f.minY + 8; planeLanded = true; Sound.shared.play(.tap) }
        }
        let left = planeVel.dx < 0, tilt = planeLanded ? 0 : max(-0.6, min(0.6, -atan2(planeVel.dy, abs(planeVel.dx))))
        plane.draw(JokeArt.plane(tilt, left: left), at: planePos)
    }
    // MARK: Remembering, and the moment he's in

    /// Runs `f` after a pause, unless he gets picked up first.
    private func cue(_ after: Double, _ f: @escaping () -> Void) { cues.append((clock + after, f)) }
    private func runCues() { guard !cues.isEmpty else { return }; let due = cues.filter { $0.0 <= clock }; cues.removeAll { $0.0 <= clock }; due.forEach { $0.1() } }
    /// Stands still (or walks to `to`) and does nothing of his own for a while.
    private func hold(_ s: Double, to x: Double? = nil) { holdUntil = max(holdUntil, clock + s); if let x { holdGoal = x } }

    /// Says something about `key` happening: a callback to last time, something about right now, or one of `base`.
    private func react(_ key: String, _ title: String, _ base: [String]) {
        let past = world.store.recall(key, title), now = flavour(key)
        if let past, Self.twisty || Double.random(in: 0...1) < 0.7 { talk([past], always: true) }
        else if !now.isEmpty, Double.random(in: 0...1) < 0.35 { talk(now, always: true) }
        else { talk(base, always: true) }
    }
    /// What he might open with when a joke ball reaches him.
    private func opening(_ k: BallKind) -> String? {
        let titles: [BallKind: String] = [.whoopee: "farting balloon", .bowling: "bowling ball", .egg: "egg", .jelly: "jelly", .runner: "runaway ball", .many: "ball swarm", .disco: "disco ball", .magnet: "magnet", .paint: "paint ball", .shrink: "shrink ball", .ice: "ice ball", .gum: "gumball"]
        let past = world.store.recall(k.rawValue, titles[k] ?? "ball", noted: k == .paint ? "Last time I came out {}. What'll it be?" : nil), now = flavour(k.rawValue)
        if let past, Self.twisty || Double.random(in: 0...1) < 0.7 { return past }
        if !now.isEmpty, Double.random(in: 0...1) < 0.35 { return now.randomElement() }
        return nil
    }
    /// Looked up every few seconds at most, since the hour doesn't change much between frames.
    private var isNight: Bool {
        if clock - nightAt > 5 { nightAt = clock; let h = Calendar.current.component(.hour, from: Date()); night = h >= 20 || h < 6 }
        return night
    }
    private var nightAt = -99.0, night = false
    /// Lines that only make sense right now: the hour, the day, his mood, what he's wearing.
    private func flavour(_ key: String) -> [String] {
        let s = world.store.s, cal = Calendar.current, d = Date(), h = cal.component(.hour, from: d), wd = cal.component(.weekday, from: d), month = cal.component(.month, from: d), w = Set(s.worn)
        var l: [String] = []
        if h >= 23 || h < 5 { l += ["At THIS hour?", "Shouldn't we both be asleep?", "Midnight chaos. My favourite."] } else if h < 9 { l += ["Bit early for this.", "I haven't even had breakfast!"] }
        if wd == 6 { l.append("Friday energy!") } else if wd == 2 { l.append("Mondays, honestly.") }
        switch world.store.mood { case .tired: l += ["Too sleepy for this.", "*grumble grumble*"]; case .hungry: l.append("Is it edible? Please be edible."); case .radiant: l.append("Nothing can ruin today!"); default: break }
        let rough = ["bomb", "bowling", "gum", "chicken", "ice", "magnet", "paint", "present", "ufo", "fly", "dud"].contains(key)
        if rough, w.contains(.crown) { l += ["Unhand your king!", "Is this any way to treat royalty?"] }
        if rough, w.contains(.topper) { l.append("Not the HAT!") }
        if rough, w.contains(.halo) { l.append("I've been GOOD! Mostly!") }
        if w.contains(.shades), key == "disco" || key == "star" || key == "ufo" { l.append("Good thing I wore my shades.") }
        if w.contains(.headphones), key == "disco" { l.append("Already had my headphones on!") }
        if w.contains(.scarf) || w.contains(.beanie), key == "ice" || key == "snow" { l.append("Glad I dressed warm!") }
        if w.contains(.goggles), key == "paint" || key == "jelly" { l.append("Goggles on. Safety first.") }
        if w.contains(.wizard), key == "shrink" || key == "ufo" || key == "ghost" { l.append("Was that a spell? I'M the wizard here!") }
        if w.contains(.antlers), key == "snow" || key == "present" { l.append("Reindeer business. I'll handle it.") }
        if !w.isEmpty, key == "paint" { l.append("My OUTFIT!") }
        if month == 12, ["ice", "snow", "present"].contains(key) { l.append("Very festive.") }
        if month == 10, key == "ghost" { l.append("Spooky season!") }
        return l
    }

    // MARK: Dancing to music

    /// While the Music app plays, he bobs along to the beat whenever he's not up to something else.
    private func groove(_ dt: Double) {
        musicNews(dt)
        let free = music.on && music.playing && able && state == .ground && visit == nil && !ball.out && !chicken.out && pending == nil && pendingHabit == nil && moonLeft <= 0 && paradeLeft <= 0 && planeLeft == 0 && pet.ice <= 0 && clock >= holdUntil && poseLeft <= 0
        guard free else {
            if vibing, !music.playing, vibeSince > 8, Self.twisty || Double.random(in: 0...1) < 0.4 { talk(["Hey! I was dancing to that!", "Aww, it stopped.", "Encore! ENCORE!", "Wait, I was just getting into it.", "Intermission? Okay. I'll stretch."], always: true) }
            if vibing { vibing = false; pet.groove = nil; if pet.held != .katana { pet.held = nil }; pet.rain = 0 }; if !music.playing { songSaid = nil }
            return
        }
        if !vibing { vibing = true; vibeSince = 0; lastPhase = 0; goal = nil }
        vibeSince += dt; listened += dt
        if heldLeft > 0 { heldLeft -= dt; if heldLeft <= 0, pet.held != .katana { pet.held = nil } }
        // The real beat once he's caught it, and a steady groove until then.
        let phase: Double
        if music.hearsBeat, let ph = music.beats.phase(ahead: 3) { phase = ph } else { let q = music.since * 112 / 60; phase = q - q.rounded(.down) }
        // A beat is wherever the phase wraps round. Counting them ourselves keeps the count steady when the guess is nudged.
        if phase < lastPhase - 0.5, clock - lastBeatAt > 0.25 { beatNo += 1; lastBeatAt = clock; onBeat(beatNo) }
        lastPhase = phase; pet.groove = phase; pet.grooveCount = beatNo
        if let s = music.song, s != songSaid, vibeSince > 1.5 { songSaid = s; toldTempo = false; if Feature.songTalk.on { announce(s) }; poemFor(s) }
        if !toldTempo, music.hearsBeat, music.since > 14, let b = music.beats.bpm {
            toldTempo = true
            if Self.twisty || Double.random(in: 0...1) < 0.3 { talk(["This one's about \(Int(b.rounded())) beats a minute. I counted.", b > 135 ? "So FAST! My feet can't keep up!" : b < 85 ? "Nice and slow. Very swaying." : "Perfect bopping speed."], always: true) }
        }
        sing()
        // Loud again after a quiet stretch.
        if music.drops != dropsSeen {
            dropsSeen = music.drops; if Self.trace { print("DROP") }
            if Feature.songMoments.on { moment(.drop) }
            else { pet.hop(95); pet.squashV -= 6; pet.burst(.spark, 12); headbang = 8; if dropSaidFor != music.song, world.store.s.chatter, Self.twisty || Double.random(in: 0...1) < 0.7, let l = SongTalk.pick(SongTalk.drops) { dropSaidFor = music.song; talk([l], always: true) } }
        }
        moments()
        if music.quietFor > 3, !saidQuiet { saidQuiet = true; if Double.random(in: 0...1) < 0.4 { talk(["Shh. Quiet bit.", "Ooh, the calm part.", "Waiting for it to come back...", "*sways gently*"]) }; if pet.held == nil, Double.random(in: 0...1) < 0.5 { pet.held = .lighter; heldLeft = 10 } } else if music.quietFor == 0 { saidQuiet = false }
        // Long listening sessions.
        for (mins, line) in [(30.0, "We've been jamming for half an hour!"), (60, "A whole hour of music! My feet hurt. Worth it."), (120, "Two hours! We're basically a band now.")] where listened >= mins * 60 && listened - dt < mins * 60 { talk([line], always: true) }
    }
    /// Every frame while he's dancing: cuts and beat switches he hears, words coming back, and bracing for moments he remembers.
    private func moments() {
        if music.cuts != cutsSeen { cutsSeen = music.cuts; if Self.trace { print("CUT") }; if Feature.songMoments.on { moment(.cut) } }
        if music.switches != switchesSeen { switchesSeen = music.switches; if Self.trace { print("SWITCH") }; if Feature.songMoments.on { moment(.switchUp) } }
        guard Feature.songMoments.on, let s = music.song, let pos = music.position else { return }
        defer { lastPos = pos }
        if pos < lastPos - 2 || pos > lastPos + 3 { braced = []; warned = false } // skipped back or ahead in the song
        if wordsBackFor != s, let lines = music.lyrics { wordsBackFor = s; wordsBack = Moments.returns(lines) }
        if wordsBackFor == s, pos - lastPos < 1, wordsBack.contains(where: { $0 > lastPos && $0 <= pos }) { moment(.back) }
        // Moments he heard here before: brace a second early.
        if keyFor != s { keyFor = s; momentKey = Moments.key(s.artist, s.name) }
        if let m = Moments.upcoming(momentKey, at: pos), !braced.contains(Int(m.at)) {
            braced.insert(Int(m.at))
            if poseLeft <= 0 { pet.start(.crouch, max(0.6, m.at - pos)) }
            if world.store.s.chatter, Self.twisty || Double.random(in: 0...1) < 0.35, let l = SongTalk.pick(Moments.bracing) { talk([l], always: true) }
        }
        // The one the notes put at a rough time.
        if !warned, clock - warnAt > 0.5 { warnAt = clock } else { return } // it's a ten second window, so twice a second will do
        if Moments.headsUp(s.artist, s.name, at: pos) != nil {
            warned = true
            if world.store.s.chatter, Self.twisty || Double.random(in: 0...1) < 0.6, let l = SongTalk.pick(Moments.warning) { talk([l], always: true) }
        }
    }
    /// A big moment, heard just now: remember where it was, move, and maybe say something about it.
    private func moment(_ k: Moments.Kind) {
        guard let s = music.song else { return }
        let pos = music.position
        if let pos, k != .back { Moments.learn(Moments.key(s.artist, s.name), k, at: pos) }
        let paced = momentPace.may(at: clock)
        guard paced || k == .drop else { return } // a drop always gets a hop, like it always has
        let hint = pos.flatMap { Moments.hint(s.artist, s.name, heard: k, at: $0, length: s.length) }, shown = hint?.kind ?? k
        switch Moments.move(shown) {
        case .headbang: pet.hop(95); pet.squashV -= 6; pet.burst(.spark, 12); headbang = 8
        case .flinch: pet.start(.startle, 0.7); pet.hop(50)
        case .nod: headbang = 4; pet.hop(35)
        case .freeze: pet.start(.startle, 0.5)
        }
        guard paced, world.store.s.chatter else { return }
        let m = world.store.s.life.memories["artist:" + s.artist.lowercased()], n = m?.day == PetStore.stamp(Date()) ? m?.today ?? 1 : 1
        guard Self.twisty || hint != nil || Double.random(in: 0...1) < Moments.talkChance(today: n),
              let l = SongTalk.pick(Moments.lines(shown, fan: SongTalk.fan(s.artist)), first: hint?.lines ?? []) else { return }
        talk([l], always: true)
    }
    /// Dresses him for whichever Jane Remover or brakence album is playing, or, on an album's birthday, for that one all day.
    /// The prop stays on through a short pause, and he mentions it now and then (not every song).
    private func dressForEra(_ dt: Double) {
        eraWait += dt; guard eraWait >= 0.25 else { return } // four looks a second is plenty
        let dt = eraWait; eraWait = 0
        let now = Date(), day = Calendar.current.startOfDay(for: now).timeIntervalSince1970
        if eraDay.stamp != day { eraDay = (day, Releases.era(on: now)) }
        var e: Era?
        if Feature.eras.on {
            if music.playing, let s = music.song, let x = Era.of(artist: s.artist, album: s.album, song: s.name) { e = x; eraLinger = 20 }
            else if eraLinger > 0, pet.era != nil { eraLinger -= dt; e = pet.era }
            else { e = eraDay.era }
        }
        guard e != pet.era else { return }
        pet.era = e; world.roomPet.era = e
        guard let e, e != eraDay.era, able, world.store.s.chatter, clock - (eraSaid[e] ?? -1e9) > 3 * 3600 else { return }
        eraSaid[e] = clock; pet.burst(.spark, 4, color: 0xFFF4C2, y: -34)
        if Self.twisty || Double.random(in: 0...1) < 0.5 { cue(9) { [self] in if pet.era == e { talk(e.donning, always: true) } } }
    }
    /// Song changes: skips, finishes, and keeping count of who you've been playing.
    private func musicNews(_ dt: Double) {
        if clock - songDayCheck > 60 { songDayCheck = clock; pickSongOfTheDay() }
        guard music.changes != changesSeen else { return }
        changesSeen = music.changes; singQueue = []; sangFor = nil; rainy = false
        logListen()
        momentPace = Moments.Pace(); braced = []; warned = false; lastPos = 0
        if let s = music.song, !s.artist.isEmpty { // how many from them, today and ever
            let key = "artist:" + s.artist.lowercased(); var m = world.store.s.life.memories[key] ?? Memory()
            let today = PetStore.stamp(Date()); m.today = m.day == today ? m.today + 1 : 1; m.day = today; m.count += 1; m.last = Date(); m.note = s.artist
            world.store.s.life.memories[key] = m
        }
        if let s = music.song, let l = world.store.heard(s.name, s.artist, album: s.album) { cue(4) { [self] in talk([l], always: true) } }
        else if music.song != nil { weekly() }
        guard vibing, let (old, played) = music.previous else { return }
        if played > 1, played < 25 { if world.store.s.chatter, Self.twisty || Double.random(in: 0...1) < 0.4, let l = SongTalk.pick(SongTalk.skipped) { talk([l], always: true) } }
        else if old.length > 0, played > old.length * 0.85, Double.random(in: 0...1) < 0.25, world.store.s.chatter, let l = SongTalk.pick(SongTalk.finished) { talk([l], always: true) }
    }
    /// Writes the song that just ended into his weekly recap (Recap.swift), if he heard enough of it.
    private func logListen() {
        guard let (old, played) = music.previous, listens.add(old.name, old.artist, heard: played, length: old.length) else { return }
        listens.save()
    }
    /// The first song of a new week: he tells you how last week went, once. And he writes you a letter about it (Letters.swift).
    private func weekly() {
        guard world.store.s.form != .egg, !world.store.s.asleep, !world.store.s.dim else { return }
        if Feature.weeklyRecap.on, let r = listens.due() {
            listens.told = r.start.timeIntervalSince1970; listens.save()
            cue(6) { [self] in talk([r.lastWeekAloud()], always: true) }
        }
        if Feature.weeklyLetter.on, let r = Letters.due(listens, Letters.load()) {
            var all = Letters.load(); all.add(Letters.write(r, name: world.store.s.name)); all.save()
            cue(14) { [self] in talk(["I wrote you a letter about last week. It's in my Letters, under the menu."], always: true) }
        }
    }
    /// Once a morning, a song from the ones he's heard (unless the switch is off).
    private func pickSongOfTheDay() {
        guard Feature.songOfDay.on, world.store.s.form != .egg, songDay.pickIfNeeded(listens) else { return }
        songDay.save()
    }
    /// From the menu: a new song of the day for today, whatever the switch says.
    func pickSongOfTheDayNow() { listens = ListenLog.load(); if songDay.pickNow(listens) != nil { songDay.save() } }
    /// From the menu: this week so far, out loud.
    func recapAloud() { listens = ListenLog.load(); talk([listens.week().spoken(world.store.s.name)], always: true) }
    /// Now and then, as a new song starts, a little poem about it, a few seconds in so it doesn't crowd the announcement.
    private func poemFor(_ s: MusicListener.Song) {
        guard Feature.poems.on, world.store.s.form != .egg, !world.store.s.asleep, !world.store.s.dim, let p = poems.maybe(name: s.name, artist: s.artist) else { return }
        poems.save()
        cue(9) { [self] in if vibing { poemSay(p.text) } }
    }
    /// From the menu: one of the poems he's written, out loud again.
    func poemAloud(_ i: Int) { guard poems.poems.indices.contains(i) else { return }; poemSay(poems.poems[i].text) }
    /// From the menu: a new poem about the song playing now (or a general one if nothing is).
    func writePoem() { let p = poems.write(name: music.song?.name ?? "", artist: music.song?.artist ?? ""); poems.save(); poemSay(p.text) }
    /// A poem stays up a few seconds longer than a line, so there is time to read all three lines.
    private func poemSay(_ t: String) { if world.store.s.chatter { world.say(t, 6) } }
    private func announce(_ s: MusicListener.Song) {
        let past = world.store.s.life.memories["song"]?.note, same = past == s.name
        _ = world.store.recall("song", "song", note: s.name)
        let artist = s.artist.lowercased(), album = s.album.lowercased(), genre = music.genre.lowercased()
        var lines = ["Ooh, I like this one!", "Turn it up!", "Is this a dancing song? It's a dancing song.", "Music! My feet are moving on their own.", "Oh, this one SLAPS.", "My ears are so happy right now.",
                     "New song, new moves!", "Hold on. I need to feel this one.", "Okay okay okay, I see you.", "This is going on my playlist. I don't have a playlist. Making one.", "Bop detected.",
                     "I was BORN for this song.", "My tail knows this one.", "Shh. Listening face.", "You have great taste. Just saying.", "Oh, a VIBE.", "Volume check: perfect."]
        if !s.name.isEmpty { lines += ["Ooh, \"\(s.name)\"!", "\"\(s.name)\"! Good pick.", "\"\(s.name)\"... say less."] }
        if !s.artist.isEmpty { lines += ["\(s.artist)? Excellent taste.", "\(s.artist) always gets me moving."] }
        if !s.album.isEmpty, s.album != s.name { lines.append("Ooh, from \(s.album)!") }
        let byGenre: [(String, [String])] = [("hip", ["Bars. BARS.", "I'm nodding. I'm nodding so hard."]), ("rap", ["Bars. BARS."]), ("electronic", ["Beep boop, but make it music.", "Wub wub. Is that the word?"]), ("dance", ["Dance music! Says so right on the tin."]),
            ("rock", ["Time to ROCK.", "Air guitar? Air guitar."]), ("metal", ["METAL. *headbangs gently*"]), ("punk", ["Punk! I'm being so rebellious right now."]), ("pop", ["Pop! I'm popping!"]), ("jazz", ["Jazz paws. Ooh, jazzy."]),
            ("classical", ["Very fancy. Adjusting my posture."]), ("r&b", ["Smooooth."]), ("soul", ["Smooooth."]), ("alternative", ["Alt Glim mode activated."]), ("indie", ["Indie Glim mode activated."]), ("country", ["Yeehaw? Yeehaw."]), ("ambient", ["Floaty..."])]
        for (g, l) in byGenre where genre.contains(g) { lines += l }
        let h = Calendar.current.component(.hour, from: Date())
        if h >= 23 || h < 5 { lines.append("Late-night tunes. The best kind.") } else if h < 10 { lines.append("Morning music! Good start.") }
        let w = Set(world.store.s.worn)
        if w.contains(.headphones) { lines.append("I can hear it through my headphones too!") }; if w.contains(.shades) { lines.append("Shades on. Music on.") }; if w.contains(.crown) { lines.append("A royal concert. For me.") }
        if let m = world.store.s.life.memories["artist:" + artist] {
            if m.today >= 3 { lines.append("That's \(m.today) \(s.artist) songs today. A theme!") }
            let top = world.store.s.life.memories.filter { $0.key.hasPrefix("artist:") }.max { $0.value.count < $1.value.count }
            if m.count >= 10, top?.key == "artist:" + artist { lines.append("You REALLY like \(s.artist), huh? Me too, now.") }
        }
        var always = Self.twisty || Double.random(in: 0...1) < 0.5, special: [String] = []
        if let fan = SongTalk.fan(s.artist) {
            // His favourite artists get big pools of their own, and he comments less often the more of theirs you've had today.
            let m = world.store.s.life.memories["artist:" + artist], n = m?.day == PetStore.stamp(Date()) ? m?.today ?? 1 : 1
            (lines, special) = SongTalk.announce(fan, song: s.name, album: s.album, today: n, ever: m?.count ?? 0, hour: h)
            always = Self.twisty || Double.random(in: 0...1) < SongTalk.chance(today: n)
            if Feature.releaseDays.on, let r = Releases.birthday(artist: s.artist, album: s.album, song: s.name, on: Date()) { special = Releases.onItsBirthday(r); always = true; pet.burst(.spark, 6, y: -34) }
            if fan == .jane, album.contains("revengeseekerz"), Self.twisty || Double.random(in: 0...1) < 0.2 { cue(7) { [self] in if vibing, poseLeft <= 0 { strikePose() } } }
            if fan == .brakence, Self.twisty || Double.random(in: 0...1) < SongTalk.rainChance(today: n) { rainy = true; cue(5) { [self] in if vibing { pet.rain = 22; if let l = SongTalk.pick(SongTalk.rain) { talk([l], always: true) } } } }
        }
        if same { lines = SongTalk.again; special = [] }
        guard always || clock < askedUntil || energy != .chill && Double.random(in: 0...1) < 0.4, world.store.s.chatter, let l = SongTalk.pick(lines, first: special) else { return }
        talk([l], always: true)
    }
    /// Play, pause, skip and love from his menu, with a bit of a reaction.
    func musicControl(_ c: MusicListener.Control) {
        music.control(c)
        guard able else { return }
        switch c {
        case .love: pet.burst(.heart, 7, y: -30); pet.hop(40); talk(["Loved! Good call.", "Hearted. This one's a keeper.", "*adds it to my heart*"], always: true)
        case .next: talk(["Next!", "Skipping. On it.", "Ooh, what's next?"])
        case .previous: talk(["Back again!", "One more time!"])
        case .library: pet.burst(.note, 4, color: 0xFFD74F); talk(["Saved to your library!", "Filed away. Good song."], always: true)
        case .playPause: break
        }
    }
    /// Sings a few lines along with the song, at the right moments, when the lyrics are in.
    private func sing() {
        guard music.sings, world.store.s.chatter, let pos = music.position, let lines = music.lyrics, let s = music.song else { return }
        if sangFor != s {
            sangFor = s
            if lines.isEmpty { if music.instrumental, Double.random(in: 0...1) < 0.3 { talk(["No words in this one. Just vibes.", "Instrumental! I'll hum. Hmm hmm."]) }; return }
            let wanted = energy == .chill ? 2 : energy == .playful ? 3 : 4
            singQueue = Self.twisty || Double.random(in: 0...1) < 0.75 ? Lyrics.picks(lines, count: wanted) : []
            singQueue.removeAll { $0.at < pos }
        }
        guard let next = singQueue.first, pos >= next.at - 0.15 else { return }
        singQueue.removeFirst(); guard pos < next.at + 2 else { return }
        let after = lines.first { $0.at > next.at + 0.5 }?.at ?? next.at + 4, length = max(2, min(4.5, after - next.at))
        let words = next.text.count > 46 ? String(next.text.prefix(44)) + "…" : next.text
        world.say("♪ \(words) ♪", length); pet.singing = length
        if pet.held == nil || pet.held == .mic { pet.held = .mic; heldLeft = length + 0.3 }
    }
    private func onBeat(_ n: Int) {
        if Self.trace, let b = music.fake { let q = Double(music.beats.frames) / BeatTracker.rate / (60 / b); print("BEAT \(n) bpm=\(Int((music.beats.bpm ?? 0).rounded())) heard=\(music.hearsBeat) song=\(String(format: "%.2f", q - q.rounded(.down))) held=\(pet.held.map { "\($0)" } ?? "-")") }
        pet.squashV += headbang > 0 ? 7 : 2.5; if headbang > 0 { headbang -= 1 }
        if Double.random(in: 0...1) < 0.22 { pet.particles.append(Particle(kind: .note, x: .random(in: -16...16), y: -pet.tall - 6, vx: .random(in: -12...12), vy: -24, life: 1.5, color: [0xFFD74F, 0xFF9DB4, 0x8FD3FF].randomElement()!)) }
        // Every four bars, maybe a move.
        guard n % 16 == 0, case .idle = pet.act, !pet.walking, pet.held == nil else { return }
        guard Self.twisty || Double.random(in: 0...1) < (energy == .chill ? 0.3 : energy == .playful ? 0.55 : 0.85) else { return }
        let bpm = music.beats.bpm ?? 112, bar = 4 * 60 / bpm, genre = music.genre.lowercased(), h = Calendar.current.component(.hour, from: Date())
        var moves = [0, 1, 2, 3, 4, 5, 6]
        if genre.contains("rock") || genre.contains("metal") || genre.contains("punk") || genre.contains("alternative") { moves += [5, 5] }
        if bpm < 90 || music.quietFor > 0 { moves += [6, 6, 6] }
        if h >= 21 || h < 5 || bpm > 125 || genre.contains("electronic") || genre.contains("dance") { moves += [7, 7] }
        switch moves.randomElement()! {
        case 0: pet.start(.trick(.spin, true), Trick.spin.length)
        case 1: headbang = 8
        case 2: pet.start(.trick(.dance, true), bar * 2)
        case 3: guard let f = screen(at: pos)?.visibleFrame else { return }; goal = max(f.minX + 40, min(f.maxX - 40, pos.x + (Bool.random() ? 40 : -40)))
        case 4: pet.burst(.note, 6, color: 0xFFD74F); pet.hop(45)
        case 5: pet.held = .guitar; heldLeft = bar * 4; if Double.random(in: 0...1) < 0.5 { talk(["*shreds*", "AIR GUITAR SOLO!", "Wheedly wheedly weeee!"], always: true) }
        case 6: pet.held = .lighter; heldLeft = bar * 4; if Double.random(in: 0...1) < 0.4 { talk(["Lighters up!", "*sways with the crowd*"]) }
        default: pet.held = .glowsticks; heldLeft = bar * 4; if Double.random(in: 0...1) < 0.4 { talk(["GLOWSTICKS!", "Rave mode: on."]) }
        }
    }
    /// The flaming-sword pose: the room goes dark round him, the sword catches fire, and he looks very serious.
    private func strikePose() {
        guard able, state == .ground else { return }
        goal = nil; pet.walking = false; pet.flip = false; poseLeft = 14; holdUntil = clock + 14.5; pet.start(.brood, 14); pet.held = .katana; pet.lolly = true; pet.groove = nil
        if Self.trace { print("POSE") }
    }
    private func runPose(_ dt: Double) {
        poseLeft -= dt; let a = 14 - poseLeft, fade = max(0, min(1, a / 1.5, poseLeft / 1.5))
        pet.moody = fade; pet.walking = false; if case .brood = pet.act {} else { pet.start(.brood, max(0.1, poseLeft)) }
        if poseLeft <= 0 { endPose(); cue(0.5) { [self] in talk(["...I've always wanted to do that.", "Too cool. Even for me.", "Okay. Back to bopping.", "Nobody saw that. It was very cool."], always: true) } }
    }
    private func endPose() { poseLeft = 0; if pet.held == .katana { pet.held = nil }; pet.lolly = false; pet.moody = 0; if case .brood = pet.act { pet.start(.idle, 0) } }

    // MARK: Visitors

    /// Small things that drop by now and then.
    enum Visit: String, CaseIterable {
        case bird, snail, coin, ufo, ghost, fly, star, frog, tumbleweed, present, letter, snow, cookie
        var title: String { switch self { case .bird: "A bird"; case .snail: "A snail"; case .coin: "A lucky coin"; case .ufo: "A flying saucer"; case .ghost: "A ghost"; case .fly: "A fly"; case .star: "A shooting star"; case .frog: "A frog"; case .tumbleweed: "A tumbleweed"; case .present: "A present"; case .letter: "A letter"; case .snow: "Some snow"; case .cookie: "A falling cookie" } }
    }
    /// Starts a visit: the one asked for, or the next from a shuffled bag of what fits the time of year and day.
    func invite(_ asked: Visit?) {
        guard able, visit == nil, let f = screen(at: pos)?.visibleFrame else { return }
        var k = asked
        if k == nil {
            let dark = isNight
            func fits(_ v: Visit) -> Bool { switch v { case .ghost: dark || Days.holiday(Date()) == .halloween; case .star: dark && Weatherman.fresh.map { $0.sky == .clear } ?? true; case .snow: Weatherman.fresh?.sky == .snow || Days.season(Date()) == .winter; default: true } }
            if !visitBag.contains(where: fits) { visitBag = Visit.allCases.shuffled() }
            k = visitBag.first(where: fits); visitBag.removeAll { $0 == k }
        }
        guard let k else { return }
        if asked != nil { play.stop(); happen.stop(); settle(); askedUntil = clock + 14 }
        if Self.trace { print("VISIT \(k)") }
        visit = k; vAge = 0; vPhase = 0; vSeed = .random(in: 0..<1); vVel = .zero
        let side = pos.x < f.midX // he's on the left, so things come from the right
        switch k {
        case .bird: vLeft = side; vPos = CGPoint(x: side ? f.maxX + 30 : f.minX - 30, y: f.maxY - 80)
        case .snail, .frog, .tumbleweed: vLeft = side; vPos = CGPoint(x: side ? f.maxX + 10 : f.minX - 10, y: f.minY + 16)
        case .coin, .cookie, .present: vPos = CGPoint(x: max(f.minX + 40, min(f.maxX - 40, pos.x + (side ? 1 : -1) * .random(in: 110...220))), y: f.maxY - 20)
        case .ufo: vLeft = !side; vPos = CGPoint(x: side ? f.minX - 140 : f.maxX + 140, y: pos.y + 130)
        case .ghost: vLeft = side; vPos = CGPoint(x: pos.x + (side ? 300 : -300), y: pos.y + 50)
        case .fly: vPos = CGPoint(x: pos.x + (side ? 300 : -300), y: pos.y + 220)
        case .star: vLeft = Bool.random(); vPos = CGPoint(x: vLeft ? f.maxX - 60 : f.minX + 60, y: f.maxY - 70); vVel = CGVector(dx: vLeft ? -1100 : 1100, dy: -260)
        case .letter: vLeft = side; vPos = CGPoint(x: side ? f.maxX + 30 : f.minX - 30, y: pos.y + 240)
        case .snow: react("snow", "snowfall", ["SNOW! On my DESKTOP!", "It's snowing! Inside the computer!", "Catch one on your tongue! Like this!"])
        }
    }
    /// From the menu: a happening now, the one asked for or a surprise.
    func surprise(_ h: Happening?) { guard able else { return }; if let h { Diary.add("Something happened: \(h.title.lowercased()).") }; if visit != nil { endVisit() }; play.stop(); settle(); askedUntil = clock + 14; happen.start(h) }
    // MARK: Off the desktop, or behind something

    /// Puts away everything that's out with him, for when he goes. Nothing else would: it's all run from his own frames.
    private func tidy() {
        kitchen.stop(); play.tidy(); if visit != nil { endVisit() }
        planeOut = false; planeLeft = 0; plane.hide()
        napping = false; world.hushed = false; seen = 0
    }
    /// Whether he curls up while something fills the screen he's on. On unless it's turned off in his menu.
    var naps: Bool { get { UserDefaults.standard.object(forKey: "napFullScreen") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "napFullScreen") } }
    private func watchScreen(_ dt: Double) {
        if napping { napFor += dt }
        lookIn -= dt; guard lookIn <= 0 else { return }; lookIn = 2
        // A few looks in a row, so a passing overlay or a peek at the menu bar doesn't count.
        seen = (naps && world.store.s.form != .egg && filled()) == napping ? 0 : seen + 1
        guard seen >= (napping ? 2 : 3), state != .held else { return }
        seen = 0
        if napping { getUp() } else { curlUp() }
    }
    private func filled() -> Bool {
        if Self.trace { // test runs only pretend, for these seconds: "5-20"
            let t = (ProcessInfo.processInfo.environment["GLIM_FULLSCREEN"] ?? "").split(separator: "-").compactMap { Double($0) }
            return t.count == 2 && clock > t[0] && clock < t[1]
        }
        guard let f = screen(at: pos)?.frame, let top = NSScreen.screens.first?.frame.maxY else { return false }
        return FullScreen.fills(CGRect(x: f.minX, y: top - f.maxY, width: f.width, height: f.height), FullScreen.windows(me: Int(ProcessInfo.processInfo.processIdentifier)))
    }
    private func curlUp() {
        if Self.trace { print("NAP") }
        play.tidy(); kitchen.stop(); calm(); world.ballOut = false
        napping = true; napFor = 0; world.hushed = true; shush()
    }
    private func getUp() {
        if Self.trace { print("UP") }
        if napFor > 20 { Diary.add(Diary.one(["Had a nap while something filled the screen. Didn't miss much.", "Curled up for the full-screen film. I'm told it was good."])) }
        napping = false; world.hushed = false
        guard able, state == .ground, napFor > 20 || Self.trace else { return }
        pet.start(.habit(.yawn), Habit.yawn.length); talk(["*yaaawn* All done?", "Mmf. Did I miss the ending?", "*stretches* Hi again.", "I wasn't asleep. I was resting my glow."], always: true)
    }
    /// A ball or its puff of smoke, which can be out on the desktop without him.
    var loose: Bool { ball.out || ball.effect.on }
    /// How long until the next frame is worth having. Sixty a second whenever anything's moving or your pointer's moving about near him,
    /// thirty while he only breathes, sways to music or sits on a window, and fifteen while he sleeps. That's what each of those is drawn at anyway.
    var pace: Double {
        let m = lastMouse, near = clock - mouseAt < 0.5 && abs(m.x - pos.x) < 600 && abs(m.y - pos.y) < 300
        var sat = false; if case .habit(.sit) = pet.act { sat = true }
        let still = state == .ground && !pet.walking && (!pet.busy || sat) && pet.lift <= 0 && pet.liftV <= 0 && abs(pet.squash) <= 0.02 && !pet.particles.contains { $0.kind != .zed }
            && visit == nil && pending == nil && sprint == 0 && abs(pet.size - (pet.smallLeft > 0 ? pet.smallTo : 1)) < 0.02 && pet.float <= 0
            && !ball.out && !ball.effect.on && !chicken.out && !planeOut && !happen.on && !toys.moving && !kitchen.on && !plant.out && !doodles.busy && !play.busy
        if near || !still { return 1 / 60.0 }
        return clock - mouseAt > 1 && (napping || world.store.s.asleep) ? 1 / 15.0 : 1 / 30.0
    }
    /// Asleep behind something, with nothing that needs a smooth picture.
    var resting: Bool { napping && state == .ground && !pet.busy && pet.lift <= 0 }

    private func endVisit() { visit = nil; guest.hide(); sky.hide(); if pet.float > 0 { pet.lift = pet.float; pet.float = 0 } }
    private func runVisit(_ dt: Double) {
        guard let k = visit else { return }
        guard shown, let f = screen(at: pos)?.visibleFrame else { endVisit(); return }
        vAge += dt; let a = vAge, floor = f.minY + 16, head = CGPoint(x: pos.x, y: pos.y + world.headHeight * Self.scale * pet.size)
        let calm = able && state == .ground
        func next() { vPhase += 1; vAge = 0 }
        func offScreen() -> Bool { vPos.x < f.minX - 60 || vPos.x > f.maxX + 60 }
        /// Falls from the top and settles on the floor. True once it's down.
        func fall() -> Bool {
            if vPos.y > floor || vVel.dy > 0 { vVel.dy -= 1500 * dt; vPos.y += vVel.dy * dt; if vPos.y <= floor { vPos.y = floor; vVel.dy = abs(vVel.dy) > 200 ? -vVel.dy * 0.35 : 0; if vVel.dy > 0 { Sound.shared.play(.tap) } } }
            return vPos.y <= floor && vVel.dy == 0
        }
        func aside(_ x: Double) -> Double { x + (x > pos.x ? -34 : 34) }
        switch k {
        case .bird:
            if vPhase == 0 {
                let to = CGPoint(x: head.x, y: head.y + 12), d = hypot(to.x - vPos.x, to.y - vPos.y)
                vLeft = to.x < vPos.x; gaze = vPos; if calm { hold(1) }
                if d < 10 { next(); Sound.shared.play(.chirp); pet.squashV -= 3; react("bird", "bird", ["Don't. Move.", "There's a bird on me. Is there a bird on me?", "I'm a tree now."]) }
                else if a > 12 { vPhase = 2; vAge = 0 }
                else { vPos.x += (to.x - vPos.x) / d * min(d, 260 * dt); vPos.y += (to.y - vPos.y) / d * min(d, 260 * dt) }
                guest.draw(VisitArt.bird(a, flying: true, left: vLeft), at: vPos)
            } else if vPhase == 1 {
                vPos = CGPoint(x: head.x, y: head.y + 12); gaze = CGPoint(x: pos.x, y: pos.y + 500); if calm { hold(0.5) }
                if Int(a / 2.3) != Int((a - dt) / 2.3) { Sound.shared.play(.chirp) }
                if a > 7 || !calm { next(); Sound.shared.play(.chirp); pet.hop(40); talk(["Bye, bird!", "Come back soon!", "I'll miss you, little guy."], always: true) }
                guest.draw(VisitArt.bird(a, flying: false, left: pet.flip), at: vPos)
            } else { vPos.x += (vLeft ? -1 : 1) * 280 * dt; vPos.y += 180 * dt; gaze = vPos; guest.draw(VisitArt.bird(a, flying: true, left: vLeft), at: vPos); if a > 5 { endVisit() } }
        case .snail:
            let zoom = vPhase == 3 && a > 2.2
            vPos.x += (vLeft ? -1 : 1) * (zoom ? 600 : 16) * dt; vPos.y = floor
            guest.draw(VisitArt.snail(a, left: vLeft, zoom: zoom), at: vPos)
            switch vPhase {
            case 0: if abs(vPos.x - pos.x) < 520 || a > 10 { next(); if calm { hold(30, to: vPos.x + (vLeft ? -60 : 60)) }; react("snail", "snail", ["Oh! A snail! Hello!", "Ooh. A tiny traveller.", "Look at him GO. Well. Go-ish."]) }
            case 1: gaze = vPos; if holdGoal == nil || a > 12 { next(); pet.flip = vPos.x < pos.x; pet.start(.crouch, 6) }
            case 2: gaze = vPos; if calm { hold(0.5) }; if a > 6 { next(); pet.start(.happy, 1.5); talk(["Go, little guy! You got this!", "Take your time. I'll wait.", "We're friends now. Slow friends."], always: true) }
            default:
                gaze = vPos; if a > 2.2, a - dt <= 2.2 { Sound.shared.play(.jump); cue(1.2) { [self] in pet.start(.startle, 1); talk(["...I did NOT expect that.", "WHERE'S HE GOING SO FAST?", "Turbo snail?!"], always: true) } }
                if offScreen() || a > 40 { endVisit() }
            }
        case .coin, .cookie, .present:
            let down = fall(), art: PixelCanvas
            switch k { case .coin: art = VisitArt.coin(down ? a * 2 : a * 9); case .cookie: art = VisitArt.cookie(); default: art = VisitArt.present(open: vPhase >= 3, inside: Int(vSeed * 4), t: a) }
            guest.draw(art, at: vPos)
            switch vPhase {
            case 0: gaze = vPos; if down { next(); if !calm { endVisit(); return }; hold(14, to: aside(vPos.x))
                    react(k.rawValue, k == .coin ? "coin" : k == .cookie ? "sky cookie" : "present", k == .coin ? ["Ooh! Shiny!", "Is that... money?", "Finders keepers!"] : k == .cookie ? ["A cookie? From the SKY?", "Is it raining cookies? Please say yes."] : ["A present! For ME?", "Is it my birthday? It's my birthday."]) }
            case 1: gaze = vPos; if holdGoal == nil || a > 10 { next(); pet.flip = vPos.x < pos.x
                    switch k {
                    case .coin: let n = Int.random(in: 1...5); world.store.s.coins += n; Sound.shared.play(.coin); pet.start(.happy, 1.2); pet.burst(.spark, 8, color: 0xF2C14E); talk(["+\(n) coins! Finders keepers!", "\(n) coins! I'm rich!"], always: true); endVisit()
                    case .cookie: guest.hide(); pet.start(.eat(.toast), 1.7); Sound.shared.play(.eat); world.store.s.food = min(100, world.store.s.food + 6); talk(["Five-second rule!", "Sky cookies are the best cookies."], always: true); endVisit()
                    default: pet.start(.sniff, 1.4); Sound.shared.play(.knock) } }
            case 2: if a > 1.4 { next(); ball.effect.puff(at: CGPoint(x: vPos.x, y: vPos.y + 10)); Sound.shared.play(.gift)
                    switch Int(vSeed * 4) {
                    case 0: world.store.s.coins += 6; pet.start(.happy, 1.6); for _ in 0..<18 { pet.particles.append(Particle(kind: .crumb, x: .random(in: -30...30), y: -70, vx: .random(in: -40...40), vy: .random(in: -40...10), life: 1.4, color: JokeArt.hues.randomElement()!)) }; talk(["Confetti! And 6 COINS!", "Best present ever. 6 coins!"], always: true)
                    case 1: cue(0.25) { [self] in pet.start(.dizzy, 2); pet.hop(60); pet.squashV += 8; Sound.shared.play(.boing); talk(["...who sends a boxing glove?", "Ow. Rude present.", "I'm keeping it anyway."], always: true) }
                    case 2: pet.start(.happy, 1.6); talk(["A sock. One sock. I love it.", "It's a sock! Where's the other one?"], always: true)
                    default: pet.start(.eat(.pudding), 1.7); Sound.shared.play(.eat); world.store.s.food = min(100, world.store.s.food + 10); talk(["Cake! A whole cake! Ok, a small cake.", "Present cake! Nom."], always: true)
                    } }
            default:
                let extra: PixelCanvas? = Int(vSeed * 4) == 2 ? VisitArt.sock() : Int(vSeed * 4) == 3 && a < 0.9 ? VisitArt.cake() : nil
                if let extra { let c = PixelCanvas(40, 40); c.blit(art, 0, 0); c.blit(extra, 0, -12); guest.draw(c, at: vPos) }
                if a > 2.2 { ball.effect.puff(at: vPos); endVisit() }
            }
        case .ufo:
            let beam = vPhase == 1 ? min(1, a * 3) : vPhase == 2 ? max(0, 1 - a * 4) : 0
            switch vPhase {
            case 0: let to = CGPoint(x: pos.x, y: pos.y + 130), d = hypot(to.x - vPos.x, to.y - vPos.y); gaze = CGPoint(x: vPos.x, y: vPos.y + 90); if calm { hold(1) }
                if d < 6 { next(); Sound.shared.play(.tone(4)); pet.start(.startle, 1); talk(["Hey! HEY!", "Put me DOWN!", "I'm too cute to abduct!"], always: true) } else if a > 10 { vPhase = 2; vAge = 0 } else { vPos.x += (to.x - vPos.x) / d * min(d, 330 * dt); vPos.y += (to.y - vPos.y) / d * min(d, 330 * dt) }
            case 1: vPos.x = pos.x; if calm { hold(0.5); pet.float = min(44, a * 18); if Double.random(in: 0...1) < dt * 6 { pet.particles.append(Particle(kind: .spark, x: .random(in: -16...16), y: -4, vx: 0, vy: -40, life: 0.8, color: 0xC8FF9A)) } } else { next() }
                if a > 3.4 { next(); pet.lift = pet.float; pet.liftV = 0; pet.float = 0; cue(0.7) { [self] in pet.start(.dizzy, 2); react("ufo", "flying saucer", ["They put me back. Rude.", "I've seen things.", "Rejected by aliens. Again."]) } }
            default: vPos.y += 300 * dt; vPos.x += (vLeft ? -1 : 1) * 120 * dt; if a > 2.4 { endVisit(); return }
            }
            sky.draw(VisitArt.ufo(a, beam: beam), at: vPos)
        case .ghost:
            let fade = vPhase == 3 ? max(0, 1 - a / 2) : min(0.85, a * 0.8)
            switch vPhase {
            case 0: let to = pos.x + (vLeft ? 70 : -70); vPos.x += (to - vPos.x) * min(1, dt * 0.9); vPos.y = pos.y + 50 + sin(a * 2) * 8; gaze = vPos; if calm { hold(1) }; if abs(to - vPos.x) < 6 || a > 8 { next(); Sound.shared.play(.eek); pet.start(.startle, 1); pet.hop(80); react("ghost", "ghost", ["AAAH! A GHOST!", "I'm not scared. YOU'RE scared.", "EEEK!"]) }
            case 1: if calm { hold(0.5); if a > 0.8, a - dt <= 0.8 { pet.start(.crouch, 2.6) } }; if a > 3.2 { next(); talk(["...oh. Hi?", "Is it... waving?", "Friendly ghost. Phew."], always: true) }
            case 2: gaze = vPos; if calm { hold(0.5) }; if a > 2.5 { next() }
            default: vPos.y += 40 * dt; if a > 2 { endVisit(); return }
            }
            guest.draw(VisitArt.ghost(a, boo: vPhase == 1, wave: vPhase == 2, alpha: fade), at: vPos)
        case .fly:
            let to = CGPoint(x: head.x + sin(a * 3.1) * 46 + sin(a * 11) * 6, y: head.y - 10 + cos(a * 2.3) * 30 + cos(a * 13) * 5)
            if vPhase == 0 { vPos.x += (to.x - vPos.x) * min(1, dt * 5); vPos.y += (to.y - vPos.y) * min(1, dt * 5); gaze = vPos; if calm { hold(1) }
                if a > 1.5, a - dt <= 1.5 { react("fly", "fly", ["Bzz. BZZ. Go away!", "Shoo! Shoo!", "It's in my EAR."]) }
                if Int(a / 1.7) != Int((a - dt) / 1.7), a > 2 { pet.squashV += 4; pet.flip = vPos.x < pos.x; Sound.shared.play(.tap) }
                if a > 8 { next(); pet.hop(60); Sound.shared.play(.click); cue(0.5) { [self] in talk(["Missed. Next time, fly. NEXT TIME.", "...it's gone. I win. Probably.", "I'll get you next time!"], always: true) } }
            } else { vPos.x += 400 * dt; vPos.y += 300 * dt; if a > 1.2 { endVisit(); return } }
            guest.draw(VisitArt.fly(a), at: vPos)
        case .star:
            if vPhase == 0 { vPos.x += vVel.dx * dt; vPos.y += vVel.dy * dt; gaze = vPos; if calm { hold(1) }; sky.draw(VisitArt.star(a, left: vLeft), at: vPos)
                if a > 1.5 { next(); sky.hide(); if calm { pet.start(.happy, 2.4); react("star", "shooting star", ["Make a wish! Quick!", "A shooting star! Wish wish wish!"]); hold(3) } }
            } else if a > 2.6 { endVisit(); if calm { talk(["I wished for snacks.", "I wished for you to have a good day. Oops. Now it won't come true.", "It's a secret wish. Ok fine, it was snacks."], always: true) } }
        case .frog:
            let hopT = (a + vSeed).truncatingRemainder(dividingBy: 1.1), up = hopT < 0.5
            if up { vPos.x += (vLeft ? -1 : 1) * 150 * dt; vPos.y = floor + sin(hopT / 0.5 * .pi) * 34 } else { vPos.y = floor }
            if hopT < dt { Sound.shared.play(.parp(1)); if vPhase == 1, calm, abs(vPos.x - pos.x) < 260 { pet.hop(70); Sound.shared.play(.jump) } }
            if vPhase == 0, abs(vPos.x - pos.x) < 300 { next(); if calm { hold(5) }; react("frog", "frog", ["Ribbit! Did I do it right?", "Hop! Hop! HOP!", "We're hopping buddies now."]) }
            gaze = vPos; guest.draw(VisitArt.frog(a, hopping: up, left: vLeft), at: vPos); if offScreen(), a > 1 || vPhase > 0 { endVisit() }
        case .tumbleweed:
            vPos.x += (vLeft ? -1 : 1) * 190 * dt; vPos.y = floor - 4 + abs(sin(a * 4)) * 14; gaze = vPos
            if vPhase == 0, abs(vPos.x - pos.x) < 120 { next(); if calm { hold(4); cue(2) { [self] in react("tumbleweed", "tumbleweed", ["...", "Awkward.", "Is it just me, or did it get quiet?"]) } } }
            guest.draw(VisitArt.tumbleweed(a * (vLeft ? -6 : 6)), at: vPos); if offScreen(), vPhase > 0 || a > 14 { endVisit() }
        case .letter:
            if vPhase == 0 { let to = CGPoint(x: pos.x + (vLeft ? 30 : -30), y: pos.y + 14), d = hypot(to.x - vPos.x, to.y - vPos.y); gaze = vPos; if calm { hold(1) }
                if d < 10 || a > 10 { next(); guest.hide(); Sound.shared.play(.click); if calm { pet.start(.sniff, 3); hold(4.5); talk(["Mail! For me!", "A letter! Who writes letters?"], always: true) } }
                else { vPos.x += (to.x - vPos.x) / d * min(d, 240 * dt); vPos.y += (to.y - vPos.y) / d * min(d, 240 * dt); guest.draw(JokeArt.plane(max(-0.5, min(0.5, atan2(to.y - vPos.y, abs(to.x - vPos.x)) * -1)), left: vLeft), at: vPos) }
            } else if a > 2.8 { endVisit(); _ = world.store.recall("letter", "letter"); if calm { talk([letter()], always: true); pet.start(.happy, 1.6) } }
        case .snow:
            if a < 15, Double.random(in: 0...1) < dt * 14 { pet.particles.append(Particle(kind: .flake, x: .random(in: -58...58), y: -110, vx: .random(in: 0...6), vy: .random(in: 22...40), life: 4)) }
            gaze = CGPoint(x: pos.x, y: pos.y + 400); if calm { hold(0.5) }
            if a > 5, a - dt <= 5 { pet.start(.happy, 1.4); talk(["Got one! On my tongue!", "Tastes like... cold."], always: true) }
            if a > 17 { endVisit(); talk(["Brrr. Beautiful though.", "Can we keep the snow?"], always: true) }
        }
    }
    /// What the letter says. Some of them are from old friends.
    private func letter() -> String {
        let m = world.store.s.life.memories
        var l = ["\"Dear Glim, you're doing great. Love, a secret fan.\"", "\"Dear Glim, please stop counting my icons. From, the Desktop.\"", "It just says \"hi\". I love it.", "\"You have been chosen... to be cute.\" Ok."]
        if m["chicken"] != nil { l.append("\"Sorry about the pecking. From, Chicken.\"") }
        if m["bomb"] != nil { l.append("\"We regret to inform you the ball was a bomb. -The Ball Factory\"") }
        if m["ufo"] != nil { l.append("\"Dear Earthling. You were too cute to keep. -Them\"") }
        if m["snail"] != nil { l.append("\"Made it home! Fast! -Snail\"") }
        if m["ghost"] != nil { l.append("\"Boo. (That means hi.) -Ghost\"") }
        return l.randomElement()!
    }
    private func magicTrick() {
        talk(["Behold! A magic trick!", "Watch closely...", "Nothing up my sleeves. I don't have sleeves."], always: true); hold(4); pet.start(.crouch, 1.2)
        cue(1.2) { [self] in ball.effect.puff(at: CGPoint(x: pos.x, y: pos.y + 40)); Sound.shared.play(.pop); vanished = true }
        cue(2.5) { [self] in
            guard let f = screen(at: pos)?.visibleFrame else { vanished = false; return }
            let lo = ledge.map { $0.rect.minX + 40 } ?? f.minX + 60, hi = ledge.map { $0.rect.maxX - 40 } ?? f.maxX - 60
            if hi > lo { pos.x = .random(in: lo...hi) }
            ball.effect.puff(at: CGPoint(x: pos.x, y: pos.y + 40)); vanished = false; pet.burst(.spark, 12); Sound.shared.play(.done)
            switch Self.twisty ? 0 : Int.random(in: 0..<5) {
            case 0: pet.tint = JokeArt.hues.randomElement()!; pet.tintLeft = 8; talk(["TA-DA! ...why am I this colour?", "Ta-da! Something went slightly wrong."], always: true)
            case 1: pet.smallTo = 0.5; pet.smallLeft = 6; wasSmall = true; talk(["Ta-da! ...tiny-da.", "TA-DA! Oh no. Oh no, I'm small."], always: true)
            default: pet.start(.happy, 1.6); talk(["TA-DA!", "Did you miss me?", "And THAT is magic."], always: true)
            }
        }
    }
    private func tellJoke() {
        let jokes: [(String, String)] = [
            ("Why did the ball stay home?", "It was feeling a bit deflated."), ("What do you call a sleepy lantern?", "Dim. ...Hey!"), ("Why don't eggs tell secrets?", "They might crack up."),
            ("What's a cat's favourite button?", "PAWS."), ("Why did the cursor go to school?", "It felt a bit pointless."), ("What did one window say to the other?", "Don't close on me."),
            ("Why was the bomb so popular?", "It was a total blast."), ("How do snails settle arguments?", "They slug it out."), ("What do ghosts have for dessert?", "I scream."),
            ("Why did the scarf get promoted?", "It was always wrapping things up."), ("What music does a bowling ball like?", "Rock and roll."), ("Why can't you trust a magnet?", "It's always pulling something."),
            ("Why did the frog take the bus?", "His car got toad."), ("What do you call a fly with no wings?", "A walk."), ("Why did the flying saucer skip lunch?", "It was already full of space."),
            ("What's my favourite letter?", ":3  ...that's not a letter. Don't care."), ("Why did the cookie go to the doctor?", "It felt crummy."), ("What's a snowman's favourite snack?", "Ice Krispies."),
        ]
        var left = jokes.indices.filter { !told.contains($0) }; if left.isEmpty { told = []; left = Array(jokes.indices) }
        let i = left.randomElement()!; told.append(i); let (q, a) = jokes[i]
        hold(5.5); world.say(q, 3); pet.start(.happy, 0.6)
        cue(3.1) { [self] in world.say(a, 3); pet.start(.giggle, 2); Sound.shared.play(.chirp) }
    }

    /// Lines for when paint, shrinking and ice wear off.
    private func oddities() {
        if wasSmall, pet.smallLeft <= 0 { wasSmall = false; Sound.shared.play(.boing); pet.squashV += 6; talk(["I'm BACK! Full size!", "Did you miss me?", "Ah. Much roomier."], always: true) }
        if case .shiver = pet.act, pet.once(1) { talk(["B-b-brrr!", "Who keeps ICE in a ball?"], always: true) }
    }

    private func boom(_ p: CGPoint, _ grounded: Bool) {
        if Self.trace { print("BOOM at \(Int(p.x)),\(Int(p.y)) glim=\(Int(pos.x)),\(Int(pos.y)) \(state) kicks=\(bombKicks)") }
        world.ballOut = false
        let s = world.store.s; guard shown, s.form != .egg, !s.dim, world.store.focusEnd == nil, state != .tunnel else { return }
        let gap = pos.x - p.x, far = hypot(gap, pos.y + 40 - p.y)
        if s.asleep { world.store.wake() }
        world.store.unlock("boom")
        if let l = world.store.recall("bomb", "bomb", chance: 0.8) { cue(3.2) { [self] in talk([l], always: true) } }
        guard far < 270 else { if state == .ground { goal = nil; pet.start(.startle, 1.2); pet.hop(90) }; talk(["WHAT was that?!", "I didn't do it!", "My ball!"], always: true); return }
        pet.soot = 14; pet.tall = world.headHeight
        if state == .held { pet.start(.singed, 3.7); return }
        // Up, over, and very surprised.
        let was = pet.stance, k = abs(gap) < 8 ? (Bool.random() ? 1.0 : -1) : gap < 0 ? -1.0 : 1, power = 1 - far / 270 * 0.5
        if was == .roof { pos.y -= world.headHeight * Self.scale + 10 } else if was == .rightWall || was == .leftWall { pos.x -= side * 40 }
        free(); state = .air; ledge = nil; goal = nil; toasted = true; pet.walking = false; pet.flip = k < 0; pet.lift = 0; pet.liftV = 0
        vel = CGVector(dx: k * .random(in: 520...1050) * power, dy: .random(in: 1150...1500) * power); pet.start(.blasted, 6)
        talk(["AAAAAAAA!", "WHEEEEEE!", "NOT A BALL!"], always: true)
    }
    /// Standing there, smoking slightly.
    private func singed() {
        guard case .singed = pet.act else { return }
        if pet.actAge > 0.9, pet.once(1) { pet.particles.append(Particle(kind: .smoke, x: pet.flip ? -7 : 7, y: -world.headHeight * 0.45, vx: pet.flip ? -22 : 22, vy: -8, life: 1.2, color: 0x7A7690)); pet.squashV += 4; talk(["...", "*cough*"], always: true) }
        if pet.actAge > 3.2, pet.once(2) { pet.dust(); Sound.shared.play(.wash); talk(["That was NOT a ball.", "AGAIN! AGAIN!", "I regret nothing.", "My eyebrows!", "Who keeps BOMBS in there?", "It had such a nice smile."], always: true) }
    }

    private func stand(_ dt: Double, _ mood: Mood) {
        if let l = ledge {
            guard let i = ledges.firstIndex(where: { $0.id == l.id }) else { drop(); return }
            pos.x += ledges[i].rect.minX - l.rect.minX; pos.y = ledges[i].rect.maxY; ledge = ledges[i]
            if !standable(i, x: pos.x) { drop(); return }
        } else {
            let g = screen(at: CGPoint(x: pos.x, y: pos.y + 4))?.visibleFrame.minY ?? 0
            if pos.y > g + 2 { drop(); return }; pos.y = g
        }
        let s = world.store.s
        if s.form == .egg || [.asleep, .dim].contains(mood) || world.store.focusEnd != nil { pet.walking = false; goal = nil; return }
        if let c = pending { if advance(c, dt, mood) { return } }
        if pet.ice > 0 {
            pet.walking = false; goal = nil
            if skate != 0, let f = screen(at: pos)?.visibleFrame { pos.x += skate * dt; skate *= pow(0.6, dt); if pos.x < f.minX + 30 || pos.x > f.maxX - 30 { skate = -skate * 0.8; pos.x = max(f.minX + 30, min(f.maxX - 30, pos.x)); Sound.shared.play(.tap) } }
            return
        }
        skate = 0
        if busyWithOddity(dt) { return }
        if clock < holdUntil { if let x = holdGoal { if stroll(to: x, 130, dt) { holdGoal = nil } } else { pet.walking = false; goal = nil }; return }
        holdGoal = nil
        if pet.busy { pet.walking = false; return }
        if let h = pendingHabit { // asked to do something that needs an edge to sit on
            if ledge != nil { pendingHabit = nil; begin(h); return }
            if clock > restUntil { restUntil = clock + 1.5; pendingAge += 1.5; if !leap() || pendingAge > 9 { pendingHabit = nil; world.say("I need a window to sit on.") }; return }
        }
        if chicken.hunting { flee(dt); return }
        if let x = runUp { if ball.kind != .bowling { runUp = nil } else { if stroll(to: x, 110, dt) { runUp = nil; pet.flip = ball.pos.x < pos.x; pet.start(.crouch, 0.9); talk(["CHAAARGE!"], always: true); restUntil = 0 }; return } }
        // Nothing beats a ball.
        if let left = ball.fuse, left < 1.3, worried || abs(ball.pos.x - pos.x) < 110 { // oh no
            goal = nil; pet.walking = false; pet.flip = ball.pos.x < pos.x
            if !worried { worried = true; pet.start(.startle, 1.4); talk(["...oh.", "Wait a second.", "Uh oh."], always: true) }; return
        }
        let chasing = ball.catchable && clock > restUntil && (mood != .tired || ball.kind != .ball) && mood != .sick
        if chasing {
            let gap = ball.pos.x - pos.x
            if abs(gap) < 36, ball.pos.y - pos.y < 62 { meet(gap); return }
            goal = ball.pos.x; thinkIn = 1.5
        }
        if ball.kind != .ball, ball.catchable { thinkIn = max(thinkIn, 2) } // far too interesting to leave
        thinkIn -= dt
        if thinkIn <= 0 { think() }
        guard let g = goal else { pet.walking = false; return }
        let d = g - pos.x, v = sprint > 0 || chasing && charge ? 430.0 : chasing && ball.kind != .ball ? 255.0 : mood == .tired || mood == .sick ? 32.0 : chasing ? 190.0 : s.form == .ember ? 95 : 64
        if abs(d) < (sprint > 0 ? 18 : 3) {
            goal = nil; pet.walking = false
            if sprint > 0 { sprint -= 1; pet.squashV += 4; if sprint > 0, let f = screen(at: pos)?.visibleFrame { goal = max(f.minX + 50, min(f.maxX - 50, pos.x + (pet.flip ? 1 : -1) * .random(in: 260...620))) } else { pet.start(.happy, 1.4); talk(["Phew!", "Had to get that out."]) } }
            return
        }
        if sprint > 0, Double.random(in: 0...1) < dt * 22 { pet.particles.append(Particle(kind: .crumb, x: d < 0 ? 12 : -12, y: -2, vx: d < 0 ? 24 : -24, vy: -26, life: 0.4, color: 0xE9DFC8)) }
        pet.walking = true; pet.flip = d < 0; pos.x += (d < 0 ? -1 : 1) * v * dt
    }
    private func drop() { state = .air; vel = CGVector(dx: pet.walking ? (pet.flip ? -60 : 60) : 0, dy: 0); ledge = nil; pet.walking = false; if case .habit = pet.act { pet.start(.startle, 0.6) } }

    private func think() {
        thinkIn = switch energy { case .chill: .random(in: 30...80); case .playful: .random(in: 6...16); case .wild: .random(in: 1.5...4.5) }
        guard let f = screen(at: pos)?.visibleFrame else { return }
        if vibing, Double.random(in: 0...1) < 0.85 { return } // he'd rather stay and dance
        let mood = world.store.mood, weak = mood == .tired || mood == .sick, roll = Self.jumpy ? 0.95 : Double.random(in: 0...1)
        if energy == .chill, !Self.jumpy { // mostly he just sits with you
            if roll < 0.4, let h = quiet(mood) { begin(h) }
            else if roll < 0.6 { goal = max(f.minX + 40, min(f.maxX - 40, pos.x + .random(in: -110...110))) }
            return
        }
        if !Self.jumpy, !weak, clock > nextCaper {
            nextCaper = clock + (energy == .wild ? .random(in: 28...60) : .random(in: 300...600))
            var options: [Caper] = [.climb, .balloon, .tunnel, .peek, .zoomies, .plane, .parade, .magic, .moonwalk, .joke, .statue]
            if energy == .wild, clock > nextPounce, abs(NSEvent.mouseLocation.x - pos.x) < 420 { options += [.pounce, .pounce] }
            if let c = options.filter({ !recent.contains($0.rawValue) }).randomElement() { ask(c); return }
        }
        if roll < 0.05, !weak, let k = Trick.allCases.filter(world.store.knows).randomElement() { pet.start(.trick(k, true), k.length); goal = nil }
        else if roll < 0.5 { goal = nil; if let h = fancy(mood) { begin(h) } }
        else if roll < 0.78 { goal = max(f.minX + 40, min(f.maxX - 40, pos.x + .random(in: -320...320))) }
        else if roll < 0.83 { goal = max(f.minX + 40, min(f.maxX - 40, NSEvent.mouseLocation.x)) }
        else if roll < 0.86 { pet.hop(); goal = nil }
        else { _ = leap() }
    }
    @discardableResult private func leap() -> Bool {
        scan()
        let spots = ledges.indices.compactMap { i -> CGPoint? in
            let r = ledges[i].rect, x = max(r.minX + 20, min(r.maxX - 20, pos.x + .random(in: -260...260)))
            guard r.maxY > pos.y + 30, r.maxY - pos.y < 620, abs(x - pos.x) < 420, standable(i, x: x) else { return nil }
            return CGPoint(x: x, y: r.maxY)
        }
        guard let to = spots.randomElement() else { return false }
        jump(to: to); return true
    }
    private func jump(to: CGPoint) {
        let rise = to.y - pos.y + 40, up = (2 * gravity * rise).squareRoot(), time = up / gravity + (80 / gravity).squareRoot()
        vel = CGVector(dx: (to.x - pos.x) / time, dy: up); pet.flip = vel.dx < 0; pet.squashV -= 6
        state = .air; ledge = nil; goal = nil; Sound.shared.play(.jump)
    }

    // MARK: Hobbies

    private func quiet(_ mood: Mood) -> Habit? {
        var pool: [Habit] = switch mood { case .hungry: [.bowl, .stretch]; case .sick, .tired: [.nap, .tea, .yawn, .loaf]; default: [.book, .tea, .nap, .stretch, .hiccups, .loaf, .yawn, .blep, .daydream] }
        if ledge != nil { pool += [.sit, .sit] }
        return pool.filter { !recent.suffix(2).contains($0.rawValue) }.randomElement()
    }
    /// What he feels like doing depends on the hour, the season, where he's sitting and how he is.
    private func fancy(_ mood: Mood) -> Habit? {
        let d = Calendar.current.dateComponents([.hour, .month], from: Date()), night = d.hour! >= 19 || d.hour! < 6, winter = [11, 12, 1, 2].contains(d.month!)
        var pool: [Habit]
        switch mood {
        case .hungry: pool = [.bowl, .bowl, .sign, .scratch]
        case .tired: pool = [.nap, .nap, .stretch, .tea, .yawn, .yawn, .loaf]
        case .sick: pool = [.nap, .sneeze, .sneeze, .tea]
        default:
            pool = [.book, .paint, .bubbles, .tea, .ukulele, .raincloud, .box, .laptop, .juggle, .yoyo, .flower, .sign, .stretch, .sneeze, .scratch, .nap, .hiccups]
            pool += [.wave, .yawn, .loaf, .chase, .peekaboo, .blep, .daydream, .mirror, .squish]
            pool += night ? [.telescope, .telescope, .campfire, .campfire] : [.kite, .kite, .butterfly, .butterfly]
            if winter { pool += [.snowman, .snowman] }
            pool += Surroundings.favourites // whatever suits the weather outside
            if mood == .grubby { pool += [.scratch, .scratch, .scratch] }
        }
        if ![.hungry, .tired, .sick].contains(mood) { switch world.store.feeling { case .bouncy: pool += [.kite, .juggle, .yoyo, .chase, .wave]; case .cuddly: pool += [.flower, .sign, .sign, .squish, .wave, .loaf]; case .cheeky: pool += [.box, .box, .juggle, .peekaboo, .blep]; case .dreamy: pool += [.telescope, .book, .paint, .daydream, .daydream]; case .smug: pool += [.sign, .ukulele, .mirror, .mirror]; case .curious: pool += [.butterfly, .book]; case .pouty, .grumpy: pool += [.raincloud, .box]; case .calm: pool += [.tea, .loaf] } }
        if ledge != nil, mood != .sick { pool = pool.filter { ![.campfire, .snowman, .flower, .kite].contains($0) } + Array(repeating: .sit, count: 4) + Array(repeating: .fishing, count: 4) }
        return pool.filter { !recent.contains($0.rawValue) }.randomElement() ?? pool.randomElement()
    }
    private func begin(_ h: Habit) {
        remember(h.rawValue); goal = nil; pet.walking = false
        if let f = screen(at: pos)?.visibleFrame { if pos.x > f.maxX - 110 { pet.flip = true } else if pos.x < f.minX + 110 { pet.flip = false } } // keep props on the screen
        pet.start(.habit(h), h.length); if let l = h.line { talk([l]) }
    }
    private func remember(_ k: String) { recent.append(k); if recent.count > 7 { recent.removeFirst() } }
    private func talk(_ lines: [String], always: Bool = false) { if world.store.s.chatter, always || clock < askedUntil || energy != .chill && Double.random(in: 0...1) < 0.4, let l = Brain.fresh(lines) { world.say(l, 2.6) } }

    var able: Bool { let s = world.store.s; return shown && !napping && s.form != .egg && !s.dim && !s.asleep && world.store.focusEnd == nil }
    /// From the menu: do this now, wherever you are.
    func ask(_ h: Habit) { guard able else { return }; settle(); askedUntil = clock + 12; pendingAge = 0; if h.needsLedge, ledge == nil { pendingHabit = h; restUntil = 0 } else if state == .ground { begin(h) } else { queued = h } }
    func ask(_ c: Caper) { guard able else { return }; settle(); askedUntil = clock + 30; remember(c.rawValue); pending = c; pendingAge = 0; phase = 0; target = 0 }
    private var queued: Habit? { didSet { if let q = queued { queued = nil; DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in guard let self, self.able, self.state == .ground else { return }; self.begin(q) } } } }
    private func settle() { pendingHabit = nil; pending = nil; sprint = 0; goal = nil; if pet.busy { pet.start(.idle, 0) }; switch state { case .wall, .roof: letGo(); case .balloon: pop(); case .tunnel, .peek, .cling: free(); state = .air; if let f = screen(at: pos)?.visibleFrame { pos.x = max(f.minX + 60, min(f.maxX - 60, pos.x)) }; default: break } }

    // MARK: Capers

    /// Back to normal: no props, right way up.
    private func free() { if poseLeft > 0 { endPose() }; pet.held = nil; pet.singing = 0; paradeLeft = 0; magnetLeft = 0; moonLeft = 0; cues.removeAll(); holdUntil = 0; holdGoal = nil; vanished = false; pet.statue = 0; pet.float = 0; pet.gum = 0; pet.stance = .up; pet.gear = nil; pet.sink = 0; pet.mound = false; pet.bat = false; pending = nil; pendingHabit = nil; glide = false; pouncing = false; through = false; slide = false; sprint = 0; vel = .zero }
    /// The nearest side of this screen with nothing beyond it, as -1 or 1.
    private func outside(_ s: NSScreen, _ sides: [Double], whole: Bool) -> Double? {
        sides.first { k in
            let v = k < 0 ? s.visibleFrame.minX : s.visibleFrame.maxX, e = k < 0 ? s.frame.minX : s.frame.maxX
            if whole, abs(v - e) > 1 { return false } // the Dock lives there
            return !NSScreen.screens.contains { $0 != s && $0.frame.insetBy(dx: -2, dy: 0).contains(CGPoint(x: e + k * 2, y: pos.y + 20)) }
        }
    }
    private func edge(_ s: NSScreen) -> Double { side < 0 ? s.visibleFrame.minX : s.visibleFrame.maxX }
    private func stroll(to x: Double, _ speed: Double, _ dt: Double) -> Bool {
        let d = x - pos.x; if abs(d) < max(3, speed * dt) { pos.x = x; pet.walking = false; return true }
        pet.walking = true; pet.flip = d < 0; pos.x += (d < 0 ? -1 : 1) * speed * dt; return false
    }
    /// Moves a caper along while he's still on his feet. Returns false if it was called off.
    private func advance(_ c: Caper, _ dt: Double, _ mood: Mood) -> Bool {
        pendingAge += dt
        var crouching = false; if case .crouch = pet.act { crouching = true }
        guard pendingAge < 25, !pet.busy || crouching, let s = screen(at: pos) else { pending = nil; return false }
        if ledge != nil, c == .climb || c == .peek || c == .tunnel || c == .parade { // off the window first
            through = true; ledge = nil; state = .air; vel = CGVector(dx: .random(in: -160...160), dy: 420); Sound.shared.play(.jump); return true
        }
        switch c {
        case .climb, .peek:
            if target == 0 { let near = pos.x < s.frame.midX ? -1.0 : 1; guard let k = outside(s, [near, -near], whole: c == .peek) else { pending = nil; return false }; side = k; target = 1 }
            if stroll(to: edge(s) - side * 30, 150, dt) {
                pending = nil; age = 0; phase = 0; goal = nil
                if c == .climb { state = .wall; pos = CGPoint(x: edge(s), y: pos.y + 44); pet.stance = side > 0 ? .rightWall : .leftWall; slide = false; pause = 0; let h = s.visibleFrame.height; target = Double.random(in: 0...1) < 0.65 ? .infinity : s.visibleFrame.minY + h * .random(in: 0.3...0.8); pet.squashV += 4 }
                else { state = .peek; rounds = Int.random(in: 1...2) }
            }
        case .balloon: pending = nil; state = .balloon; age = 0; ledge = nil; pet.gear = .balloon; drift = .random(in: -32...32); pet.squashV -= 5; talk(["Up, up, up!", "Bye, floor!"])
        case .tunnel: pending = nil; state = .tunnel; age = 0; phase = 0; pet.walking = false; target = max(s.visibleFrame.minX + 90, min(s.visibleFrame.maxX - 90, pos.x + (pos.x < s.frame.midX ? 1 : -1) * .random(in: 260...760)))
        case .plane: pending = nil; planeLeft = 2; planeOut = false; talk(["Watch this. Folding...", "Prepare for takeoff!"])
        case .parade: pending = nil; paradeLeft = 10; pet.gear = .flag; paradeDir = pos.x < s.frame.midX ? 1 : -1; drumIn = 0; talk(["PARADE! Everybody line up!", "A parade! For me!"])
        case .magic: pending = nil; magicTrick()
        case .pose: pending = nil; strikePose()
        case .moonwalk: pending = nil; moonLeft = 5; moonDir = pos.x < s.frame.midX ? 1 : -1; talk(["Check THIS out.", "Watch my feet."])
        case .joke: pending = nil; tellJoke()
        case .statue: pending = nil; pet.statue = 7; holdUntil = clock + 8.5; Sound.shared.play(.click); talk(["I'm a statue now. Don't look.", "Statue mode. Shh."], always: true)
            cue(7.1) { [self] in pet.start(.giggle, 1.6); talk(["I blinked! Did you see?", "Pfft- hahaha! I can't do it!", "Seven whole seconds. A record."], always: true) }
        case .zoomies: pending = nil; sprint = Int.random(in: 4...7); goal = max(s.visibleFrame.minX + 50, min(s.visibleFrame.maxX - 50, pos.x + (Bool.random() ? 1 : -1) * 420)); talk(["ZOOM!", "Can't stop!"])
        case .pounce:
            let m = NSEvent.mouseLocation; pet.flip = m.x < pos.x; pet.walking = false
            if !crouching { pet.start(.crouch, 1.4) }
            pet.squash += sin(clock * 34) * 0.02
            if pendingAge > 1.1 {
                pending = nil; pet.start(.idle, 0); nextPounce = clock + .random(in: 150...300)
                let rise = max(50, min(1100, m.y - pos.y - world.headHeight * 1.5)), up = (2 * gravity * rise).squareRoot()
                vel = CGVector(dx: max(-1500, min(1500, (m.x - pos.x) / (up / gravity))), dy: up); state = .air; ledge = nil; pouncing = true; pet.squashV -= 8; Sound.shared.play(.jump)
            }
        }
        return true
    }

    private func wall(_ dt: Double, _ mood: Mood) {
        guard let s = screen(at: CGPoint(x: pos.x - side * 10, y: pos.y)), able, !upset else { letGo(); return }
        let f = s.visibleFrame; pos.x = edge(s); pet.flip = side < 0
        if slide { pet.walking = false; pos.y -= 55 * dt; if age > 1.7 || pos.y < f.minY + 50 { letGo() }; return }
        if pause > 0 { pause -= dt; pet.walking = false; if pause <= 0, pos.y >= target - 2 { letGo() }; return }
        if pet.busy { pet.walking = false; return }
        pet.walking = true; pos.y += 74 * dt
        if pos.y >= target { pause = .random(in: 2...4.5); talk(["I can see everything.", "Don't look down."]) }
        else if Double.random(in: 0...1) < dt * 0.14 { pause = .random(in: 0.6...1.6) }
        if pos.y > f.maxY - 46 { state = .roof; age = 0; phase = 0; pos = CGPoint(x: edge(s) - side * 46, y: f.maxY); pet.stance = .roof; target = max(f.minX + 60, min(f.maxX - 60, pos.x - side * .random(in: 160...f.width * 0.6))); pet.squashV += 4 }
    }
    private func roof(_ dt: Double, _ mood: Mood) {
        let awake = !world.store.s.asleep
        guard let s = screen(at: CGPoint(x: pos.x, y: pos.y - 20)), world.store.focusEnd == nil, !world.store.s.dim, !upset else { letGo(); return }
        pos.y = s.visibleFrame.maxY
        if phase == 0 {
            if pet.busy { pet.walking = false; return }
            let d = target - pos.x; pet.walking = true; pet.flip = d > 0; pos.x += (d < 0 ? -1 : 1) * 56 * dt
            if abs(d) < 3 { phase = 1; age = 0; pause = .random(in: 6...12); pet.walking = false; pet.bat = Bool.random(); talk(["Everything's upside down. Except me."]) }
        } else if age > pause, awake { letGo() }
    }
    /// Something that needs him the right way up, like dinner or a bath.
    private var upset: Bool { switch pet.act { case .eat, .wash, .evolve, .trick, .habit, .giggle: true; default: false } }
    private func letGo() {
        let was = pet.stance, roof = world.headHeight * Self.scale, k = side
        free(); state = .air; ledge = nil; pet.walking = false; pet.squashV += 4
        if was == .roof { pos.y -= roof + 10 } else { pos.x -= k * 40; vel = CGVector(dx: -k * 240, dy: 240) }
        glide = pos.y - (screen(at: pos)?.visibleFrame.minY ?? 0) > 380 && Double.random(in: 0...1) < 0.7
    }
    /// Thrown hard at the side of the screen, he sticks, then slowly slides.
    private func stick(_ k: Double) -> Bool {
        guard able, let s = screen(at: pos), pos.y > s.visibleFrame.minY + 120, pos.y < s.visibleFrame.maxY - 60 else { return false }
        free(); side = k; state = .wall; slide = true; age = 0; pos.x = edge(s); pet.stance = k > 0 ? .rightWall : .leftWall; pet.start(.splat, 1.7); pet.squashV += 9; Sound.shared.play(.boing); talk(["Ow. Again!", "Splat."], always: true); return true
    }

    private func ride(_ dt: Double, _ mood: Mood) {
        guard let f = screen(at: pos)?.visibleFrame else { pop(); return }
        pet.walking = false
        pos.y += 62 * min(1, age) * dt; pos.x = max(f.minX + 60, min(f.maxX - 60, pos.x + (drift + cos(clock * 0.9) * 24) * dt)); pet.flip = drift < 0
        if pos.y > f.maxY - 240 || age > 14 || !able || upset { pop() }
    }
    private func pop() {
        free(); state = .air; pet.burst(.crumb, 9, color: 0xE5483A, y: -world.headHeight - 22); pet.start(.startle, 0.7); Sound.shared.play(.tap)
        glide = pos.y - (screen(at: pos)?.visibleFrame.minY ?? 0) > 260; talk(["Pop!", "Uh oh."])
    }

    private func dig(_ dt: Double) {
        let deep = world.headHeight + 24
        func dirt(_ n: Int, _ up: Double) { for _ in 0..<n { pet.particles.append(Particle(kind: .crumb, x: .random(in: -12...12), y: -3, vx: .random(in: -34...34), vy: -.random(in: up * 0.5...up), life: 0.7, color: Bool.random() ? 0x7A5638 : 0x946B47)) } }
        guard able else { free(); state = .air; return }
        if phase == 0 {
            pet.mound = true; pet.sink = max(0.01, age / 1.5 * deep); if Int(age * 12) != Int((age - dt) * 12) { dirt(1, 60) }
            if age > 1.5 { phase = 1; pet.sink = 999 }
        } else {
            let d = target - pos.x; pos.x += (d < 0 ? -1 : 1) * min(abs(d), 250 * dt); if Int(clock * 8) != Int((clock - dt) * 8) { dirt(1, 34) }
            if abs(d) < 3 {
                free(); state = .air; vel = CGVector(dx: 0, dy: 620); dirt(12, 90); Sound.shared.play(.jump)
                if clock > nextCoin { nextCoin = clock + 600; world.store.s.coins += 2; pet.burst(.spark, 8); Sound.shared.play(.coin); world.say("I found 2 coins down there!") } else { talk(["Boo!", "Wrong turn.", "It's dark down there."]) }
            }
        }
    }

    private func peek(_ dt: Double) {
        guard able, let s = NSScreen.screens.first(where: { $0.frame.insetBy(dx: -220, dy: -40).contains(pos) && $0.frame.minY - 2 <= pos.y }) else { free(); state = .air; return }
        let e = edge(s), hidden = e + side * 84, half = e + side * 8; pos.y = s.visibleFrame.minY
        func next() { phase += 1; age = 0 }
        switch phase {
        case 0: if stroll(to: hidden, 120, dt) { next() }
        case 1: pet.walking = false; if age > 1.3 { next() }
        case 2: let d = half - pos.x; pet.flip = side > 0; pos.x += (d < 0 ? -1 : 1) * min(abs(d), 70 * dt); if abs(d) < 1 { next(); pet.start(.happy, 1.7); world.say(["Peekaboo!", "I see you.", "Psst."].randomElement()!, 1.6) }
        case 3: if age > 2 { next() }
        case 4: let d = hidden - pos.x; pos.x += (d < 0 ? -1 : 1) * min(abs(d), 330 * dt)
            if abs(d) < 1 { age = 0; rounds -= 1; if rounds > 0 { phase = 1; if outside(s, [-side], whole: true) != nil { side = -side; pos.x = edge(s) + side * 84 } } else { phase = 5 } }
        default: if age > 0.8, stroll(to: e - side * 90, 130, dt) { free(); state = .air }
        }
    }

    private func hang(_ m: CGPoint, _ dt: Double) {
        let was = pos; pet.walking = false; pos = CGPoint(x: m.x, y: m.y - world.headHeight * Self.scale + 6)
        let v = CGVector(dx: (pos.x - was.x) / max(dt, 0.01), dy: (pos.y - was.y) / max(dt, 0.01)), flung = age > 0.4 && hypot(v.dx, v.dy) > 3200
        if flung || age > 3.6 || NSEvent.pressedMouseButtons != 0 || !able { state = .air; vel = flung ? CGVector(dx: max(-900, min(900, v.dx * 0.4)), dy: max(-200, min(900, v.dy * 0.4))) : .zero; pet.start(flung ? .startle : .happy, 0.8); if flung { talk(["Wheeeee!"], always: true) } }
    }

    // MARK: Feeling the pointer

    /// Only where the pointer is. Nothing is clicked, typed or read.
    private func feel(_ m: CGPoint, _ dt: Double, _ mood: Mood) {
        let step = hypot(m.x - lastMouse.x, m.y - lastMouse.y), speed = step / max(dt, 0.01), o = panel.frame.origin
        defer { lastMouse = m }
        guard state != .held, state != .cling, !world.store.s.dim, world.store.s.form != .egg else { rub = 0; whirl = 0; return }
        let over = view.solid(CGPoint(x: m.x - o.x, y: m.y - o.y)), c = CGPoint(x: pos.x, y: pos.y + 45), far = hypot(m.x - c.x, m.y - c.y)
        // Stroking: move back and forth across him without clicking.
        if over, NSEvent.pressedMouseButtons == 0 {
            rub += step; rubTime += dt; if state == .ground, sprint == 0, pending == nil { goal = nil; thinkIn = max(thinkIn, 1) }
            if rub > 320 {
                let quick = rub / max(0.05, rubTime) > 900; rub = 0; rubTime = 0
                var loving = false; switch pet.act { case .purr, .giggle, .eat, .wash, .evolve, .trick: loving = true; default: break }
                if !world.store.s.asleep, !loving { if quick, state == .ground { pending = nil; pet.start(.giggle, 2); talk(["Hehehe! Stop!", "That tickles!"], always: true) } else { pet.start(.purr, 1.8) } }
                if world.store.s.asleep { world.dreams.patted() }
                pet.burst(.heart, 2, y: -34); if clock - lastPat > 4, !world.store.s.asleep { lastPat = clock; let a = pet.act, g = pet.actAge, l = pet.actLength; world.store.pet(); pet.act = a; pet.actAge = g; pet.actLength = l }
            }
        } else { rub = max(0, rub - 260 * dt); if rub == 0 { rubTime = 0 } }
        // Circling: twice around him makes him dizzy.
        let b = atan2(m.y - c.y, m.x - c.x)
        if let was = bearing, far > 35, far < 230 { var d = b - was; if d > .pi { d -= 2 * .pi }; if d < -.pi { d += 2 * .pi }; whirl += d } else { whirl = 0 }
        bearing = b; whirl *= pow(0.6, dt)
        if abs(whirl) > 4 * .pi, state == .ground, !world.store.s.asleep { whirl = 0; pending = nil; goal = nil; pet.start(.dizzy, 2.8); talk(["Whoa... whoa...", "Which one is you?"], always: true) }
        // A sudden swoosh makes him jump.
        if energy == .wild, speed > 5200, far < 110, !over, state == .ground, !pet.busy, pending == nil, clock > nextFright, !world.store.s.asleep { nextFright = clock + 25; pet.start(.startle, 0.8); pet.hop(90); Sound.shared.play(.chirp) }
    }

    // MARK: Hands on

    func grab() { free(); state = .held; ledge = nil; goal = nil; trail = []; Sound.shared.play(.chirp) }
    func carry() {
        let m = NSEvent.mouseLocation; pos = CGPoint(x: m.x, y: m.y - 50)
        trail.append((m, clock)); trail.removeAll { clock - $0.1 > 0.12 }; play.carried(m)
    }
    func release() {
        guard state == .held else { return }
        state = .air; vel = .zero; pet.start(.idle, 0)
        play.released()
        if let a = trail.first, let b = trail.last, b.1 - a.1 > 0.02 {
            let k = 1 / (b.1 - a.1)
            vel = CGVector(dx: max(-1600, min(1600, (b.0.x - a.0.x) * k)), dy: max(-900, min(1500, (b.0.y - a.0.y) * k)))
        }
        if hypot(vel.dx, vel.dy) > 700 { world.say("Wheeeee!", 2); if world.store.s.form != .egg { world.store.unlock("throw"); if let l = world.store.tossed() { cue(2.4) { [self] in talk([l], always: true) } } } }
    }
    func tapped(_ count: Int) { if state == .balloon { pop(); return }; if play.tapped(count) { return }; if count >= 2 { world.onOpen() } else { world.store.pet() } }
    func fed(_ url: URL) { var d: ObjCBool = false; FileManager.default.fileExists(atPath: url.path, isDirectory: &d); world.store.nibble(d.boolValue ? "" : url.pathExtension) }
    func comeHere() { free(); let f = NSScreen.main?.visibleFrame ?? .zero; pos = CGPoint(x: f.midX, y: f.midY); vel = .zero; ledge = nil; state = .air }
}

/// What Play.swift may see and do. Kept here, in one place, so everything else stays private.
extension DesktopPet {
    var puppet: Puppet { pet }
    /// Out on the desktop right now.
    var showing: Bool { shown }
    var store: PetStore { world.store }
    var now: Double { clock }
    var spot: CGPoint { pos }
    var onFloor: Bool { state == .ground }
    var held: Bool { state == .held }
    var inAir: Bool { state == .air }
    var vy: Double { vel.dy }
    var ledgeRect: CGRect? { ledge?.rect }
    var floorFrame: CGRect? { screen(at: pos)?.visibleFrame }
    /// On his feet with nothing of his own going on.
    var unoccupied: Bool { state == .ground && !pet.busy && clock >= holdUntil && pending == nil && pendingHabit == nil && visit == nil && !ball.out && !chicken.out && sprint == 0 && poseLeft <= 0 && moonLeft <= 0 && paradeLeft <= 0 && planeLeft == 0 && magnetLeft <= 0 && gumLeft <= 0 && pet.ice <= 0 && runUp == nil }
    var waiting: Bool { clock < holdUntil }
    var arrived: Bool { holdGoal == nil }
    var hidden: Bool { get { vanished } set { vanished = newValue } }
    func touching(_ m: CGPoint) -> Bool { let o = panel.frame.origin; return view.solid(CGPoint(x: m.x - o.x, y: m.y - o.y)) }
    func say(_ lines: [String], always: Bool = true) { talk(lines, always: always) }
    func wait(_ s: Double, to x: Double? = nil) { hold(s, to: x) }
    func unwait() { holdUntil = 0; holdGoal = nil }
    func later(_ s: Double, _ f: @escaping () -> Void) { cue(s, f) }
    func walk(to x: Double, _ speed: Double, _ dt: Double) -> Bool { stroll(to: x, speed, dt) }
    func pounce(to x: Double) { jump(to: CGPoint(x: x, y: pos.y)) }
    func hugPointer() { free(); state = .cling; age = 0; vel = .zero; ledge = nil; goal = nil }
    func calm() { happen.stop(); doodles.stop(); if visit != nil { endVisit() }; settle() }
    func shush() { if world.bubble != nil { world.bubble = nil } }
    /// A new ball, promised to be only a ball.
    func bringBall() { ball.hide(); ball.plain = true; world.ballOut = true }
    func ballAway() { world.ballOut = false }
    func puff() { ball.effect.puff(at: CGPoint(x: pos.x, y: pos.y + 30)) }
    /// Sends him flying, from a trampoline or a jump at a bubble.
    func fling(_ v: CGVector) { state = .air; ledge = nil; goal = nil; through = false; vel = v; pet.walking = false }
    func hopUp(to p: CGPoint) { jump(to: p) }
    /// Somewhere along the floor, or on top of a window.
    func hideSomewhere() {
        scan(); guard let f = screen(at: pos)?.visibleFrame else { return }
        let perches = ledges.indices.compactMap { i -> (Ledge, Double)? in let r = ledges[i].rect, x = Double.random(in: r.minX + 30...r.maxX - 30); return standable(i, x: x) ? (ledges[i], x) : nil }
        if let spot = perches.randomElement(), Bool.random() { pos = CGPoint(x: spot.1, y: spot.0.rect.maxY); ledge = spot.0 } else { pos = CGPoint(x: .random(in: f.minX + 40...f.maxX - 40), y: f.minY); ledge = nil }
        state = .ground; vel = .zero; goal = nil
    }
}

final class PetView: NSView {
    weak var owner: DesktopPet?
    var canvas: PixelCanvas?
    private var down: NSPoint?, dragging = false
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true; layer?.magnificationFilter = .nearest; layer?.contentsGravity = .resize
        layer?.actions = ["contents": NSNull()]; registerForDraggedTypes([.fileURL])
        setAccessibilityElement(true); setAccessibilityRole(.button); setAccessibilityLabel("Glim, your desktop pet")
    }
    required init?(coder: NSCoder) { nil }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func accessibilityPerformPress() -> Bool { owner?.tapped(1); return true }

    func solid(_ p: CGPoint) -> Bool {
        guard let c = canvas, bounds.contains(p) else { return false }
        let x = Int(p.x / DesktopPet.scale), y = c.h - 1 - Int(p.y / DesktopPet.scale)
        for dy in -2...2 { for dx in -2...2 where c.alpha(x + dx, y + dy) > 200 { return true } }
        return false
    }
    override func mouseDown(with e: NSEvent) { down = NSEvent.mouseLocation; dragging = false; owner?.play.pressed() }
    override func scrollWheel(with e: NSEvent) { owner?.play.scrolled(e.hasPreciseScrollingDeltas ? e.scrollingDeltaY : e.scrollingDeltaY * 8) }
    override func mouseDragged(with e: NSEvent) {
        guard let d = down else { return }
        let m = NSEvent.mouseLocation
        if !dragging, hypot(m.x - d.x, m.y - d.y) > 5 { dragging = true; owner?.grab() }
        if dragging { owner?.carry() }
    }
    override func mouseUp(with e: NSEvent) { if dragging { owner?.release() } else { owner?.tapped(e.clickCount) }; down = nil; dragging = false }
    override func menu(for event: NSEvent) -> NSMenu? { owner?.menu() }
    override func draggingEntered(_ s: NSDraggingInfo) -> NSDragOperation { .generic }
    override func performDragOperation(_ s: NSDraggingInfo) -> Bool {
        guard let u = s.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true])?.first as? URL else { return false }
        owner?.fed(u); return true
    }
}

struct SpeechBubble: View {
    let text: String
    static let font = NSFont(name: "AmericanTypewriter-Semibold", size: 13) ?? .boldSystemFont(ofSize: 13)
    /// The text's own width, measured up front so short lines stay snug and long ones wrap at 190 and grow downwards instead of
    /// being clipped (a max-width frame inside fixedSize measured one line and then cut the wrapped text off).
    var width: Double { min(190, ceil(Double((text as NSString).size(withAttributes: [.font: Self.font]).width)) + 2) }
    var body: some View {
        VStack(spacing: -2) {
            Text(text).font(.custom("AmericanTypewriter-Semibold", size: 13)).foregroundStyle(Color(Ink.dark)).multilineTextAlignment(.center).lineLimit(nil)
                .frame(width: width).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 12).padding(.vertical, 8)
                .background { Notched(3).fill(Color(Ink.dark)); Notched(3).fill(Color(0xFFFBEE)).padding(2) }
            VStack(spacing: 0) { ForEach(0..<4) { i in Rectangle().fill(Color(Ink.dark)).frame(width: Double(7 - i * 2) * 2, height: 2).overlay { if i < 3 { Rectangle().fill(Color(0xFFFBEE)).frame(width: Double(5 - i * 2) * 2) } } } }
        }.fixedSize().padding(4)
    }
}

extension Color {
    init(_ c: RGB) { self.init(.sRGB, red: Double((c >> 16) & 255) / 255, green: Double((c >> 8) & 255) / 255, blue: Double(c & 255) / 255) }
}
