import AppKit

/// Glim noticing his world: the weather outside, what day it is, and what your Mac is up to
/// (waking up, unlocking, going dark or light, plugging in). Nothing here needs a permission,
/// and he only pipes up when he's awake, chatty and not in the middle of a focus session.
@MainActor final class Surroundings {
    /// Hobbies that suit the weather right now. The desktop pet leans towards these.
    static var favourites: [Habit] = []
    private unowned let world: World
    private var fetchIn = 4.0, lastPlugged: Bool?, full = true, lastDark: Bool?, away: Date?, quiet: [String: Date] = [:], watchers: [NSObjectProtocol] = [], look: NSKeyValueObservation?

    init(_ w: World) {
        world = w; lastDark = dark
        let ws = NSWorkspace.shared.notificationCenter, dc = DistributedNotificationCenter.default()
        func on(_ c: NotificationCenter, _ n: Notification.Name, _ f: @escaping @MainActor (Surroundings) -> Void) { watchers.append(c.addObserver(forName: n, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { if let self { f(self) } } }) }
        on(ws, NSWorkspace.willSleepNotification) { $0.away = $0.away ?? Date() }
        on(ws, NSWorkspace.didWakeNotification) { $0.back() }
        on(dc, .init("com.apple.screenIsLocked")) { $0.away = $0.away ?? Date() }
        on(dc, .init("com.apple.screenIsUnlocked")) { $0.back() }
        look = NSApp.observe(\.effectiveAppearance) { [weak self] _, _ in Task { @MainActor in self?.looked() } }
    }

    private var dark: Bool { NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua }
    /// Holidays, wake-ups, dark mode and power only; weather has its own switch.
    private var noticing: Bool { awake && Feature.notices.on }
    /// Not while he naps behind something full screen: nothing would show, and a once-a-day greeting would be used up.
    private var awake: Bool { let st = world.store, s = st.s; return (!world.hushed || world.roomVisible) && s.form != .egg && !s.dim && !s.asleep && !st.away && s.chatter && st.focusEnd == nil }
    private func once(_ key: String, every: Double, chance: Double = 1, _ body: () -> Void) {
        if let d = quiet[key], Date().timeIntervalSince(d) < every { return }
        guard Double.random(in: 0...1) < chance else { return }
        quiet[key] = Date(); body()
    }
    private func say(_ text: String, _ p: Particle.Kind? = nil, color: RGB = 0xFFE27A, n: Int = 6, as kind: Speech = .keep) {
        world.say(text, 5, kind)
        if let p { world.deskPet.burst(p, n, color: color, y: -30); world.roomPet.burst(p, n, color: color, y: -30) }
    }
    private func act(_ a: Puppet.Act, _ s: Double) { for p in [world.deskPet, world.roomPet] where !p.busy { p.start(a, s) } }

    /// Every few seconds, from the world's clock.
    func check(_ dt: Double = 5) {
        fetchIn -= dt
        if fetchIn <= 0 { fetchIn = 1200; refresh() }
        power(); today(); releaseDay(); weatherMoods()
    }
    /// Look outside again now, after the town or the switch changed.
    func refresh() {
        guard Weatherman.on else { Weatherman.now = nil; Self.favourites = []; return }
        Task { let o = await Weatherman.fetch(); if let o { self.saw(o) } else { self.fetchIn = 300 } }
    }

    // MARK: Weather

