import AppKit
import SwiftUI

/// Publishes the handheld's screen on its own, so only that image redraws each frame.
@MainActor final class ScreenFeed: ObservableObject {
    @Published var image: CGImage?
    /// Top of the pet's head on the handheld's screen, in scene pixels.
    var head = (x: 84.0, y: 60.0)
}

/// Ties the simulation, the room, the games and the desktop pet together.
@MainActor final class World: ObservableObject {
    let store: PetStore, brain = Brain(), feed = ScreenFeed()
    let roomPet = Puppet(), deskPet = Puppet()
    @Published var game: MiniGame?
    @Published var result: (GameKind, Int, Int)?
    @Published var bubble: String?
    @Published var ballOut = false
    private var drawIn = 0.0
    var roomVisible = false
    /// He's napping while something fills the screen, so no chatter and no noises. See DesktopPet's `napping`.
    var hushed = false
    var pointer: (Double, Double)?
    var onOpen: () -> Void = {}
    lazy var around = Surroundings(self)
    lazy var dreams = Dreamer(self)
    lazy var noticer = Noticer(self)

    /// What kind of line is in the bubble now.
    private var holding = Speech.line
    private var lastForm: Form, bubbleLeft = 0.0, second = 0.0, saveIn = 10.0, senseIn = 5.0, chatterIn = 40.0, hot = 0
    private var quiet: [String: Date] = [:], autoSlept = false
    private var roomX = 84.0, roomGoal = 84.0, wanderIn = 3.0

    init(_ store: PetStore) {
        self.store = store; lastForm = store.s.form
        store.listeners.append { [weak self] in self?.heard($0) }; store.listeners.append { Chatter.noted($0) }; store.listeners.append { Diary.heard($0) }; Album.flash = { [weak self] _ in self?.flash() }
        Sound.shared.enabled = store.s.sound
    }

    private var measured: (form: Form, hat: [Hat], custom: Bool, height: Double)?
    /// Pixels from the pet's feet to the top of its head, ears and hat included.
    /// Measured from the artwork, so speech sits right for every age and outfit.
    var headHeight: Double {
        let s = store.s, custom = store.custom != nil
        if let m = measured, m.form == s.form, m.hat == s.worn, m.custom == custom { return m.height }
        let c = GlimArt.draw(s.form, s.coat, wear: s.form == .egg ? [] : s.worn, Pose(), custom: store.custom), mid = GlimArt.size / 2
        let top = (0..<GlimArt.footY).first { y in (mid - 14...mid + 14).contains { c.alpha($0, y) > 200 } } ?? 0
        let h = Double(GlimArt.footY - top)
        measured = (s.form, s.worn, custom, h)
        return h
    }

    /// Puts a line in the bubble, unless what's already there matters more (see Speech.swift). Returns whether it was said.
    @discardableResult func say(_ text: String, _ seconds: Double = 4, _ kind: Speech = .line) -> Bool {
        if hushed, !roomVisible { return false }
        guard kind.mayReplace(bubble == nil ? nil : holding) else { return false }
        if DesktopPet.trace { print("SAY \(text)") }; bubble = text; holding = kind; bubbleLeft = seconds + Double(text.count) * 0.03; Voice.shared.say(text, store.s)
        return true
    }
    /// Coins for turning up, once a day. At launch, and again each new day he's left running.
    func greetDay() { if let g = store.dailyGift() { Sound.shared.play(.gift); say("Good to see you! \(g) coins for day \(store.s.streak).", 5) } }
    private func occasionally(_ key: String, every: Double, _ body: () -> Void) {
        if let d = quiet[key], Date().timeIntervalSince(d) < every { return }
        quiet[key] = Date(); body()
    }

    private func heard(_ e: PetEvent) {
        roomPet.react(e); deskPet.react(e)
        let snd = Sound.shared
        switch e {
        case .ate(let f, let loved): snd.play(.eat); say(loved ? "\(f.title)! My FAVOURITE!" : store.ateLine(f, loved: loved) ?? ["Mmm!", "Nom nom.", "More later, please.", "*happy munching*", "Nom nom."].randomElement()!)
            if let x = store.eatFace(f) { for p in [roomPet, deskPet] { p.face = (x.0, x.1); p.faceLeft = 2.2; if let k = x.2 { p.markOn = k; p.markLeft = 2.2 } } }
        case .refused: snd.play(.hurt); say("Too full. So round.")
        case .petted: snd.play(store.s.form == .egg ? .boing : .mrrp); if let l = store.patted() { say(l, 3) }
        case .washed: snd.play(.wash); say("Sparkly!")
        case .healed: snd.play(.gift); say("Yuck. But... better!")
        case .hatched, .evolved:
            snd.play(.evolve); roomPet.start(.evolve(lastForm), 3); deskPet.start(.evolve(lastForm), 3)
            say(lastForm == .egg ? "Squeak!!" : "I feel taller!", 6)
        case .woke: snd.play(.wake)
        case .slept: snd.play(.sleep)
        case .rekindled: snd.play(.evolve); say("You came back for me.", 6)
        case .unlocked(let a): snd.play(.gift); say("\u{201C}\(a.title)\u{201D}  +\(a.reward) coins", 5)
        case .nibbled(let x): snd.play(.eat); say(Brain.sniff(x) + " (Your file is untouched.)", 5)
        case .played: break
        case .trick(let k, let nailed): snd.play(nailed ? .gift : .boing); say(nailed ? (store.knows(k) ? ["Ta-da!", "Did you see that?!", "Watch this!"].randomElement()! : "I nearly had it!") : ["Oof.", "Again! Again!", "The floor did that."].randomElement()!, 2.5)
        case .departed(let p): snd.play(.wake); say("Off to \(p.title)! Don't move my rug.")
        case .returned(let f): snd.play(f == nil ? .wake : .evolve); say(f.map { "I'm home! I found a \($0.title.lowercased())!" } ?? "Home early. I was nearly there!", 7)
        case .wishReady(let w): snd.play(.done); say("My wish came true! \(w.text).", 5)
        case .knock(let v): snd.play(.knock); say("Someone's here! It's \(v.title)!", 6)
        }
        lastForm = store.s.form
    }

