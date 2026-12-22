import AppKit

/// Runs Glim's dreams: picks one a little while after he drops off, shows it in a cloud over his head
/// (on the desktop and in his room), mumbles about it, lets a pat soothe a wobbly one, and tells you about it when he wakes.
@MainActor final class Dreamer: NSObject {
    private unowned let world: World
    private(set) var dream: Dream?
    private var age = 0.0, length = 26.0, next = 18.0, mumbled = false, wobbled = 0.0
    /// Dreams from this sleep, newest first, and when to tell you about them after waking.
    private var tonight: [Dream] = [], tellIn: Double?, interrupted: Dream?
    /// What's playing right now, if anything. The desktop pet fills this in.
    var hearing: @MainActor () -> String? = { nil }

    init(_ w: World) { world = w; super.init(); w.store.listeners.append { [weak self] in self?.heard($0) } }

    private var store: PetStore { world.store }
    private var sleeping: Bool { let s = store.s; return s.asleep && !s.dim && s.form != .egg && !store.away }
    /// How see-through the cloud is: it puffs in and drifts away.
    var fade: Double { guard dream != nil else { return 0 }; return min(1, age / 1.2, (length - age) / 1.5) }

    func update(_ dt: Double) {
        if let t = tellIn { tellIn = t - dt; if t - dt <= 0 { tellIn = nil; tell() } }
        guard sleeping, Feature.dreams.on else { if dream != nil { dream = nil }; return }
        guard var d = dream else {
            next -= dt
            if next <= 0 { dream = Dream.pick(store.s, now: store.now(), song: hearing()); age = 0; mumbled = false; wobbled = 0; length = .random(in: 22...32) }
            return
        }
        age += dt
        if !mumbled, age > length * 0.45 { mumbled = true; if store.s.chatter, world.bubble == nil, Double.random(in: 0...1) < (d.bad ? 0.8 : 0.35) { world.say(d.mumbles.randomElement()!, 3, .idle) } }
        if d.bad { wobbled -= dt; if wobbled <= 0 { wobbled = .random(in: 2.5...4.5); world.deskPet.start(.shiver, 0.9); world.roomPet.start(.shiver, 0.9) } }
        if age >= length {
            if tonight.count < 6 { d.at = store.now(); tonight.insert(d, at: 0); store.s.dreams.keep(d); if store.s.dreams.count >= 25 { store.unlock("dream25") } }
            dream = nil; next = .random(in: 35...90)
        }
    }

    /// A pat while he's dreaming. A wobbly dream turns nice. Returns true if it did something.
    @discardableResult func patted() -> Bool {
        guard sleeping, var d = dream, d.bad else { return false }
        d.soothed = true; dream = d; length = max(length, age + 12)
        world.deskPet.burst(.heart, 3, y: -30); world.roomPet.burst(.heart, 3, y: -30)
        if store.s.chatter { world.say(["mmm... safe now...", "*smiles in his sleep*", "...you're here... mrrp."].randomElement()!, 3) }
        store.unlock("soothe"); return true
    }

    private func heard(_ e: PetEvent) {
        switch e {
        case .petted: patted()
        case .slept: tonight = []; tellIn = nil; interrupted = nil; next = .random(in: 14...24)
        case .woke:
            // Woken in the middle of one? It still counts, if it had got going.
            if let d = dream, age > 4 { var d = d; d.at = store.now(); tonight.insert(d, at: 0); store.s.dreams.keep(d); interrupted = d }
            dream = nil
            if !tonight.isEmpty { tellIn = 2.4 }
        default: break
        }
    }

    /// Tells you the dream that mattered most: a wobbly one first (so you can help), else the last one.
    private func tell() {
        guard !tonight.isEmpty, store.s.form != .egg, !store.s.dim else { return }
        let d = tonight.first { $0.scene.bad } ?? tonight[0], cut = interrupted == d
        tonight = []; interrupted = nil
        store.note(d.diary)
        if d.bad { store.feel(.cuddly, minutes: 20) } else if d.scene == .you || d.soothed { store.feel(.cuddly, minutes: 15) } else if Double.random(in: 0...1) < 0.3 { store.feel(.dreamy, minutes: 15) }
        store.unlock("dream1")
        guard store.s.chatter || cut else { return }
        world.say((cut ? ["Hey! I was in the middle of a dream! ", "Aww, you woke me up mid-dream! ", ""].randomElement()! : "") + d.story, 7, .keep)
    }

    /// Asks him to tell you his last dream again.
    func retell() { guard let d = store.s.dreams.last, !store.s.asleep else { if store.s.asleep { world.say("zzz... ask me when I'm awake...", 3) }; return }; world.say(d.story, 7, .keep) }

    // MARK: Drawing

    /// Draws the cloud over his head. `fx` is the middle of his feet, `top` the top of his head, both in canvas pixels.
    func draw(_ c: PixelCanvas, fx: Double, top: Double, t: Double) {
        guard let d = dream, sleeping else { return }
        let a = fade, b = DreamArt.bubble(d, store.s, age, fade: a, custom: store.custom)
        let x = Int(max(0, min(Double(c.w - b.w), fx + 4))), y = Int(max(0, top - Double(b.h) - 4))
        // Two little puffs leading up from his head.
        for (k, (dx, dy, r)) in [(5.0, -2.0, 1.6), (9, -6, 2.4)].enumerated() where a > Double(k) * 0.3 { c.ellipse(fx + dx, top + dy + sin(t * 2 + Double(k)) * 0.5, r, r, 0xE8E2FF, a); c.ellipse(fx + dx, top + dy, r + 0.8, r + 0.8, 0x9C8CF0, a * 0.35) }
        c.blit(b, x, y + Int(sin(t * 1.1) * 1.2))
    }

    // MARK: Menu

    /// "Dreams" in his menu: the last few, and asking him to tell you again.
    func menu() -> NSMenuItem {
        let top = NSMenuItem(title: "Dreams", action: nil, keyEquivalent: ""), m = NSMenu(), log = store.s.dreams.log
        let f = DateFormatter(); f.dateStyle = .short; f.timeStyle = .short; f.doesRelativeDateFormatting = true
        if let d = dream { m.addItem(NSMenuItem(title: "Dreaming about \(d.bad ? d.scene.title.lowercased() : d.scene.bad ? "you" : d.scene.title.lowercased()) right now", action: nil, keyEquivalent: "")) }
        let on = NSMenuItem(title: "Dream While He Sleeps", action: #selector(flip), keyEquivalent: ""); on.target = self; on.state = Feature.dreams.on ? .on : .off; m.addItem(on); m.addItem(.separator())
        if log.isEmpty { m.addItem(NSMenuItem(title: "No dreams yet. Put him to bed!", action: nil, keyEquivalent: "")) }
        for d in log.prefix(8) { m.addItem(NSMenuItem(title: "\(f.string(from: d.at)): \(d.diary)", action: nil, keyEquivalent: "")) }
        if !log.isEmpty { m.addItem(.separator()); let i = NSMenuItem(title: "Tell Me Your Last Dream", action: #selector(retellItem), keyEquivalent: ""); i.target = self; m.addItem(i); m.addItem(NSMenuItem(title: "\(store.s.dreams.count) dreams so far", action: nil, keyEquivalent: "")) }
        top.submenu = m; return top
    }
    @objc private func retellItem() { retell() }
    @objc private func flip() { Feature.dreams.on.toggle(); if !Feature.dreams.on { dream = nil } }
}