    private func saw(_ o: Outside) {
        let was = Weatherman.now?.sky; Weatherman.now = o; Self.favourites = Self.suits(o)
        if let was, was != o.sky { Diary.add("The sky changed. It's \(o.sky.rawValue) out there now, \(Weatherman.degrees(o.temp)).") }
        guard let was, was != o.sky, awake else { return }
        switch o.sky {
        case .rain, .drizzle: act(.sniff, 2); say(["Ooh, it started raining outside. *nose on the window*", "Rain! It's raining. Not just on me, for once."].randomElement()!, .drop, as: .idle)
        case .storm: act(.startle, 1); say("Was that THUNDER?! *hides* ...I'm not scared. YOU'RE scared.", .spark, color: 0xFFF4A0, as: .idle)
        case .snow: act(.happy, 1.6); world.deskPet.hop(); say(["It's snowing outside! Real snow! Can we keep the snow?", "SNOW. Outside. Right now. Go look!"].randomElement()!, .flake, n: 10, as: .idle)
        case .fog: say("Fog rolled in outside. Spooky and cosy.", as: .idle)
        case .clear where [.rain, .drizzle, .storm, .snow].contains(was): act(.happy, 1.4); say(o.day ? "The rain stopped! Sun's out, glow's out." : "Sky's clear again. Hi, stars.", .spark, as: .idle)
        default: break
        }
    }
    /// What he'd rather be doing in this weather.
    static func suits(_ o: Outside) -> [Habit] {
        var h: [Habit] = []
        if o.wet { h += [.raincloud, .raincloud, .tea, .book] }
        if o.sky == .snow || o.cold { h += [.snowman, .snowman, .tea] }
        if o.windy { h += [.kite, .kite] }
        if o.sky == .clear, o.day, !o.hot { h += [.butterfly, .flower, .bubbles] }
        if o.sky == .clear, !o.day { h += [.telescope] }
        if o.hot { h += [.nap, .bubbles] }
        return h
    }
    /// Now and then he shivers when it's cold out, or wilts when it's hot.
    private func weatherMoods() {
        guard let o = Weatherman.fresh, awake, world.bubble == nil else { return }
        if o.cold { once("cold", every: 2400, chance: 0.04) { act(.shiver, 2.5); say(["Brrr. \(Weatherman.degrees(o.temp)) outside. *snuggles into tail light*", "Cold out there. Stay in. With me."].randomElement()!, .flake, color: 0xCFE8FF, n: 4, as: .idle) } }
        else if o.hot { once("hot", every: 2400, chance: 0.04) { say(["\(Weatherman.degrees(o.temp))... I'm a puddle. A glowing puddle.", "So hot. Fan me. Please."].randomElement()!, .drop, n: 4, as: .idle) } }
        else if o.sky == .storm { once("storm", every: 900, chance: 0.08) { act(.startle, 0.8); say(["*flinch* That was a big one.", "The thunder's grumpy today."].randomElement()!, as: .idle) } }
    }

    // MARK: The day

    /// Holidays, his birthday and new year's midnight, once each per day.
    private func today() {
        guard noticing, world.bubble == nil else { return }
        let d = Date(), cal = Calendar.current, ud = UserDefaults.standard, stamp = cal.startOfDay(for: d).timeIntervalSince1970
        func first(_ k: String, _ body: () -> Void) { let key = "\(k)@\(Int(stamp))"; guard ud.string(forKey: "glimNoticed\(k)") != key else { return }; ud.set(key, forKey: "glimNoticed\(k)"); body() }
        let c = cal.dateComponents([.month, .day, .hour], from: d), born = world.store.s.born
        if c.month == 1, c.day == 1, c.hour == 0 { first("midnight") { act(.happy, 2); world.deskPet.hop(80); for col in [RGB(0xFF6B6B), 0xFFE27A, 0x7FE0CF, 0xA79BF0] { world.deskPet.burst(.spark, 5, color: col, y: -40) }; say("HAPPY NEW YEAR!!! *sets off a tiny firework*") }; return }
        if let n = Days.birthday(born, d) { first("birthday") { act(.happy, 2); world.deskPet.hop(); say("It's my BIRTHDAY! I'm \(n) today. Is it cake? It's cake.", .heart, color: 0xFF8FB0, n: 10) }; return }
        if let n = Days.together(born, d) { first("together") { act(.happy, 1.6); say("Guess what? We've been together \(n) days today. I keep a list.", .heart, color: 0xFF8FB0) }; return }
        if let h = Days.holiday(d) { first("holiday") { act(.happy, 1.6); say(Days.greeting(h), h == .valentine ? .heart : h == .christmas || h == .christmasEve ? .flake : .spark, color: h == .valentine ? 0xFF8FB0 : h == .stPatrick ? 0x6FD08C : h == .halloween ? 0xF58B3C : 0xFFE27A, n: 8) } }
    }

    /// A Jane Remover or brakence record turning another year older today (Releases.swift): said once that day, with a party hat
    /// for half an hour and a bit of confetti. It has its own switch, so it still happens with holiday noticing off.
    private func releaseDay() {
        guard awake, Feature.releaseDays.on, world.bubble == nil else { return }
        let d = Date(), rs = Releases.on(d), ud = UserDefaults.standard, key = "release@\(Int(Calendar.current.startOfDay(for: d).timeIntervalSince1970))"
        guard !rs.isEmpty, ud.string(forKey: "glimNoticedRelease") != key, let l = Releases.remarks(rs, on: d).randomElement() else { return }
        ud.set(key, forKey: "glimNoticedRelease")
        act(.happy, 1.6); world.deskPet.hop()
        for p in [world.deskPet, world.roomPet] { p.partyLeft = 1800 }
        for col in [RGB(0xFF6B6B), 0xFFE27A, 0x7FE0CF, 0xA79BF0] { world.deskPet.burst(.spark, 4, color: col, y: -40) }
        say(l)
    }