    func update(_ dt: Double) {
        Sound.shared.napping = hushed && !roomVisible
        second += dt; saveIn -= dt; senseIn -= dt; chatterIn -= dt
        if bubble != nil { bubbleLeft -= dt; if bubbleLeft <= 0 { bubble = nil } }
        if second >= 1 {
            second = 0; store.tick()
            if store.checkFocus() { // you asked to be told, so even a nap doesn't keep this quiet
                let h = hushed; hushed = false; Sound.shared.napping = false; Sound.shared.play(.done); say("We did it! Stretch with me?", 8, .keep); hushed = h
            }
        }
        if saveIn <= 0 { saveIn = 10; store.save() }
        if senseIn <= 0 { senseIn = 5; sense(); around.check() }
        if chatterIn <= 0 {
            chatterIn = .random(in: 100...260)
            // Not while he's napping behind a film: the news it picks (an old photo, a doodle) would be used up unheard.
            if !hushed || roomVisible, store.s.chatter, Feature.musings.on, !store.away, store.focusEnd == nil, store.s.form != .egg, bubble == nil, game == nil { say(store.photoNews() ?? store.doodleNews() ?? store.decorMusing() ?? LateNight.line(song: Chatter.tune?.song) ?? Brain.idle(store.mood, store.s, musing: store.musing())) }
        }
        roomPet.update(dt, mood: store.mood); dreams.update(dt); noticer.update(dt)
        if MusicBox.shared.playing != nil, !store.away, store.s.form != .egg, !store.s.dim, Double.random(in: 0...1) < dt * 0.6 { let col: RGB = [0xFFE27A, 0x7FE0CF, 0xFF8FB0].randomElement()!; roomPet.burst(.note, 1, color: col, y: -34); deskPet.burst(.note, 1, color: col, y: -34) }
        if roomVisible {
            if let game { runGame(game, dt) } else { wander(dt) }
            // Games get every frame. The room looks the same at half the work.
            drawIn -= dt; if game != nil || drawIn <= 0 { drawIn = 0.055; render() }
        }
    }

    private func sense() {
        if !hushed, bubble == nil, game == nil, !store.s.asleep, !store.away, store.focusEnd == nil, Senses.idleSeconds < 60 { greetDay() }
        guard store.s.form != .egg, !store.s.dim, !store.away else { return }
        let idle = Senses.idleSeconds, hour = Calendar.current.component(.hour, from: Date())
        if !store.s.asleep, store.focusEnd == nil, idle > (hour >= 22 || hour < 7 ? 240 : 900) { autoSlept = true; store.sleep() }
        else if store.s.asleep, autoSlept, idle < 10, store.s.energy > 35, (7..<22).contains(hour) { autoSlept = false; store.wake(); say("You're back!") }
        if let hi = store.seen(idle < 90), store.s.chatter, !store.s.asleep, bubble == nil { say(hi, 5) }
        guard !store.s.asleep, store.s.chatter, store.focusEnd == nil else { return }
        if let b = Senses.battery, b.level <= 15, !b.charging { occasionally("battery", every: 1800) { say("Psst. Battery's at \(b.level)%. I know about running out of glow.", 6) } }
        if let load = Senses.cpuLoad() {
            hot = load > 0.85 ? hot + 1 : 0
            if hot >= 4 { hot = 0; occasionally("cpu", every: 1200) { say("Phew, your Mac is working hard. It's toasty in here.", 5); deskPet.burst(.drop, 3) } }
        }
    }

    // MARK: Room

