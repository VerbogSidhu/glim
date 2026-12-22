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
    /// What's playing, if anything: its name, length and where it's up to.
    var song: () -> (name: String, length: Double, position: Double?)? = { nil }
    /// Chance moments waiting for him to be free: what, a detail, a number, and when it stops making sense.
    private var queue: [(h: Happening, detail: String, n: Int, until: Double)] = [], detail = "", noticedAt = -1.0, lastMinute = -1, lastDay = "", songName = "", songAt = 0.0, plays = 0, patsSeen = -1, marathonSaid = 0
    private let pet: Puppet, store: PetStore, thing = Sprite(), extra = Sprite(), more = Sprite(), big = Sprite(260)
    private var deck = HappeningDeck(), clock = 0.0, nextAt = 150.0, tested = false, st = Stage()
    /// Asked for from the menu while he was busy (up a wall, say): starts once he's settled, if that's soon.
    private var wanted: (Happening?, Double)?
    private(set) var now: Happening?
    private var age = 0.0, was = -1.0, phase = 0, p = CGPoint.zero, v = CGVector.zero, from = 1.0, seed = 0.0, n = 0, spot = 0.0, beat = 0
    var on: Bool { now != nil }
    init(_ pet: Puppet, _ store: PetStore) { self.pet = pet; self.store = store }

    /// Called every frame. Returns where he should be looking, if anywhere in particular.
    func tick(_ dt: Double, _ s: Stage) -> CGPoint? {
        clock += dt; st = s
        if DesktopPet.trace, !tested, clock > 4, let h = ProcessInfo.processInfo.environment["GLIM_HAPPEN"].flatMap(Happening.init(rawValue:)) { tested = true; start(h) }
        if Feature.happenings.on { notice(s) }
        queue.removeAll { $0.until < clock }
        if now == nil, s.free, !queue.isEmpty { let q = queue.removeFirst(); deck.record(q.h, at: clock); begin(q.h); detail = q.detail; n = q.n }
        if let (h, by) = wanted, now == nil { if clock > by { wanted = nil } else if s.calm { wanted = nil; start(h) } }
        if now == nil, clock > nextAt {
            nextAt = clock + (s.energy == 2 ? .random(in: 50...120) : s.energy == 1 ? .random(in: 150...320) : .random(in: 200...480))
            if s.free, Feature.happenings.on, let h = deck.draw(at: clock, now: moment(s)) { begin(h) }
        }
        guard let h = now else { return nil }
        guard s.frame != .zero, s.calm || h.kind == .rare else { stop(); return nil }
        was = age; age += dt; return run(h, dt)
    }
    /// From the menu: this one now, or whatever the deck picks.
    func start(_ asked: Happening?) {
        guard st.calm, st.frame != .zero else { stop(); wanted = (asked, clock + 6); return }
        stop()
        // With everything on cooldown, look two days ahead to find one, but note it as now, or it stays "used" for days.
        if let h = asked { deck.record(h, at: clock); begin(h) } else if let h = deck.draw(at: clock, now: moment(st)) { begin(h) }
        else if let h = deck.draw(at: clock + 86400 * 2, now: moment(st)) { deck.last[h] = clock; if h.kind == .rare { deck.rareAt = clock }; begin(h) }
    }
    /// Watches the clock, the calendar, the music and the counters for the hyper-specific stuff.
    private func notice(_ s: Stage) {
        guard clock - noticedAt >= 0.5 else { return }; noticedAt = clock
        func add(_ h: Happening, _ d: String = "", _ k: Int = 0, for life: Double = 150) { guard deck.last[h].map({ clock - $0 >= h.cooldown * 60 }) ?? true, !queue.contains(where: { $0.h == h }) else { return }; queue.append((h, d, k, clock + life)) }
        let date = Date(), cal = Calendar.current, c = cal.dateComponents([.hour, .minute, .month, .day], from: date), hour = c.hour ?? 0, minute = c.minute ?? 0
        if hour * 60 + minute != lastMinute {
            lastMinute = hour * 60 + minute
            if let (h, chance) = Chances.time(hour: hour, minute: minute), Double.random(in: 0...1) < chance { add(h, String(format: "%d:%02d", hour % 12 == 0 ? 12 : hour % 12, minute)) }
            let ud = UserDefaults.standard, f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"; let today = f.string(from: date)
            if today != lastDay {
                lastDay = today
                let old = ud.integer(forKey: "glimStreak"), streak = Chances.streak(last: ud.string(forKey: "glimSeenDay") ?? "", count: old, today: date)
                ud.set(today, forKey: "glimSeenDay"); ud.set(streak, forKey: "glimStreak")
                if streak > old, Chances.streaks.contains(streak) { add(.streak, "", streak, for: 86400) }
                if ud.string(forKey: "glimDateSaid") != today, let h = Chances.date(month: c.month ?? 1, day: c.day ?? 1, dayOfYear: cal.ordinality(of: .day, in: .year, for: date) ?? 1) { ud.set(today, forKey: "glimDateSaid"); add(h, "\(c.month ?? 1)/\(c.day ?? 1)", 0, for: 86400) }
            }
            let pats = store.s.pets; if patsSeen >= 0, let m = Chances.pats(from: patsSeen, to: pats) { add(.pats, "", m, for: 3600) }; patsSeen = pats
            let hrs = Int(clock / 3600); if [4, 8, 12].contains(hrs), hrs > marathonSaid { marathonSaid = hrs; if Double.random(in: 0...1) < 0.7 { add(.marathon, "", hrs, for: 1800) } }
        }
        guard let now = song() else { return }
        if now.name != songName {
            songName = now.name; plays = 1; songAt = now.position ?? 0
            let night = hour >= 20 || hour < 6, wet = Weatherman.fresh?.wet ?? false
            if let k = Chances.song(now.name, night: night, wet: wet), Double.random(in: 0...1) < 0.55 { add(.songmatch, k, 0, for: 90) }
            else if now.length >= 600, Double.random(in: 0...1) < 0.6 { add(.longsong, "", Int(now.length / 60), for: 120) }
            else if now.length > 0, now.length < 100, Double.random(in: 0...1) < 0.5 { add(.shortsong, "", Int(now.length), for: 60) }
        } else if let p = now.position {
            if songAt > max(30, now.length * 0.6), p < 10 { plays += 1; if plays >= 3 { add(.onrepeat, "", plays, for: 90) } } // it started again
            songAt = p
        }
    }
    func stop() { if now != nil { hold(0, nil) }; if pet.float > 0 { pet.lift = pet.float; pet.float = 0 }; now = nil; thing.hide(); extra.hide(); more.hide(); big.hide() }
    /// The hour, the weather, the moon and his mood, for picking what suits.
    private func moment(_ s: Stage) -> Now {
        let d = Calendar.current.dateComponents([.hour, .weekday], from: Date()), o = Weatherman.fresh
        return Now(hour: d.hour ?? 12, weekend: [1, 7].contains(d.weekday ?? 2), low: s.low, sky: o?.sky, temp: o?.temp, windy: o?.windy ?? false, moon: Days.moon(Date()), feeling: store.s.heart.feeling, bond: store.s.bond, weekday: d.weekday ?? 0)
    }
    /// Draws only while something's still happening, so nothing lingers after it ends.
    private func show(_ sp: Sprite, _ c: @autoclosure () -> PixelCanvas, at q: CGPoint) { if now != nil { sp.draw(c(), at: q) } }

    private func begin(_ h: Happening) {
        if DesktopPet.trace { print("HAPPEN \(h)") }
        now = h; age = 0; was = -1; phase = 0; n = 0; beat = 0; seed = .random(in: 0..<1); v = .zero; store.collect(h); store.snap(.happening(h))
        if h.kind == .chance { // asked for from the menu: a sample
            let m = Calendar.current.component(.month, from: Date()); let samples: [Happening: String] = [.wish: "11:11", .leet: "13:37", .countup: "12:34", .noon: "12:00", .teatime: "4:00", .sametime: "3:33", .mirrortime: "10:10", .palindrome: "12:21", .twosday: "2/22", .doubleday: "\(m)/\(m)", .songmatch: "cat"]
            detail = samples[h] ?? ""; n = [Happening.onrepeat: 3, .longsong: 11, .shortsong: 58, .streak: 7, .pats: 1000, .marathon: 4][h] ?? 0
        }
        let f = st.frame; from = st.pos.x < f.midX ? 1 : -1 // things come from the roomier side
        switch h {
        case .duckling, .kitty, .yarn, .dustbunny, .mouse, .gang: p = CGPoint(x: from > 0 ? f.maxX + 20 : f.minX - 20, y: f.minY + 16)
        case .firefly, .bee: p = CGPoint(x: st.pos.x + from * 320, y: st.pos.y + st.head + 120)
        case .feather, .treasure: p = CGPoint(x: st.pos.x + from * 50, y: st.pos.y + st.head + 260)
        case .bubblewrap, .fortune, .lunch: p = CGPoint(x: aside(46), y: f.maxY - 20)
        case .bubble, .tarot: p = CGPoint(x: st.pos.x + from * 30, y: st.pos.y + st.head + 300)
        case .bluedoor, .telly, .puddle: p = CGPoint(x: aside(.random(in: 60...90)), y: st.pos.y + 16); if h != .puddle { puff(CGPoint(x: p.x, y: p.y + 10)) }
        case .icecream, .cocoa: p = CGPoint(x: aside(26), y: st.pos.y + 20); puff(CGPoint(x: p.x, y: p.y + 6))
        case .breeze: p = CGPoint(x: from > 0 ? f.maxX + 30 : f.minX - 30, y: st.pos.y + st.head * 0.7)
        case .doodle: p = CGPoint(x: max(f.minX + 40, min(f.maxX - 40, st.pos.x + from * 70)), y: min(f.maxY - 40, st.pos.y + st.head + 70))
        case .cloudshapes: p = CGPoint(x: from > 0 ? f.maxX + 140 : f.minX - 140, y: min(f.maxY - 120, st.pos.y + 300))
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
    private func next() { phase += 1; age = 0; was = -1 }
    /// Moves toward a point at a speed. True once there.
    private func go(_ to: CGPoint, _ speed: Double, _ dt: Double) -> Bool {
        let d = hypot(to.x - p.x, to.y - p.y); if d < 4 { return true }
        p.x += (to.x - p.x) / d * min(d, speed * dt); p.y += (to.y - p.y) / d * min(d, speed * dt); return false
    }
    /// True once, the first time a phase reaches t seconds.
    private func at(_ t: Double, _ dt: Double) -> Bool { age >= t && was < t }
    /// True once every `every` seconds.
    private func every(_ e: Double, _ dt: Double) -> Bool { was >= 0 && Int(age / e) != Int(was / e) }
    private func gone() -> Bool { p.x < st.frame.minX - 60 || p.x > st.frame.maxX + 60 }
    private func remember(_ key: String, _ title: String, _ lines: [String]) { if let l = store.recall(key, title), Double.random(in: 0...1) < 0.6 { say([l]) } else { say(lines) } }
    private func sparkle(_ n: Int, _ col: RGB, y: Double = -30) { pet.burst(.spark, n, color: col, y: y) }
    /// Holds a face (and maybe a mark over his head) for a few seconds.
    private func feel(_ e: Eyes, _ m: Mouth, _ s: Double = 2, mark: Mark? = nil) { pet.face = (e, m); pet.faceLeft = s; if let mark { pet.markOn = mark; pet.markLeft = s } }

    private func run(_ h: Happening, _ dt: Double) -> CGPoint? {
        let s = st, a = age, head = CGPoint(x: s.pos.x, y: s.pos.y + s.head), floor = s.frame.minY + 16, level = s.pos.y + 16
        if h.kind != .rare || h == .golden { hold(0.5, nil) }
        switch h {
        // MARK: Visitors
        case .firefly:
            let lit = phase == 1 ? (sin(a * 2.5) > 0 ? 1.0 : 0.1) : 0.6 + sin(a * 3) * 0.4
            switch phase {
            case 0: if go(CGPoint(x: head.x + from * 44, y: head.y + 14), 130, dt) || a > 10 { next(); say(["A firefly! Hello, tiny friend.", "Ooh. A tiny lantern. Like me!", "It's glowing at me. I'm glowing back."]) }
            case 1: p.y = head.y + 14 + sin(a * 2) * 6
                if every(2.5, dt) { pet.squashV -= 3; sparkle(5, 0xFFF27A, y: -40); Sound.shared.play(.tick) }
                if a > 10 { next(); pet.start(.habit(.wave), 3.4); say(["We were talking! In blinks!", "It said hi. I think. In firefly.", "Blink blink. That means 'friend'."]) }
            default: p.x += from * 70 * dt; p.y += 90 * dt; if a > 4 { stop() }
            }
            show(thing, HappenArt.firefly(a, lit: lit), at: p); return p
        case .duckling:
            let walking: Bool
            switch phase {
            case 0: walking = !go(CGPoint(x: s.pos.x + from * 50, y: floor), 90, dt); if !walking || a > 25 { next(); Sound.shared.play(.chirp); pet.start(.crouch, 2); say(["...peep?", "A duckling! Are you lost?", "Hello, tiny. Where's your mum?"]) }
            case 1: walking = false; if a > 2.6 { next(); spot = clampX(s.pos.x - from * .random(in: 280...480)); hold(16, spot); remember("duckling", "duckling", ["It thinks I'm its mum. I'm its mum now.", "Okay. I'm in charge of you now. I'm a mother!", "Follow me, small one!"]) }
            case 2: let behind = s.pos.x + (pet.flip ? 30 : -30); walking = !go(CGPoint(x: behind, y: floor), 150, dt); if every(1.6, dt) { Sound.shared.play(.chirp) }
                if abs(s.pos.x - spot) < 8 || a > 16 { next(); hold(0, nil); pet.start(.happy, 1.6); say(["Good walking! Very good walking.", "We did a parade! A tiny one!", "Best duckling. No contest."]) }
            case 3: walking = false; if a > 2.4 { next(); Sound.shared.play(.chirp); pet.start(.habit(.wave), 3.4); say(["Bye! Call me!", "Off you go! Be good!", "*sniff* They grow up so fast."]) }
            default: walking = true; p.x += from * 80 * dt; if gone() || a > 30 { stop() }
            }
            let left = phase >= 4 ? from < 0 : p.x > s.pos.x; show(thing, HappenArt.duckling(a, walking: walking, left: left), at: p); return p
        case .kitty:
            var pose = 1
            switch phase {
            case 0: pose = go(CGPoint(x: s.pos.x + from * 50, y: floor), 80, dt) ? 1 : 0; if pose == 1 || a > 30 { next(); pet.flip = from < 0; remember("kitty", "kitty", ["A KITTY!", ":3 ...:3", "Oh! A cat! We have the same mouth!"]) }
            case 1: if a > 2.2 { pose = go(CGPoint(x: s.pos.x + from * 28, y: floor), 20, dt) ? 1 : 0 }
                if a > 4.2 { next(); Sound.shared.play(.pop); pet.burst(.heart, 3, y: -30); pet.start(.purr, 3); feel(.heart, .smile, 3, mark: .love); say(["Boop.", "*boop*", "Nose to nose. That's how cats say hi."]) }
            case 2: if a > 3.6 { next(); pet.start(.habit(.nap), 11); say(["It's asleep. I can never move again.", "Shh. Kitty's napping. I'll nap too.", "Cat nap. Literally."]) }
            case 3: pose = 2; if every(1.6, dt) { pet.particles.append(Particle(kind: .zed, x: from * 15, y: -8, vx: 3, vy: -10, life: 1.8, color: 0xCDEFFF)) }
                if a > 11 { next(); pet.start(.idle, 0) }
            case 4: if a > 1.2 { next(); pet.start(.habit(.wave), 3.4); say(["Bye, kitty! Same time tomorrow!", "It left. It'll be back. Cats always come back.", "Same time tomorrow, kitty?"]) }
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
            case 0: p.y -= 45 * dt; p.x = s.pos.x + sin(a * 1.4) * 30; if p.y <= head.y + 10 || a > 14 { next(); pet.start(.giggle, 2.2); say(["Hehe! It tickles!", "A feather! Hehehe! Stop!", "Landed right on me. Hehe."]) }
            case 1: p = CGPoint(x: head.x, y: head.y + 10); if a > 2.4 { next(); pet.start(.habit(.sneeze), 2.4) }
            case 2: if a < 1.5 { p = CGPoint(x: head.x, y: head.y + 10) } else { p.y += 160 * dt; p.x += from * 60 * dt }; if a > 3.5 { stop(); say(["Bless me.", "...where'd it go?"]) }
            default: break
            }
            show(thing, HappenArt.feather(a), at: p); return p
        case .yarn:
            switch phase {
            case 0: p.x -= from * max(40, 260 - a * 40) * dt; if from > 0 ? p.x <= s.pos.x + 60 : p.x >= s.pos.x - 60 { next(); pet.flip = from < 0; pet.start(.crouch, 1.3); say(["Yarn!!", "Is that... yarn? For ME?", "Must. Bat. It."]) }
            case 1: if a > 1.4 { next() }
            case 2:
                p.x += v.dx * dt; v.dx *= pow(0.3, dt); if p.x < s.frame.minX + 20 || p.x > s.frame.maxX - 20 { v.dx = -v.dx; p.x = max(s.frame.minX + 20, min(s.frame.maxX - 20, p.x)) }
                if every(1.1, dt) {
                    let d = p.x - s.pos.x
                    if abs(d) < 42 { n += 1; v.dx = (d < 0 ? -1 : 1) * .random(in: 160...260); pet.hop(50); pet.flip = d < 0; pet.start(.happy, 0.5); Sound.shared.play(.tap) } else { hold(1.1, p.x - (d < 0 ? -26 : 26)) }
                    if n >= 5 { next(); v.dx = (p.x < s.pos.x ? -1 : 1) * 700; Sound.shared.play(.boing); say(["MINE. ...it's gone. Worth it.", "I won! The yarn lost.", "*pants happily*"]) }
                }
            default: p.x += v.dx * dt; if gone() || a > 6 { stop() }
            }
            p.y = floor; show(thing, HappenArt.yarn(p.x / 6, trail: phase >= 2 ? 1 : 0), at: p); return p
        case .button:
            switch phase {
            case 0: pet.flip = from < 0; if at(0.6, dt) { say(["A big red button.", "Ooh. A button. It says 'do not press'. Probably.", "Must... not... press..."]) }; if a > 3 { next(); pet.start(.sniff, 1.5) }
            case 1: if a > 1.6 { next(); Sound.shared.play(.click); pet.hop(30)
                switch Int(seed * 5) {
                case 0: Sound.shared.play(.done); for _ in 0..<18 { pet.particles.append(Particle(kind: .crumb, x: .random(in: -30...30), y: -70, vx: .random(in: -40...40), vy: .random(in: -40...10), life: 1.4, color: JokeArt.hues.randomElement()!)) }; say(["CONFETTI! I knew it!", "Party button!", "A party! For me!"])
                case 1: pet.smallTo = 0.5; pet.smallLeft = 7; Sound.shared.play(.pop); say(["...why am I small.", "Tiny button. Tiny me.", "I pressed it and now I'm fun-sized."])
                case 2: pet.rainbow = true; pet.tint = JokeArt.hues[0]; pet.tintLeft = 8; say(["I'm EVERY colour!", "Disco me!", "Ooh, rainbow mode."])
                case 3: store.s.coins += 3; Sound.shared.play(.coin); sparkle(8, 0xF2C14E); say(["Ding! 3 coins!", "It's a coin button! +3!"])
                default: feel(.dots, .flat, 2.5, mark: .what); say(["...nothing happened.", "Huh. Nothing. Suspicious.", "It did nothing. I feel tricked."])
                } }
            default: if a > 2.6 { puff(CGPoint(x: p.x, y: p.y + 6)); stop(); return nil }
            }
            show(thing, HappenArt.button(pressed: phase >= 2 || phase == 1 && a > 1.2), at: p); return p
        case .clover:
            switch phase {
            case 0: if at(1.2, dt) { pet.flip = from < 0; pet.start(.sniff, 1.4); say(["Wait. Four leaves?!", "A four-leaf clover! Lucky lucky!", "Is that... is that a LUCKY one?"]) }; if a > 3 { next(); hold(4, p.x - from * 26) }
            default: if a > 2 { let k = Int.random(in: 5...9); store.s.coins += k; Sound.shared.play(.gift); sparkle(12, 0x8FE88A); pet.start(.happy, 1.6); _ = store.recall("clover", "four-leaf clover"); say(["+\(k) lucky coins", "Luck acquired. \(k) coins!", "I'll keep it forever. And the \(k) coins."]); stop(); return nil }
            }
            let grow = min(1, a * 1.5); if phase == 0, grow < 1 { let c = PixelCanvas(40, 40); c.blit(HappenArt.clover(a), 0, Int((1 - grow) * 14)); show(thing, c, at: p) } else { show(thing, HappenArt.clover(a), at: p) }; return p
        case .pebble:
            switch phase {
            case 0: if at(1.5, dt) { say(["Ooh. Shiny.", "Is that... a good pebble?", "Something sparkly over there."]); hold(5, p.x - from * 24) }; if a > 1.5, abs(s.pos.x - (p.x - from * 24)) < 8 || a > 7 { next(); pet.flip = from < 0; pet.start(.sniff, 1.5) }
            default: if a > 1.6 { pet.start(.happy, 1.4); Sound.shared.play(.gift); say(["For my lucky coin collection.", "Pocketed. Don't tell anyone.", "Best pebble. Top ten pebble."]); stop(); return nil }
            }
            show(thing, HappenArt.pebble(a), at: p); return p
        case .bubblewrap:
            switch phase {
            case 0: v.dy -= 1500 * dt; p.y += v.dy * dt; if p.y <= level { p.y = level; next(); Sound.shared.play(.tap); pet.flip = from < 0; say(["BUBBLE WRAP.", "Oh. Oh yes.", "Is that... bubble wrap?"]) }
            case 1: if a > 1.5, every(0.5, dt), n < 8 { n += 1; Sound.shared.play(.pop); pet.squashV += 3; if n % 3 == 0 { pet.hop(24) }; if n == 4 { say(["pop. pop. pop.", "Hehe. POP.", "*pop pop pop*"]) } }
                if n >= 8, a > 6 { next(); pet.start(.happy, 1.6); say(["...all gone. Best minute of my life.", "More? There's no more. Sad.", "I have peaked :3"]) }
            default: if a > 2 { puff(CGPoint(x: p.x, y: p.y + 6)); stop(); return nil }
            }
            show(thing, HappenArt.bubblewrap(popped: n), at: p); return p
        // MARK: Rare
        case .golden:
            if phase == 0 { next(); pet.tint = HappenArt.gold; pet.tintLeft = 16; sparkle(16, HappenArt.gold); Sound.shared.play(.done); pet.start(.happy, 2); feel(.sparkle, .grin, 4, mark: .shine); remember("golden", "golden moment", ["I feel... shiny.", "Golden Glim. Limited edition.", "Is it me or am I GLOWING more?"]) }
            if every(0.25, dt) { sparkle(1, HappenArt.gold, y: -.random(in: 10...50)) }
            if a > 16 { stop(); say(["Aww. Back to normal shiny.", "That was a good glow.", "Did you see that? I was GOLD."]) }
            return nil
        case .whale:
            p.x -= from * 42 * dt
            if at(3, dt) { feel(.wide, .gasp, 2.5); say(["...", "...whale.", "Is that a WHALE?"]) }
            if at(9, dt), s.calm { pet.start(.happy, 1.6); say(["Hi, whale!! HI!!", "It's so big and so calm.", "*whispers* hello, whale."]) }
            if gone() && a > 5 || a > 80 { stop(); if s.calm { remember("whale", "whale", ["I saw a whale. Nobody will believe me.", "Bye, whale. Come back someday.", "...was that real?"]) }; return nil }
            show(big, HappenArt.whale(a, left: from > 0), at: p); return p
        case .jellyfish:
            let fade = min(1, a / 2) * (p.y > s.frame.maxY - 60 ? 0.3 : 1)
            p.y += 32 * dt; p.x += sin(a * 0.9) * 12 * dt
            if at(3, dt), s.calm { say(["...is the desktop underwater?", "A jellyfish. In the SKY.", "It's glowing. Like me. Hi."]) }
            if p.y > s.frame.maxY + 40 || a > 40 { stop(); if s.calm { say(["Goodnight, sky jelly.", "I'm going to think about that forever."]) }; return nil }
            show(thing, HappenArt.jellyfish(a, alpha: fade), at: p); return p
        case .meteors:
            let gap = 2.2
            if at(0.4, dt) { pet.start(.happy, 2); say(["A meteor shower!", "Wish! Wish! Wish!", "Wish wish wish wish wish!"]) }
            let k = Int(a / gap), t = a - Double(k) * gap
            if k >= 5 { big.hide(); if a > 5 * gap + 1.5 { stop(); say(["I wished for snacks five times.", "All my wishes were about you. Don't tell.", "Five wishes. Zero regrets."]) }; return nil }
            if k >= n { n = k + 1; seed = .random(in: 0..<1); spot = s.pos.x + .random(in: -260...260) }
            let left = seed < 0.5, q = CGPoint(x: spot + (left ? -1 : 1) * t * 700, y: s.frame.maxY - 80 - seed * 120 - t * 200)
            if t < 1.3 { show(big, VisitArt.star(t, left: left), at: q) } else { big.hide() }; return q
        case .rainbow:
            let fade = min(1, a / 2, max(0, 16 - a) / 2); if at(1.5, dt) { pet.start(.happy, 1.8); feel(.sparkle, .grin, 2.5); say(["A rainbow! Just for me?", "Where does it end? ...oh. Me. It ends at me.", "Ooh. All the colours."]) }
            if a > 16 { stop(); return nil }
            show(big, HappenArt.rainbow(fade), at: CGPoint(x: s.pos.x, y: s.pos.y + 110)); return CGPoint(x: s.pos.x, y: s.pos.y + 200)
        case .aurora:
            let fade = min(1, a / 3, max(0, 24 - a) / 3); if at(2, dt) { say(["The northern lights! On my desktop!", "So pretty. Shh. Just look.", "The sky is dancing."]) }; if at(8, dt), s.calm { pet.start(.purr, 3) }
            if a > 24 { stop(); return nil }
            show(big, HappenArt.aurora(a, alpha: fade), at: CGPoint(x: s.pos.x, y: s.pos.y + 190)); return CGPoint(x: s.pos.x, y: s.pos.y + 240)
        // MARK: Adventures
        case .treasure:
            switch phase {
            case 0: p.y -= 90 * dt; p.x = s.pos.x + from * 20 + sin(a * 3) * 16; show(thing, HappenArt.map(a), at: p)
                if p.y <= head.y + 4 || a > 10 { next(); thing.hide(); pet.start(.sniff, 1.6); spot = clampX(s.pos.x + (Bool.random() ? 1 : -1) * .random(in: 240...520)); if abs(spot - s.pos.x) < 200 { spot = clampX(s.pos.x - (spot - s.pos.x < 0 ? -1 : 1) * 300) }; say(["A MAP!", "X marks the spot!", "Treasure! There's treasure! Follow me!"]) }
            case 1: show(extra, HappenArt.xMark(), at: CGPoint(x: spot, y: floor)); if a > 1.8 { next(); hold(22, spot) }
            case 2: show(extra, HappenArt.xMark(), at: CGPoint(x: spot, y: floor)); if abs(s.pos.x - spot) < 8 || a > 22 { next(); hold(0, nil); pet.start(.crouch, 3.2); say(["Dig dig dig!", "It's here somewhere...", "*digging noises*"]) }
            case 3: show(extra, HappenArt.xMark(), at: CGPoint(x: spot, y: floor)); if every(0.35, dt) { Sound.shared.play(.tap); pet.particles.append(Particle(kind: .crumb, x: .random(in: -10...10), y: -2, vx: .random(in: -50...50), vy: -40, life: 0.6, color: 0xB08A5A)) }; if a > 3.2 { next(); Sound.shared.play(.knock) }
            case 4: show(extra, HappenArt.chest(open: a > 1, t: a), at: CGPoint(x: spot + from * 34, y: floor))
                if at(1, dt) { n = .random(in: 8...15); store.s.coins += n; Sound.shared.play(.gift); sparkle(14, HappenArt.gold); pet.start(.happy, 2); remember("treasure", "treasure", ["TREASURE! \(n) coins!", "I'm a pirate now. \(n) coins.", "\(n) coins! The map was REAL!"]) }
                if a > 4 { puff(CGPoint(x: spot + from * 34, y: floor + 6)); stop() }
            default: break
            }
            return phase == 0 ? p : CGPoint(x: spot, y: floor)
        case .dustbunny:
            var poof = 0.0
            switch phase {
            case 0: p.x -= from * 200 * dt; if abs(p.x - s.pos.x) < 220 { next(); pet.start(.startle, 0.8); say(["A dust bunny!", "Get it!", "Something FLUFFY moved!"]); spot = clampX(p.x - from * .random(in: 160...300)) }
            case 1, 2, 3:
                if go(CGPoint(x: spot, y: floor), 170, dt), a > 1.2 { spot = clampX(p.x + (Bool.random() ? 1 : -1) * .random(in: 160...320)); next() }
                hold(1, p.x)
            case 4: hold(1, p.x); if abs(p.x - s.pos.x) < 28 || a > 6 { next(); pet.hop(80); Sound.shared.play(.boing) }
            default: poof = min(1, a); if a > 1.2 { stop(); pet.start(.happy, 1.2); say(["Got it! ...it was dust.", "I caught... fluff. Victory?", "Victory! Achoo."]); return nil }
            }
            p.y = floor; show(thing, HappenArt.dustbunny(a, left: phase == 0 ? from > 0 : spot < p.x, poof: poof), at: p); return p
        // MARK: Antics
        case .stare:
            switch phase {
            case 0: if at(0.3, dt) { feel(.dots, .flat, 6) }; if at(1.2, dt) { say(["...", "...do you see that?", "*stares*"]) }; if a > 6.5 { next(); pet.start(.startle, 1); pet.hop(70); feel(.wide, .gasp, 1.6, mark: .bang); Sound.shared.play(.eek); say(["NOPE.", "It moved. It MOVED.", "I'm leaving."]); hold(3, clampX(s.pos.x - from * 260)) }; return p
            default: if a > 3.5 { stop(); say(["...it was nothing. Probably.", "We don't talk about that spot.", "Okay. I'm fine. I'm fine."]) }; return nil
            }
        case .loaf:
            if phase == 0 { next(); pet.start(.habit(.loaf), 9); say(["Loaf mode :3", "I am a loaf now. Do not disturb the loaf.", "*tucks feet in*"]) }
            if a > 9.5 { stop() }; return nil
        case .knock:
            switch phase {
            case 0: pet.flip = from < 0; if at(1.6, dt) { say(["...", "*looks at you*", "*looks at the cup*"]) }; if a > 3.6 { next(); pet.squashV += 4; v.dx = from * 80 }
                show(thing, HappenArt.cup(tipped: false), at: p); return a < 1.6 || a > 3 ? p : nil
            case 1: p.x += v.dx * dt; if a > 0.35 { next(); Sound.shared.play(.crack); for _ in 0..<6 { pet.particles.append(Particle(kind: .drop, x: from * 30 + .random(in: -4...4), y: -6, vx: from * .random(in: 10...40), vy: -.random(in: 10...30), life: 0.7)) } }
                show(thing, HappenArt.cup(tipped: false), at: p); return p
            default: if at(0.6, dt) { pet.start(.giggle, 1.6); feel(.smug, .fang, 2.4); say(["I meant to do that.", "It was like that when I got here.", "No regrets."]) }; if a > 3 { puff(CGPoint(x: p.x, y: p.y + 6)); stop(); return nil }
                show(thing, HappenArt.cup(tipped: true), at: p); return p
            }
        case .mrrp:
            if phase == 0 { next(); Sound.shared.play(.chirp); pet.start(.purr, 2.6); if Bool.random() { pet.burst(.heart, 2, y: -36) } else { feel(.happy, .blep, 2.4) }; say(["mrrp?", "mrrp.", "prrrrr.", "mrrrow?"]) }
            if a > 3 { stop() }; return nil
        case .tail:
            if phase == 0 { next(); say(["Wait. Something's behind me.", "My glow! It's following me!", "Who's back there?!"]) }
            else if phase == 1 { if a > 0.8, every(0.2, dt) { pet.flip.toggle(); pet.squashV += 2 }; if a > 3.6 { next(); pet.start(.dizzy, 2.2); say(["Almost had it.", "It's too fast.", "I'll get it next time. I always say that."]) } }
            else if a > 2.4 { stop() }; return nil
        case .count:
            if at(0.2, dt) { say(["1... 2... 3..."]) }; if at(3, dt) { say(["4... 5... 6..."]) }
            if at(6, dt) { pet.start(.startle, 0.6); feel(.dots, .small, 2.2, mark: .what); say(["...what was I counting?", "...I forgot what I was counting.", "...7? Is it 7? Sure. 7."]) }
            if a > 8.5 { stop() }; return nil
        case .faces:
            let faces: [(String, Eyes, Mouth)] = [(">:3", .smug, .fang), (":D", .happy, .grin), ("owo", .wide, .small), ("^-^", .happy, .smile), (":0", .wide, .gasp), ("=w=", .squint, .smile), ("o3o", .open, .small), (":P", .wink, .blep)]
            if n == 0 || every(1.7, dt) { n += 1; pet.hop(26); if n <= 3 { let f = faces[(Int(seed * 8) + n * 3) % faces.count]; feel(f.1, f.2, 1.7); say([f.0]) } else if n == 4 { feel(.happy, .smile, 1.7, mark: .shine); say([":3"]) } else { pet.start(.happy, 1.4); say(["Perfect. ':3' is the one.", "Nailed it. :3 forever.", "That's my good side :3"]); stop() } }
            return nil
        // MARK: Round two: visitors and finds
        case .mouse:
            switch phase {
            case 0: if go(CGPoint(x: aside(70), y: floor), 220, dt) || a > 12 { next() }
            case 1: if at(1.2, dt) { pet.start(.startle, 0.8); feel(.squint, .frown, 2, mark: .anger); pet.flip = from < 0; say(["Hey! That's my crumb!", "A tiny thief!", "Excuse me. EXCUSE me."]) }; if a > 2.4 { next(); Sound.shared.play(.eek) }
            case 2: p.x += from * 260 * dt; hold(1, p.x - from * 30); if at(1.4, dt) { pet.start(.happy, 1); say(["...fine. Keep it. Little thief :3", "Too fast. Respect.", "Enjoy your crumb, tiny guy."]) }; if gone() || a > 10 { stop(); return nil }
            default: break
            }
            p.y = floor; show(thing, HappenArt.mouse(a, left: phase == 2 ? from < 0 : from > 0, crumb: phase == 2), at: p); return p
        case .bubble:
            let mid = CGPoint(x: s.pos.x, y: s.pos.y + s.head * 0.5)
            switch phase {
            case 0: p.y -= 70 * dt; p.x += (s.pos.x - p.x) * min(1, dt); if p.y <= mid.y + 10 || a > 12 { next(); Sound.shared.play(.boing); feel(.sparkle, .grin, 4); say(["I'm in a bubble!", "Wheee! Bubble me!", "Oh. Oh no. Oh this is GREAT."]) }; show(thing, HappenArt.bubble(a), at: p)
            case 1: pet.float = min(50, a * 14); p = CGPoint(x: s.pos.x, y: mid.y + pet.float * 2); show(big, { let c = PixelCanvas(130, 130); c.blit(HappenArt.bubble(a, r: 19), 45, 45); return c }(), at: p)
                if a > 5 { next(); big.hide(); Sound.shared.play(.pop); puff(p); pet.lift = pet.float; pet.float = 0; pet.start(.startle, 0.8) }
            default: if a > 1.2 { stop(); say(["...pop.", "Again! Again!", "I flew. Briefly."]); return nil }
            }
            return p
        case .fortune:
            switch phase {
            case 0: v.dy -= 1500 * dt; p.y += v.dy * dt; if p.y <= level { p.y = level; next(); Sound.shared.play(.tap); pet.flip = from < 0; feel(.sparkle, .small, 1.6); say(["A fortune cookie!", "Ooh. A cookie with a secret."]) }
            case 1: if at(1.4, dt) { pet.start(.sniff, 1.4) }; if a > 2.8 { next(); Sound.shared.play(.crack) }
            case 2: if at(0.8, dt) { say(["\"You will find a sock.\"", "\"Someone near you is very cute.\" ...it's me.", "\"Today is a good day for snacks.\"", "\"Your lucky number is :3\"", "\"A nap is in your future.\"", "\"Look behind you.\" ...nope. Not doing that.", "\"Help, I'm stuck in a cookie factory.\" ...oh no."]) }
                if a > 4 { next(); pet.start(.eat(.toast), 1.7); Sound.shared.play(.eat); store.s.food = min(100, store.s.food + 3) }
            default: if a > 1.8 { stop(); return nil }
            }
            if phase < 3 { show(thing, HappenArt.fortune(open: phase >= 2), at: p) } else { thing.hide() }; return p
        // MARK: Moments
        case .puddle:
            switch phase {
            case 0: hold(6, p.x); if abs(s.pos.x - p.x) < 8 || a > 6 { next(); say(["A puddle!", "Puddle. Must jump.", "Rain's best gift."]) }
            default: if every(1.1, dt), n < 3 { n += 1; pet.hop(70); Sound.shared.play(.squelch); for _ in 0..<8 { pet.particles.append(Particle(kind: .drop, x: .random(in: -14...14), y: -4, vx: .random(in: -50...50), vy: -.random(in: 20...60), life: 0.8)) } }
                if a > 4.2 { stop(); pet.start(.happy, 1.4); say(["Soggy. Worth it.", "SPLASH. Hehe.", "My feet are wet. Worth it."]); return nil }
            }
            show(thing, HappenArt.puddle(a, splash: phase == 1 ? (a.truncatingRemainder(dividingBy: 1.1)) : 0), at: CGPoint(x: p.x, y: level)); return p
        case .snowangel:
            switch phase {
            case 0: next(); pet.start(.splat, 3); Sound.shared.play(.thud); spot = s.pos.x
            case 1: if a > 3 { next(); pet.hop(50); say(["Snow angel! ...it's more of a snow blob.", "Look! It's me! In snow!", "Brrr. Art is suffering."]) }
            default: if a > 5 { stop(); return nil }
            }
            if phase >= 1 { show(thing, HappenArt.snowangel(), at: CGPoint(x: spot, y: level)) }; return nil
        case .breeze:
            p.x -= from * 420 * dt
            if gone(), (from > 0 ? p.x < s.frame.minX : p.x > s.frame.maxX) { n += 1; p.x = from > 0 ? s.frame.maxX + 30 : s.frame.minX - 30; p.y = s.pos.y + s.head * .random(in: 0.3...1.2) }
            if phase == 0, at(0.5, dt) { pet.start(.startle, 0.8); say(["Whoa, WINDY!", "Hold onto something!", "The wind's trying to steal me!"]) }
            if n == 2, abs(p.x - s.pos.x) < 20, phase == 0 { next() }
            if phase == 1 { p = CGPoint(x: s.pos.x + (pet.flip ? -8 : 8), y: s.pos.y + s.head * 0.55); if at(0.2, dt) { pet.start(.dizzy, 2); feel(.squint, .wobble, 2.4, mark: .huff); say(["Mmf. Leaf.", "There's a leaf on my face. I live here now.", "...help."]) }; if age > 2.6 { phase = 2; age = 0; was = -1 } }
            if phase == 2 { p.x -= from * 200 * dt; p.y += 120 * dt; if age > 2 { stop(); return nil } }
            show(thing, HappenArt.leaf(clock, [0xE5483A, 0xF2A24B, 0x66B155, 0xD3A046][n % 4]), at: p); return p
        case .sunbeam:
            let fade = min(1, a / 2, max(0, 13 - a) / 2)
            if at(1.5, dt) { pet.start(.purr, 9); say(["Sunbeam. Mine. :3", "*flops into the warm bit*", "Ahh. Solar powered."]) }
            if a > 13 { stop(); say(["It moved. The sun moved my sunbeam.", "Fully charged."]); return nil }
            show(big, HappenArt.sunbeam(fade), at: CGPoint(x: s.pos.x - 10, y: s.pos.y + 120)); return nil
        case .icecream:
            if at(0.3, dt) { say(["Ice cream! On a hot day!", "A cone! For me? For ME."]) }
            if every(1.6, dt), n < 3 { n += 1; pet.start(.eat(.pudding), 1.2); Sound.shared.play(.eat) }
            if n == 3, at(5.2, dt) { pet.start(.startle, 1); feel(.squint, .wobble, 1.8, mark: .sweat); store.s.food = min(100, store.s.food + 4); say(["BRAIN FREEZE.", "Cold cold cold cold! Worth it.", "Ice cream on a hot day. Perfect."]) }
            if a > 6.5 { stop(); return nil }
            show(thing, HappenArt.icecream(n), at: p); return nil
        case .cocoa:
            if at(0.6, dt) { say(["Cocoa! For the cold!", "Ooh, something warm."]) }; if every(2.4, dt), n < 2 { n += 1; pet.start(.eat(.hotcocoa), 1.6); Sound.shared.play(.eat) }
            if at(6, dt) { pet.start(.purr, 2.5); store.s.food = min(100, store.s.food + 3); say(["Warm all the way to my wick.", "Marshmallow moustache. Don't look.", "Cosy level: maximum."]) }
            if a > 8.5 { puff(p); stop(); return nil }
            show(thing, HappenArt.cocoa(a), at: p); return nil
        case .sunrise:
            if phase == 0 { next(); pet.start(.habit(.yawn), 3.8); sparkle(8, 0xFFD27A, y: -50); say(["Good morning! ...five more minutes.", "Morning! I made the sun come up. You're welcome.", "*yaaawn* Hi. Hello. Morning."]) }
            if a > 3.5 { stop() }; return nil
        case .lunch:
            switch phase {
            case 0: if a < dt * 2 { Sound.shared.play(.squelch); say(["*grumble* Is it lunch? It feels like lunch.", "My tummy says it's lunchtime.", "Lunch? Lunch. LUNCH."]) }; if a > 2 { v.dy -= 1500 * dt; p.y += v.dy * dt; if p.y <= level { p.y = level; next(); Sound.shared.play(.tap) } }
            case 1: if a > 1 { next(); pet.start(.eat(.toast), 1.7); Sound.shared.play(.eat); store.s.food = min(100, store.s.food + 5) }
            default: if a > 2 { stop(); say(["Sky sandwich. Five stars.", "Lunch: had. Nap: next."]); return nil }
            }
            if phase < 2 { show(thing, HappenArt.sandwich(), at: p) } else { thing.hide() }; return p
        case .latenight:
            if phase == 0 { next(); pet.start(.purr, 4); feel(.sleepy, .yawn, 2.5); say(["It's really late. You should sleep. ...I'll stay up with you.", "*yawns* I'm not sleepy. You're sleepy.", "The whole computer's asleep except us."]) }
            if every(1.4, dt) { pet.particles.append(Particle(kind: .zed, x: 10, y: -40, vx: 4, vy: -12, life: 1.8, color: 0xCDEFFF)) }
            if a > 6 { stop() }; return nil
        case .weekend:
            if phase == 0 { next(); pet.hop(80); Sound.shared.play(.done); feel(.sparkle, .grin, 2.5); for _ in 0..<18 { pet.particles.append(Particle(kind: .crumb, x: .random(in: -30...30), y: -70, vx: .random(in: -40...40), vy: .random(in: -40...10), life: 1.4, color: JokeArt.hues.randomElement()!)) }; say(["It's the weekend! Do something fun later.", "WEEKEND. Let's do nothing. Together.", "Saturday energy! Or Sunday. Whichever."]) }
            if a > 3 { stop() }; return nil
        case .howl:
            if at(1.5, dt) { pet.hop(40); Sound.shared.play(.tone(3)); feel(.closed, .gasp, 2); say(["Awoooo... is that how it goes?", "Aroo?", "Full moon! I feel... a bit wolfy."]) }
            if a > 9 { stop(); return nil }
            show(big, HappenArt.moon(green: false, alpha: min(1, a / 2, max(0, 9 - a))), at: CGPoint(x: s.pos.x + from * 120, y: min(s.frame.maxY - 90, s.pos.y + 330))); return CGPoint(x: s.pos.x + from * 120, y: s.pos.y + 330)
        case .doodle:
            switch phase {
            case 0: if at(0.5, dt) { say(["*looks around*", "...is anyone watching?"]) }; if a > 2.5 { next(); Sound.shared.play(.tick) }; return nil
            case 1: show(thing, HappenArt.doodle(a / 2), at: p); if a > 2.2 { next(); pet.start(.giggle, 1.6); feel(.wink, .fang, 2.4); say(["Don't tell anyone.", "Art. On your screen. You're welcome.", "It's a self portrait."]) }; return p
            default: if a < 6 { show(thing, HappenArt.doodle(1), at: p) } else { stop(); return nil }; return a < 2 ? p : nil
            }
        case .cloudshapes:
            p.x -= from * 70 * dt
            let shape = Int(seed * 3)
            if at(4, dt) { say([["That one looks like a fish.", "A cloud fish! Swimming in the sky."], ["Ooh, that one's a bunny!", "Cloud bunny. Hop hop."], ["That one's a cat. Like me. Kind of.", "A cloud kitty! Hi!"]][shape]) }
            if at(12, dt) { say(["*sigh* I could watch clouds all day.", "What do you think that one is?"]) }
            if gone() && a > 5 || a > 50 { stop(); return nil }
            show(big, HappenArt.cloud(shape, alpha: min(0.9, a / 2)), at: p); return p
        case .paperheart:
            let m = NSEvent.mouseLocation
            switch phase {
            case 0: if a < dt * 2 { p = CGPoint(x: s.pos.x, y: s.pos.y + s.head * 0.6); pet.start(.happy, 1.6); feel(.heart, .smile, 3.5, mark: .love); say(["I made you something.", "This is for you.", "I folded it myself. It took ages."]) }; if a > 1.4 { next() }
            case 1: if go(m, 200, dt) || a > 8 { next(); Sound.shared.play(.chirp) }
            default: p = m; if a > 2.2 { stop(); return nil }
            }
            show(thing, HappenArt.paperheart(a), at: p); return p
        // MARK: Winks
        case .hiddenhour:
            let fade = min(1, a / 2, max(0, 14 - a) / 2), q = CGPoint(x: s.pos.x - from * 110, y: min(s.frame.maxY - 90, s.pos.y + 320))
            if at(1.5, dt) { pet.start(.startle, 0.8); feel(.wide, .small, 2, mark: .what); say(["...did the clock just stop?", "Why's the moon green?", "Everything went so quiet."]) }
            if at(7, dt) { pet.start(.crouch, 3); feel(.teary, .wobble, 3, mark: .sweat); say(["I don't like this hour. It feels hidden.", "Shh. Something's out there. Probably.", "Stay close to my light."]) }
            if every(0.4, dt) { sparkle(1, 0xB8F07A, y: -.random(in: 0...60)) }
            if a > 14 { stop(); say(["...12:01. Huh. Must've been nothing.", "And we're back. Weird."]); return nil }
            show(big, HappenArt.moon(green: true, alpha: fade), at: q); return q
        case .tarot:
            switch phase {
            case 0: p.y -= 90 * dt; p.x = s.pos.x + from * 40 + sin(a * 2.4) * 20; if p.y <= level + 10 || a > 12 { p.y = level + 6; next(); n = Int(seed * 8); pet.flip = from < 0; say(["A card fell out of the sky.", "Ooh. A mysterious card."]) }
            case 1: if a > 1.6 { next(); Sound.shared.play(.chirp) }
            case 2: if at(1.2, dt) { pet.start(.happy, 1.4); feel(.sparkle, .grin, 2.4); say([["The Fool. Every journey starts with one. Hi.", "The Magician! I knew I had powers.", "The Lovers. It's about you and me, obviously.", "The Chariot. Vroom vroom.", "Strength! *flexes* I don't have arms.", "The Star. Hope! I like this one.", "The Moon. Mysterious. Like me.", "The Sun! Warm and bright. Like me."][n]]) }
                if a > 5 { puff(p); stop(); return nil }
            default: break
            }
            show(thing, HappenArt.tarot(n, turn: phase == 2 ? min(1, a * 1.5) : 0), at: p); return p
        case .bluedoor:
            switch phase {
            case 0: pet.flip = from < 0; if at(0.8, dt) { say(["A blue door? Out here?", "Where did THAT come from?", "...hello?"]) }; if a > 2.6 { next(); Sound.shared.play(.knock) }
            case 1: if a > 1.6 { next(); Sound.shared.play(.tone(5)); spot = 0 }
            case 2: let q = CGPoint(x: p.x + sin(a * 2) * 40 - from * a * 12, y: p.y + 30 + a * 14 + cos(a * 3) * 10); show(extra, HappenArt.butterfly(a), at: q)
                if at(1, dt) { say(["Nobody home. Just a butterfly.", "A blue butterfly. It looked at me like it knew me.", "...I feel like I've been somewhere. Weird."]) }
                if a > 6 { next(); extra.hide() }
            default: if a > 1 { puff(CGPoint(x: p.x, y: p.y + 10)); stop(); return nil }
            }
            show(thing, HappenArt.door(open: phase == 2 ? min(1, a) : phase == 3 ? max(0, 1 - a * 2) : 0), at: CGPoint(x: p.x, y: p.y + 2)); return p
        case .telly:
            if every(0.5, dt) { Sound.shared.play(.tick) }
            if at(1, dt) { pet.flip = from < 0; say(["A telly? It's just static.", "Who leaves a TV out in the rain?", "...why is it on?"]) }
            if at(5, dt) { pet.start(.startle, 1); pet.hop(50); feel(.wide, .gasp, 2.4, mark: .bang); say(["...is that ME? On the telly?", "There's a me in there. I'm not going in.", "Nope. Nope nope. Channel off."]) }
            if a > 9.5 { puff(CGPoint(x: p.x, y: p.y + 10)); stop(); return nil }
            show(thing, HappenArt.telly(a, showing: a > 4.5 && a < 8 ? 1 : 0), at: p); return p
        case .gang:
            let sp = [thing, extra, more], spots = [-56.0, 52, -30], sides = [1.0, -1, -1]
            switch phase {
            case 0:
                for i in 0..<3 { let x = s.pos.x + spots[i] + sides[i] * max(0, 900 - a * 300); show(sp[i], HappenArt.dustbunny(a + Double(i), left: sides[i] > 0), at: CGPoint(x: x, y: floor)) }
                if at(2.2, dt) { pet.start(.startle, 1); say(["Uh oh. A whole gang.", "Three of them?!", "Okay. Okay. I can take three."]) }
                if a > 4 { next(); pet.hop(90); Sound.shared.play(.jump); say(["One more!", "All together now!", "Here I come!"]) }
            case 1:
                for i in 0..<3 { sp[i].hide() }
                if every(0.15, dt) { Sound.shared.play([Sound.Cue.tap, .thud, .boing].randomElement()!); for _ in 0..<4 { pet.particles.append(Particle(kind: .smoke, x: .random(in: -30...30), y: -.random(in: 0...40), vx: .random(in: -30...30), vy: -.random(in: 5...30), life: 0.7, color: 0xD7D3E3)) }; sparkle(2, 0xFFFFFF, y: -.random(in: 10...50)); pet.flip.toggle() }
                if a > 2.6 { next(); pet.start(.happy, 1.8); sparkle(10, 0xFFD74F) }
            default: if at(0.4, dt) { feel(.smug, .fang, 2.4, mark: .shine); say(["...too easy :3", "And stay swept!", "Flawless. Dusty, but flawless."]) }; if a > 2.5 { stop(); return nil }
            }
            return nil
        case .awaken:
            let fade = phase == 2 ? min(1, a / 1.5) : phase == 3 ? max(0, 1 - a / 2) : 0, card = CGPoint(x: s.pos.x, y: s.pos.y + s.head + 40)
            switch phase {
            case 0: if at(0.5, dt) { pet.start(.crouch, 2); say(["...", "Something's... coming?", "I feel weird. Glowy weird."]) }; show(thing, HappenArt.tarot(0, turn: 0), at: CGPoint(x: card.x, y: card.y + sin(a * 2) * 4)); if a > 3 { next() }
            case 1: thing.hide(); if a < dt * 2 { Sound.shared.play(.crack); for _ in 0..<14 { pet.particles.append(Particle(kind: .spark, x: .random(in: -10...10), y: -60, vx: .random(in: -60...60), vy: .random(in: -60...20), life: 1, color: 0x8FB0FF)) } }; if a > 0.6 { next(); Sound.shared.play(.evolve) }
            case 2: if at(1.6, dt) { pet.start(.happy, 2); feel(.sparkle, .grin, 4, mark: .shine); say(["Thou art... me? I art thou? I'm not sure how this goes.", "Is that... me? But tall? And on fire?", "Hello, big me."]) }; if a > 6 { next() }
            default: if at(0.5, dt) { _ = store.recall("awaken", "awakening"); say(["That was really cool and I don't know what it was.", "...did you see that too?"]) }; if a > 2.2 { stop(); return nil }
            }
            if phase >= 2 { show(big, HappenArt.spirit(a, alpha: fade), at: CGPoint(x: s.pos.x, y: s.pos.y + 110)) }; return card
        case .bondup:
            let q = CGPoint(x: s.pos.x, y: s.pos.y + s.head + 36 + min(20, a * 10))
            if at(0.3, dt) { Sound.shared.play(.done); pet.burst(.heart, 4, y: -40) }
            if at(1.2, dt) { pet.start(.purr, 2.5); feel(.heart, .grin, 3, mark: .love); say(["I feel like we just got closer.", "Our bond grew! I felt it. Right here. In my glow.", "Rank up! ...of what? Us, I think."]) }
            if a > 5 { stop(); return nil }
            show(thing, HappenArt.bondcard(min(5, max(1, Int(store.s.bond / 20))), t: a), at: q); return q
        // MARK: Once in a blue moon
        case .glitch:
            if at(0.2, dt) { Sound.shared.play(.crack); feel(.dots, .flat, 3) }
            if a < 1.4, Int(a * 9) % 3 != 0 { show(big, HappenArt.glitch(a), at: CGPoint(x: s.pos.x, y: s.pos.y + 60)) } else { big.hide() }
            if at(2.4, dt) { pet.start(.startle, 0.8); say(["...did you see that? The pixels went weird.", "Glitch in the desktop. Don't tell anyone.", "Must've been a cosmic ray. They happen!"]) }
            if a > 6 { stop(); return nil }; return CGPoint(x: s.pos.x, y: s.pos.y + 60)
        case .comet:
            if a < dt * 2 { p = CGPoint(x: from > 0 ? s.frame.maxX + 140 : s.frame.minX - 140, y: s.frame.maxY - 140) }
            p.x -= from * 55 * dt; p.y -= 6 * dt
            if at(2.5, dt) { feel(.sparkle, .gasp, 3); say(["A comet! They only come by every few hundred years!", "Look up! A COMET!", "Is that a comet? It's a comet. Did you SEE that?!"]) }
            if at(10, dt) { say(["See you in a few hundred years, comet.", "I'll remember this forever."]) }
            if gone() && a > 5 || a > 70 { stop(); return nil }
            show(big, HappenArt.comet(a, left: from > 0), at: p); return p
        case .rubberduck:
            if a < dt * 2 { p = CGPoint(x: from > 0 ? s.frame.maxX + 30 : s.frame.minX - 30, y: s.pos.y + s.head + 90) }
            p.x -= from * 110 * dt; p.y += sin(a * 2) * 20 * dt
            if every(1.8, dt) { Sound.shared.play(.parp(1)) }
            if at(2, dt) { feel(.wide, .small, 2.5, mark: .what); say(["A rubber duck. Flying. Sure. Why not.", "Quack? QUACK?", "Where's it going? Who's driving?"]) }
            if gone() && a > 3 || a > 40 { stop(); return nil }
            show(thing, HappenArt.rubberduck(a, left: from > 0), at: p); return p
        case .lostballoon:
            if a < dt * 2 { p = CGPoint(x: s.pos.x + from * 90, y: s.pos.y + 10) }
            p.y += 45 * dt; p.x += sin(a * 0.8) * 14 * dt
            if at(2, dt) { feel(.teary, .wobble, 2.5); say(["Someone lost their balloon...", "Come back, balloon! ...it's not coming back.", "Bye, balloon. Say hi to the clouds."]) }
            if p.y > s.frame.maxY + 40 || a > 40 { stop(); return nil }
            show(thing, HappenArt.balloon(a), at: p); return p
        case .doublerainbow:
            let fade = min(1, a / 2, max(0, 18 - a) / 2)
            if at(1.5, dt) { pet.start(.happy, 2); pet.hop(70); feel(.sparkle, .gasp, 3, mark: .bang); say(["DOUBLE RAINBOW. All the way across!", "Two rainbows! What does it MEAN?", "Double rainbow! Two! Even better!"]) }
            if a > 18 { stop(); return nil }
            show(big, { let c = PixelCanvas(130, 130); c.blit(HappenArt.rainbow(fade), 0, 0); c.blit(HappenArt.rainbow(fade * 0.55), 0, -16); return c }(), at: CGPoint(x: s.pos.x, y: s.pos.y + 120)); return CGPoint(x: s.pos.x, y: s.pos.y + 220)
        // MARK: Little bits
        case .sneezes, .stretch, .echo, .hum, .statue, .zoomies, .spin, .ponder, .sniff, .hide, .bow, .rehearse, .sigh, .tiptoe, .stomp,
             .stargaze, .raindrops, .snowflakes, .foghorn, .shiver, .heatwave, .elevenses, .bedtime, .friday, .monday: return bits(h, dt)
        // MARK: Chance moments
        case .wish, .palindrome, .mirrortime, .leet, .countup, .sametime, .noon, .teatime, .twosday, .devday, .doubleday, .onrepeat, .songmatch, .longsong, .shortsong, .streak, .pats, .marathon:
            let sign = CGPoint(x: s.pos.x, y: s.pos.y + s.head + 50), k = n
            if phase == 0 { next()
                switch h {
                case .wish: feel(.closed, .smile, 3.5, mark: .shine); pet.start(.purr, 3); say(["11:11! Make a wish! *squeezes eyes shut*", "11:11. Quick, wish! I'm wishing. Shh.", "It's 11:11! Everybody wish!"])
                case .palindrome: feel(.sparkle, .small, 2); say(["\(detail). Same backwards! The clock's showing off.", "\(detail). Read it backwards. Go on. Spooky.", "Palindrome o'clock: \(detail)."])
                case .mirrortime: feel(.wide, .small, 2); say(["\(detail). Mirror hour! Someone's thinking about you. Probably me.", "\(detail)! The hour and minute match. I love when that happens."])
                case .leet: feel(.smug, .fang, 3); say(["13:37. Elite o'clock.", "It's 13:37. I'm very elite right now.", "13:37. Only the coolest lanterns notice this."])
                case .countup: pet.hop(30); say(["1, 2, 3, 4! The clock counted for me.", "12:34. In order! Satisfying.", "One two three four! Clock's doing a countdown. Count up."])
                case .sametime: feel(.sparkle, .grin, 2); say(["\(detail)! All the same number! That's lucky. I decided.", "\(detail). Triple digits. I'm making a wish just in case."])
                case .noon: feel(.squint, .flat, 3); say(["High noon.", "It's high noon. ...nobody's here for a showdown. Good.", "Noon. The sun's right on top of us."])
                case .teatime: pet.start(.habit(.tea), 12); say(["Four o'clock. Tea time! *pinky out*", "It's tea time. I don't make the rules."])
                case .twosday: pet.hop(50); say(["It's 2/22! Twosday! Everything twice. Twice!", "2/22. So many twos. Too many twos."])
                case .devday: feel(.smug, .grin, 2); say(["Day 256 of the year! Programmers' Day. I found a semicolon.", "It's the 256th day. A very round number. In binary."])
                case .doubleday: say(["It's \(detail)! The month and the day match!", "\(detail). Double date! Not that kind. The calendar kind."])
                case .onrepeat: feel(.heart, .smile, 3, mark: .love); say(["That's \(k) times in a row. On repeat! Respect.", "Again! \(k) plays! This song is ours now.", "We've heard this \(k) times. I'm not complaining. I'm vibing."])
                case .songmatch:
                    switch detail {
                    case "moon": feel(.sparkle, .small, 2); say(["A song about the moon. At night. Perfect timing.", "Moon song! Look up!"])
                    case "rain+": feel(.wide, .grin, 2); say(["It's raining in the song AND outside!", "The song's raining. The sky's raining. Coincidence?"])
                    case "rain": say(["This song's all rainy. My glow's getting damp.", "Rain song. *puts on imaginary hood*"])
                    case "cat": feel(.happy, .blep, 3); say(["A song about cats?! I was BORN for this song.", "This song's about my people.", "Meow. Sorry. The song made me."])
                    case "star": sparkle(12, 0xFFE27A, y: -40); say(["Star song! *twinkles*", "This one's about stars. I'm basically a star."])
                    case "dance": pet.start(.trick(.dance, true), 3); say(["This song says DANCE. So I must.", "It literally says dance. I'm doing it."])
                    case "sleep": pet.start(.habit(.yawn), 3.8); say(["A sleepy song at bedtime... *yawns*", "Lullaby? Okay. Just resting my eyes."])
                    case "snow": pet.start(.shiver, 1.6); say(["Snowy song! Brr.", "This song is cold. I'm cold now."])
                    default: feel(.smug, .grin, 2.5, mark: .shine); say(["This song is about me. Glowing. Obviously.", "A song about light! Finally, some representation."])
                    }
                case .longsong: say(["This song is \(k) minutes long. Epic. I'm getting a snack.", "Still going! \(k) minutes! Prog rock? Prog rock.", "This song is longer than my last nap."])
                case .shortsong: feel(.wide, .gasp, 1.6); say(["That was it?! \(k) seconds?", "Blink and you miss it! What a tiny song.", "Short and sweet. Like me."])
                case .streak: pet.burst(.heart, 4, y: -40); if k >= 30 { for _ in 0..<18 { pet.particles.append(Particle(kind: .crumb, x: .random(in: -30...30), y: -70, vx: .random(in: -40...40), vy: .random(in: -40...10), life: 1.4, color: JokeArt.hues.randomElement()!)) } }
                    Sound.shared.play(.done); feel(.heart, .grin, 3, mark: .love); say(["\(k) days in a row together. I'm counting.", "That's \(k) days running you've come to see me. I'm counting.", "Day \(k) of us! Streak!"])
                case .pats: pet.burst(.heart, 6, y: -40); Sound.shared.play(.gift); feel(.heart, .smile, 3, mark: .love); say(["That's \(k) head pats. I keep a list.", "\(k) pats! My head is very well patted.", "Pat number \(k)! A milestone!"])
                default: pet.start(.habit(.stretch), 2.8); say(["We've been at this \(k) hours. Stretch with me?", "\(k) hours together today. Drink some water! For me.", "\(k) hours! Remember to blink."])
                }
            }
            let card: PixelCanvas? = switch h {
                case .wish, .palindrome, .mirrortime, .leet, .countup, .sametime, .noon, .teatime: HappenArt.lcd(h == .leet ? "13:37" : h == .countup ? "12:34" : h == .noon ? "12:00" : detail, t: a)
                case .twosday: HappenArt.calendar(22); case .devday: HappenArt.calendar(256); case .streak: HappenArt.calendar(k)
                case .doubleday: HappenArt.lcd(detail, t: a, color: 0xFFD74F); case .onrepeat: HappenArt.lcd("X\(k)", t: a, color: 0xFF9DB4); case .pats: HappenArt.lcd("\(k)", t: a, color: 0xFF9DB4)
                default: nil
            }
            if h == .wish, every(0.3, dt) { sparkle(2, 0xFFF4C8, y: -.random(in: 20...70)) }
            if a > (h == .teatime ? 12 : 5) { stop(); return nil }
            if let card, a < 4.5 { show(big, card, at: CGPoint(x: sign.x, y: sign.y + min(10, a * 20))); return sign }; big.hide(); return nil
        }
    }

    /// The little bits: things he does with himself, and small moments that suit the weather or the hour. No new pictures, just him.
    private func bits(_ h: Happening, _ dt: Double) -> CGPoint? {
        let s = st, a = age
        func note() { pet.particles.append(Particle(kind: .note, x: .random(in: -12...12), y: -44, vx: .random(in: -10...10), vy: -22, life: 1.6, color: 0xFFE27A)) }
        switch h {
        case .sneezes:
            if at(0.1, dt) || at(2.7, dt) || at(5.3, dt) { pet.start(.habit(.sneeze), 2.4) }
            if at(2.5, dt) { say(["One.", "Achoo. That's one.", "Bless me."]) }
            if at(5.1, dt) { say(["Two.", "And again.", "Bless me again."]) }
            if at(7.9, dt) { feel(.dizzy, .wobble, 2.2, mark: .sweat); say(["Three. That's a record. I'm counting.", "Three sneezes. Someone's talking about me.", "...I think that's all of them. Hold on.", "Three! Personal best."]) }
            if a > 10.5 { stop() }; return nil
        case .stretch:
            if at(0.2, dt) { pet.start(.habit(.stretch), 2.8); say(["*stretches* Mmmnnnngh.", "*big stretch*", "Hnnnng. Stretch."]) }
            if at(3.2, dt) { pet.hop(30); feel(.happy, .smile, 2.2, mark: .shine); say(["I'm 2 pixels taller now. I measured.", "Something clicked. A good click, I think.", "Every bit of me has been stretched. Even my glow."]) }
            if a > 5.5 { stop() }; return nil
        case .echo:
            if at(0.4, dt) { say(["Hello?"]) }
            if at(2, dt) { feel(.wide, .small, 1.8, mark: .what); say(["...hello?"]) }
            if at(3.6, dt) { say(["...hello..."]) }
            if at(5.4, dt) { pet.start(.giggle, 1.6); say(["There's another me in here. He copies everything.", "Your desktop has an echo. Good to know.", "I said hello three times. Two of them weren't me."]) }
            if a > 8 { stop() }; return nil
        case .hum:
            if at(0.2, dt) { feel(.closed, .small, 5); say(["Hm hm hmm.", "Hmm hmm hm hmmm.", "Dum de dum."]) }
            if every(0.7, dt), a < 5 { note() }
            if at(5.4, dt) { say(["That was a song. About toast.", "I wrote that. Just now. It's a banger.", "That one's called 'Hm'. Track one.", "Thank you. I'll take requests. I only know that one."]) }
            if a > 7.5 { stop() }; return nil
        case .statue:
            if at(0.2, dt) { feel(.dots, .flat, 6.4); say(["I'm a statue now. Don't look.", "*freezes*", "Statue. Very still. Very art."]) }
            if at(6.6, dt) { pet.start(.dizzy, 1.6); pet.squashV += 4; say(["*wobbles* That still counts.", "Six seconds. A museum would take me.", "I blinked. Start again. ...no."]) }
            if a > 8.5 { stop() }; return nil
        case .zoomies:
            switch phase {
            case 0: if at(0.1, dt) { feel(.wide, .grin, 2, mark: .bang); say(["ZOOMIES.", "Oh no. I've got to run.", "Something's happening to my legs."]) }
                if a > 0.8 { next(); n = 0; spot = clampX(s.pos.x + from * .random(in: 260...420)); hold(4, spot) }
            case 1: if abs(s.pos.x - spot) < 10 || a > 4 {
                    n += 1
                    if n < 4 { spot = clampX(s.pos.x + (n % 2 == 1 ? -from : from) * .random(in: 260...420)); hold(4, spot); age = 0; was = -1; pet.hop(40) } else { next(); pet.start(.dizzy, 2) }
                }
            default: if at(0.6, dt) { say(["...I don't know why I did that.", "Done. That's out of my system.", "Four laps. I'm counting. I'm also puffed."]) }; if a > 3 { stop() }
            }
            return nil
        case .spin:
            if phase == 0 { next(); say(["Watch this.", "Watch. Are you watching?", "I've been practising."]) }
            else if phase == 1 { if a > 0.9, every(0.12, dt) { pet.flip.toggle() }; if a > 2.6 { next(); sparkle(8, 0xFFE27A, y: -40); pet.start(.dizzy, 2); say(["A spin. Did you see it? I'll do another.", "Nailed it. The room's still going.", "I did a spin. You missed it. Again.", "That was three spins. Maybe four. I lost count."]) } }
            else if a > 2.6 { stop() }; return nil
        case .ponder:
            if at(0.2, dt) { feel(.squint, .flat, 4, mark: .what); say(["Hm.", "Hmm. Hm.", "*thinks very hard*"]) }
            if at(4.4, dt) { pet.start(.startle, 0.6); feel(.wide, .gasp, 1.4, mark: .bang); say(["Oh!", "I've got it!"]) }
            if at(6, dt) { feel(.dots, .small, 2); say(["...no. It's gone.", "It was about soup. That's all I've got.", "I forgot it. It was a good one.", "Never mind. It was about Tuesdays."]) }
            if a > 8.5 { stop() }; return nil
        case .sniff:
            switch phase {
            case 0: next(); pet.start(.sniff, 2); say(["*sniff sniff*", "I smell something.", "Hold on. Sniffing."])
            case 1: if a > 2.2 { next(); spot = clampX(s.pos.x + from * .random(in: 90...180)); hold(4, spot) }
            case 2: if abs(s.pos.x - spot) < 10 || a > 4 { next(); pet.start(.sniff, 2) }
            default: if at(2.2, dt) { feel(.squint, .small, 2.2); say(["Something was here. Smells like Tuesday.", "Toast. Someone had toast here. Weeks ago.", "The trail goes cold. Very cold. It's a pixel.", "Oh. That's just me. I smell like me."]) }; if a > 4.6 { stop() }
            }
            return nil
        case .hide:
            if at(0.1, dt) { pet.start(.crouch, 3.8); feel(.closed, .small, 3.8); say(["You can't see me.", "I'm hiding. Don't look.", "*hides* I'm a rock now."]) }
            if at(4, dt) { pet.hop(70); Sound.shared.play(.boing); feel(.sparkle, .grin, 2); say(["Boo.", "BOO. Got you.", "Found me. Well done."]) }
            if a > 6 { stop() }; return nil
        case .bow:
            if at(0.2, dt) { pet.hop(30); say(["Thank you. Thank you.", "*bows*", "No applause, please. Okay, some."]) }
            if at(0.6, dt) { pet.start(.crouch, 1.4) }
            if at(2.4, dt) { feel(.smug, .smile, 2.4, mark: .shine); say(["I didn't do anything. Still deserved it.", "I'll be here all week. All weeks, actually.", "Same time tomorrow. Bring snacks."]) }
            if a > 5 { stop() }; return nil
        case .rehearse:
            let tries = ["Hello.", "No. HELLO.", "Greetings, friend.", "...hi."]
            if n < tries.count, n == 0 && a > 0.2 || every(1.8, dt) { n += 1; pet.hop(20); say([tries[n - 1]]) }
            if at(8, dt) { feel(.happy, .smile, 2); say(["Okay. I'm ready for the next time someone says hi.", "Practising hello. You never know who's coming.", "I'm going with '...hi'. It's very me."]) }
            if a > 10 { stop() }; return nil
        case .sigh:
            if at(0.2, dt) { pet.squashV -= 4; feel(.closed, .flat, 2.4); say(["*big sigh*", "Hhhhhhhh.", "*sighs dramatically*"]) }
            if at(3, dt) { feel(.happy, .smile, 2); say(["Just felt like it.", "No reason. Good sigh, that.", "All the air's out now. Fresh air coming in.", "Contented sigh. The good kind."]) }
            if a > 5 { stop() }; return nil
        case .tiptoe:
            switch phase {
            case 0: next(); feel(.squint, .small, 6); say(["*tiptoes* Shh.", "Sneaking. Very quietly. Shh.", "Nobody's watching. Good."]); spot = clampX(s.pos.x + from * .random(in: 120...240)); hold(7, spot)
            case 1: if every(0.6, dt) { pet.squashV += 1.5 }; if abs(s.pos.x - spot) < 10 || a > 7 { next() }
            default: if at(0.4, dt) { feel(.smug, .smile, 2, mark: .shine); say(["Nobody saw. Perfect.", "I'm over here now. Nobody knows how.", "Mission complete. There wasn't a mission."]) }; if a > 3 { stop() }
            }
            return nil
        case .stomp:
            if at(0.2, dt) || at(0.8, dt) || at(1.4, dt) { pet.hop(24); Sound.shared.play(.thud); pet.squashV -= 3 }
            if at(0.2, dt) { feel(.squint, .frown, 3.4, mark: .anger); say(["*stomp stomp stomp*", "Hmph. Stomping.", "I'm stomping. Don't mind me."]) }
            if at(3.6, dt) { feel(.closed, .flat, 2, mark: .huff); say(["There. Better.", "That's three stomps. I feel slightly better.", "Okay. Stomping's done. Still cross, but quieter."]) }
            if a > 6 { stop() }; return nil
        // Moments
        case .stargaze:
            if every(0.5, dt), a < 8 { pet.particles.append(Particle(kind: .spark, x: .random(in: -70...70), y: -.random(in: 90...160), vx: 0, vy: 0, life: .random(in: 1.2...2.4), color: 0xFFF4C8)) }
            if at(0.4, dt) { feel(.sparkle, .small, 7); say(["Stars. Let me count them.", "1... 2... 3...", "Clear night. Counting time."]) }
            if at(4.5, dt) { say(["11... 12... that one's moving. Plane.", "26... 27... I counted that one twice.", "40... 41..."]) }
            if at(8.5, dt) { pet.start(.purr, 2); say(["41 stars. Then one blinked and I had to start again.", "Lots. The number is lots.", "I've named one after you. The bright one. Obviously."]) }
            if a > 11 { stop() }; return CGPoint(x: s.pos.x, y: s.pos.y + 400)
        case .raindrops:
            if every(0.25, dt), a < 7 { pet.particles.append(Particle(kind: .drop, x: .random(in: -30...30), y: -.random(in: 90...130), vx: 0, vy: 60, life: 1.4)) }
            if at(0.3, dt) { feel(.open, .small, 7); say(["Raindrop one. Raindrop two.", "I'm counting the raindrops.", "Plip. That's one. Plop. Two."]) }
            if at(3.6, dt) { say(["Thirty... thirty-one... thirty-one again?", "This one's mine. That one's mine.", "Fifty-six. Fifty-seven. Fifty-eight."]) }
            if at(7.4, dt) { pet.start(.startle, 0.6); feel(.dots, .flat, 2.4, mark: .sweat); say(["There are too many raindrops. Someone tell the sky.", "I've lost count. The sky did it on purpose.", "Final count: a lot. Plus one on my head."]) }
            if a > 10 { stop() }; return nil
        case .snowflakes:
            if every(0.35, dt), a < 8 { pet.particles.append(Particle(kind: .flake, x: .random(in: -40...40), y: -.random(in: 100...140), vx: .random(in: -6...6), vy: 30, life: 2.4)) }
            if at(0.3, dt) { feel(.sparkle, .blep, 3); say(["Snowflakes! Mouth open. Waiting.", "*sticks tongue out*", "Hold still, flakes. Come here."]) }
            if at(3.5, dt) || at(5.5, dt) { pet.hop(40); feel(.happy, .blep, 1.8) }
            if at(7.6, dt) { Sound.shared.play(.chirp); feel(.wide, .small, 2.2); say(["Got one! Tastes like cold.", "That's four. All different. I checked.", "One landed on my wick. Tssss. Rude.", "Caught three. Ate three. No regrets."]) }
            if a > 10 { stop() }; return nil
        case .foghorn:
            if at(0.4, dt) { say(["Can't see anything out there.", "Foggy. Ships might get lost.", "Nobody panic. I'm on it."]) }
            if at(2.4, dt) || at(5.4, dt) { Sound.shared.play(.tone(1)); feel(.closed, .gasp, 1.8); pet.squashV -= 4; say(["BOOOOOO.", "BWAAAAMP."]) }
            if at(8, dt) { sparkle(6, 0xFFE27A, y: -40); feel(.smug, .smile, 2.4, mark: .shine); say(["That's me being a lighthouse. Boats are safe now.", "Every boat nearby knows where I am. Good.", "Lighthouse duty: done. I'll send the sea a bill."]) }
            if a > 10.5 { stop() }; return nil
        case .shiver:
            if at(0.2, dt) { pet.start(.shiver, 3); feel(.squint, .wobble, 3, mark: .sweat); say(["Brrrrr.", "It's c-c-cold.", "Brr. My wick's gone all small."]) }
            if at(3.6, dt) { pet.start(.purr, 2.2); feel(.closed, .smile, 2.2); say(["Turning my glow up. There. Warmer.", "Come closer. I'm the warmest thing here.", "Glow on full. Get your hands over here."]) }
            if a > 6.5 { stop() }; return nil
        case .heatwave:
            if at(0.2, dt) { pet.start(.splat, 4); Sound.shared.play(.squelch); feel(.dizzy, .wobble, 4, mark: .sweat); say(["Too hot. I'm a puddle now.", "*melts*", "It's boiling. I'm turning my glow down."]) }
            if at(4.6, dt) { say(["A glowing puddle. Still cute.", "I need a fan. Your Mac has one. Lend it.", "Lanterns aren't built for this. We're built for the opposite."]) }
            if a > 7 { stop() }; return nil
        case .elevenses:
            if at(0.2, dt) { pet.start(.habit(.tea), 6); say(["Elevenses. It's a real meal. I checked.", "Eleven o'clock. Tea time. Small tea.", "Elevenses! Biscuit, please."]) }
            if at(6.4, dt) { store.s.food = min(100, store.s.food + 2); feel(.happy, .smile, 2); say(["Lovely. Lunch is next. Then second lunch.", "Restored. Only an hour till lunch.", "That's the eleven o'clock done. Very civilised."]) }
            if a > 8.5 { stop() }; return nil
        case .bedtime:
            if at(0.2, dt) { pet.start(.habit(.yawn), 3.8); say(["*yaaawn* It's getting late.", "Bedtime. For you. I'm fine. *yawns*", "Is it bedtime? My glow thinks so."]) }
            if every(1.4, dt), a > 3 { pet.particles.append(Particle(kind: .zed, x: 10, y: -40, vx: 4, vy: -12, life: 1.8, color: 0xCDEFFF)) }
            if at(4.6, dt) { feel(.sleepy, .smile, 3); say(["Teeth brushed. I don't have teeth. Still.", "Don't stay up too late. I'll keep watch.", "I'll glow low. Like a night light. That's my job anyway."]) }
            if a > 8 { stop() }; return nil
        case .friday:
            if at(0.2, dt) { pet.hop(60); Sound.shared.play(.done); feel(.sparkle, .grin, 3); say(["It's Friday afternoon. I can feel it in my wick.", "FRIDAY. Nearly the weekend.", "Friday afternoon. Nobody's really working. Me included."]) }
            if every(0.5, dt), a < 5 { pet.flip.toggle(); note() }
            if at(5.4, dt) { say(["That was the Friday dance. It's traditional. I made it up.", "Do something nice this weekend. Take me.", "Friday wiggle: complete."]) }
            if a > 7.5 { stop() }; return nil
        case .monday:
            if at(0.2, dt) { feel(.sleepy, .flat, 4, mark: .huff); pet.squashV -= 3; say(["Monday. Hm.", "It's Monday again. It keeps doing that.", "Monday morning. I'm here in body. And glow."]) }
            if at(4.4, dt) { pet.hop(30); feel(.happy, .smile, 2.4); say(["We can do Monday. It's only one day long.", "I'll be extra bright today. To make up for it.", "Right. Monday. Let's have a go at it."]) }
            if a > 7 { stop() }; return nil
        default: stop(); return nil
        }
    }
}