    /// When you come back to the Mac after it slept or locked.
    private func back() {
        guard let a = away else { return }
        away = nil; let gone = Date().timeIntervalSince(a)
        guard gone > 90 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in self?.welcome(gone) } // once the screen is up
    }
    private func welcome(_ gone: Double) {
        guard noticing else { return }
        let ud = UserDefaults.standard, h = Calendar.current.component(.hour, from: Date()), firstToday = !Calendar.current.isDateInToday(ud.object(forKey: "glimGreeted") as? Date ?? .distantPast)
        ud.set(Date(), forKey: "glimGreeted")
        var l: [String]
        if firstToday {
            l = h < 12 ? ["Good morning! I saved you a spot.", "Morning! I dreamed about you. And dumplings."] : h < 18 ? ["Hi! First time I've seen you today!", "There you are! I've been glowing for hours."] : ["Evening! Where've you been all day?", "You're here! Long day?"]
            if let o = Weatherman.fresh { l = l.map { "\($0) It's \(Weatherman.report(o)) out." } }
        } else if gone > 3 * 3600 { l = ["You were gone AGES! I counted every pixel. Twice.", "You're back! *happy wiggle*"] }
        else if gone > 1200 { l = ["Welcome back! I kept your desktop warm.", "Oh hi! I didn't move. Much."] }
        else { l = ["Hi again!", "Oh! You're back."] }
        act(.happy, 1.4); world.deskPet.hop(); say(l.randomElement()!, .heart, color: 0xFF8FB0, n: 5)
    }

    // MARK: The Mac

    private func looked() {
        let d = dark; defer { lastDark = d }
        guard let was = lastDark, was != d, noticing else { return }
        if d { say(["Lights out! Now I'm the brightest thing on screen.", "Ooh, dark mode. I glow better like this."].randomElement()!, .spark, as: .idle) }
        else { act(.startle, 0.8); say(["AAH. Bright! My eyes!", "Light mode! *squint squint*"].randomElement()!, as: .idle) }
    }
    private func power() {
        guard let b = Senses.battery else { return }
        defer { lastPlugged = b.charging }
        if b.level < 95 { full = false }
        guard noticing, let was = lastPlugged else { return }
        if b.charging, !was { once("plug", every: 300) { say(["Mmm, plugged in. Your Mac's having a snack.", "Charging! Om nom electricity."].randomElement()!, .heart, color: 0x7FE0CF, n: 4, as: .idle) } }
        else if !b.charging, was { once("plug", every: 300) { act(.startle, 0.6); say(["Unplugged! Adventure mode.", "Off the cord! Where are we going?"].randomElement()!, as: .idle) } }
        else if b.charging, b.level >= 100, !full { full = true; once("full", every: 3600) { say("Battery's full! I'm always full. Of snacks.", .spark, as: .idle) } }
    }
}

/// His Weather menu: the reading, the switch, and the town.
@MainActor final class WeatherMenu: NSObject {
    private static let shared = WeatherMenu()
    private var refresh: () -> Void = {}
    static func item(refresh: @escaping () -> Void) -> NSMenuItem {
        shared.refresh = refresh
        let top = NSMenuItem(title: "Weather", action: nil, keyEquivalent: ""), m = NSMenu()
        func add(_ t: String, _ a: Selector?, on: Bool = false) { let i = NSMenuItem(title: t, action: a, keyEquivalent: ""); i.target = a == nil ? nil : shared; i.state = on ? .on : .off; m.addItem(i) }
        if let o = Weatherman.fresh { add("Now: \(Weatherman.report(o)) in \(Weatherman.town)", nil); m.addItem(.separator()) }
        add("Notice the Weather", #selector(toggle), on: Weatherman.on)
        add(Weatherman.town.isEmpty ? "Set Your Town…" : "Town: \(Weatherman.town)…", #selector(town))
        top.submenu = m; return top
    }
    @objc private func toggle() { Weatherman.on.toggle(); refresh() }
    @objc private func town() {
        let a = NSAlert(); a.messageText = "Your Town"; a.informativeText = "Glim looks up the weather for this town on Open-Meteo, a free weather service, about every 20 minutes. It only sends the town's name and rough position. It starts as the city in your Mac's time zone."
        a.addButton(withTitle: "Save"); a.addButton(withTitle: "Cancel")
        let f = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24)); f.stringValue = Weatherman.town; f.placeholderString = Weatherman.guessTown(); a.accessoryView = f; a.window.initialFirstResponder = f
        NSApp.activate(); guard a.runModal() == .alertFirstButtonReturn else { return }
        Weatherman.town = f.stringValue.isEmpty ? Weatherman.guessTown() : f.stringValue; refresh()
    }
}