    private func wander(_ dt: Double) {
        let s = store.s, still = s.asleep || s.dim || s.form == .egg || store.focusEnd != nil
        wanderIn -= dt
        if still { roomGoal = roomX } else if wanderIn <= 0 { wanderIn = .random(in: 2.5...7); if case .idle = roomPet.act { roomGoal = .random(in: 34...134) } }
        if case .idle = roomPet.act {} else { roomGoal = roomX }
        let d = roomGoal - roomX
        roomPet.walking = abs(d) > 1
        if roomPet.walking { roomPet.flip = d < 0; roomX += (d < 0 ? -1 : 1) * 20 * dt }
        if let p = pointer { roomPet.look = (max(-1, min(1, (p.0 - roomX) / 40)), max(-1, min(1, (p.1 - 90) / 35))) } else { roomPet.look = (0, 0) }
    }

    func drawRoom(_ c: PixelCanvas, date: Date = Date()) {
        let s = store.s
        SceneArt.room(c, s.room, date: date, t: roomPet.t); Days.decorate(c, date: date, t: roomPet.t, born: s.born)
        DecorArt.room(c, s.book.out, t: roomPet.t, music: MusicBox.shared.playing != nil || Decor.hearing())
        for (i, m) in s.messes.enumerated() { SceneArt.mess(c, 16 + m * 136, Double(102 + (i * 7) % 18), roomPet.t) }
        if let v = s.life.visitor { c.ellipse(142, 117, 11, 2, 0x1B1533, 0.35); c.blit(LifeArt.visitor(v, t: roomPet.t), 127, 92) }
        if let p = s.life.trip { LifeArt.gone(c, p, left: max(0, s.life.tripEnd.timeIntervalSince(date))); return }
        if s.asleep { c.rect(0, 0, c.w, c.h, 0x0B0B2A, 0.5) }
        c.ellipse(roomX, 114, 15, 3, 0x1B1533, 0.35)
        roomPet.draw(c, s, store.mood, custom: store.custom, fx: roomX, fy: 114, focusing: store.focusEnd != nil); dreams.draw(c, fx: roomX, top: 114 - headHeight, t: roomPet.t)
        if store.focusEnd != nil, s.form != .egg {
            // An open book to share.
            let x = Int(roomX) + 15; c.poly([(Double(x) - 8, 110), (Double(x), 113), (Double(x) + 8, 110), (Double(x) + 8, 117), (Double(x), 120), (Double(x) - 8, 117)], 0xFFF8E6); c.line(Double(x), 113, Double(x), 120, 0xB98B4B)
        }
        if s.form == .egg { c.rect(0, 0, c.w, 13, 0x1B1533, 0.6); c.textCentered("CLICK TO WARM  \(Int(s.warmth))%", 3, 0xFFE27A) }
        if s.dim { c.rect(0, 0, c.w, c.h, 0x10102A, 0.45); c.textCentered("CLICK TO REKINDLE \(Int(s.rekindle))%", 6, 0xFFC65C) }
    }

    func render() {
        let c = PixelCanvas(SceneArt.w, SceneArt.h)
        if let game { game.draw(c) } else { drawRoom(c) }
        feed.head = (roomX, 114 - headHeight)
        feed.image = c.image()
    }

    func screenClick(_ x: Double, _ y: Double) {
        if let game { game.click(x, y); return }
        if store.s.life.visitor != nil, abs(x - 142) < 15, y > 88 { if let gift = store.greet() { Sound.shared.play(.gift); say(gift, 6) }; return }
        if abs(x - roomX) < 20, y > 58 { store.pet(); return }
        if let i = store.s.messes.firstIndex(where: { abs(16 + $0 * 136 - x) < 9 }), y > 90 { store.s.messes.remove(at: i); Sound.shared.play(.wash); return }
        if !store.away, store.s.form != .egg, !store.s.dim, let d = DecorArt.hit(store.s.book.out, x, y), d.spot != .right || store.s.life.visitor == nil {
            roomGoal = max(34, min(134, x)); wanderIn = 5; Sound.shared.play(.chirp); roomPet.burst(.heart, 2); say(store.poke(d), 3); return
        }
        if y > 84 { roomGoal = max(28, min(140, x)); wanderIn = 5 }
    }

    // MARK: Games

    func play(_ k: GameKind) {
        guard !store.s.dim, !store.away else { return }
        store.wake(); result = nil
        let g = MiniGame.make(k, store.s, store.custom); g.sound = { Sound.shared.play($0) }; game = g
        // Name That Song looks up each song's lines (and album, if he never heard it) on LRCLIB, like singing along does.
        (g as? NameThatSong)?.lookup = { t, done in Task { @MainActor in let f = await Lyrics.fetch(name: t.name, artist: t.artist, album: t.album, length: 0); done(f?.lines.map(\.text) ?? [], f?.album ?? "") } }
    }
    private func runGame(_ g: MiniGame, _ dt: Double) {
        g.update(dt)
        if g.over { game = nil; let pay = store.finished(g.kind, score: g.score); result = (g.kind, g.score, pay); Sound.shared.play(.done) }
    }
    func quitGame() { game = nil }
}
