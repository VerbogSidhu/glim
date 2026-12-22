import AppKit

/// Glim keeping you company while you work. When you've been typing a while he hops up onto the top edge of the window
/// you're typing in and sits there supervising, and now and then he says something about the app you switch to.
/// Only when keys are pressed is used, never which ones, plus the front app's bundle id and its window's outline.
@MainActor final class Perch: NSObject {
    private unowned let d: DesktopPet
    private var p: Puppet { d.puppet }
    private var now: Double { d.now }
    var on = UserDefaults.standard.object(forKey: "perchOn") as? Bool ?? true { didSet { UserDefaults.standard.set(on, forKey: "perchOn"); if !on { leave(quiet: true) } } }
    /// The window he's on, while he's on it.
    private(set) var spot: CGRect?
    private var checkIn = 0.0, typed = 0.0, lastKey = 99.0, keys: [Double] = [], going: (CGRect, Double)?, goingAge = 0.0, sat = 0.0, nextPerch = 90.0, saidAt = -99.0, fastAt = -99.0, pausedSaid = false
    private var appAt = -999.0, appSeen: String?, appSince = 0.0, appSaid: Set<String> = []
    var sitting: Bool { spot != nil || going != nil }
    init(_ d: DesktopPet) {
        self.d = d; super.init()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(switched(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
    }
    private func roll(_ c: Double) -> Bool { DesktopPet.twisty || Double.random(in: 0...1) < c }

    func update(_ dt: Double) {
        apps(dt)
        guard on else { return }
        checkIn -= dt; if checkIn <= 0 { checkIn = 0.12; listen() }
        if let (r, x) = going { approach(r, x, dt); return }
        if spot != nil { sit(dt); return }
        // Typing steadily for a while, and he's not up to anything: time to go and help.
        guard typed > (DesktopPet.twisty ? 3 : 25), now > nextPerch, d.able, d.onFloor, d.unoccupied, d.play.game == nil, !d.toys.any || d.toys.tramp != nil else { return }
        nextPerch = now + (d.energy == .chill ? .random(in: 300...900) : .random(in: 120...400))
        guard roll(d.energy == .chill ? 0.5 : 0.8), let r = typingWindow() else { return }
        let x = Bool.random() ? r.maxX - .random(in: 50...110) : r.minX + .random(in: 50...110)
        going = (r, x); goingAge = 0
    }
    /// Counts key presses (only that they happened) with a cheap check a few times a second.
    private func listen() {
        let k = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
        if k < lastKey - 0.01 || k < 0.12 && lastKey >= 0.12 { keys.append(now); if spot != nil { tapped() } }
        lastKey = k; keys.removeAll { now - $0 > 3 }
        typed = k < 2 ? typed + 0.12 : k > 8 ? 0 : typed
    }
    /// The front app's frontmost proper window, if its top edge is showing and there's room above it to sit.
    private func typingWindow() -> CGRect? {
        guard let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != ProcessInfo.processInfo.processIdentifier, let top = NSScreen.screens.first?.frame.maxY,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return nil }
        var front: [CGRect] = []
        for w in list where w[kCGWindowLayer as String] as? Int == 0 {
            guard let b = w[kCGWindowBounds as String] as? NSDictionary, let c = CGRect(dictionaryRepresentation: b) else { continue }
            let r = CGRect(x: c.minX, y: top - c.maxY, width: c.width, height: c.height)
            if w[kCGWindowOwnerPID as String] as? Int32 == app.processIdentifier, r.width > 260, r.height > 120 {
                guard let s = NSScreen.screens.first(where: { $0.frame.contains(CGPoint(x: r.midX, y: r.maxY - 2)) }), r.maxY < s.visibleFrame.maxY - 90, r.maxY > s.visibleFrame.minY + 60 else { return nil }
                return front.contains { $0.contains(CGPoint(x: r.minX + 80, y: r.maxY + 3)) && $0.contains(CGPoint(x: r.maxX - 80, y: r.maxY + 3)) } ? nil : r
            }
            front.append(r)
        }
        return nil
    }
    private func approach(_ r: CGRect, _ x: Double, _ dt: Double) {
        goingAge += dt
        guard d.able, goingAge < 12, d.play.game == nil, !d.kitchen.on else { going = nil; return }
        if let l = d.ledgeRect, abs(l.maxY - r.maxY) < 30, abs(l.minX - r.minX) < 60 { going = nil; spot = l; sat = 0; pausedSaid = false; perched(); return }
        guard d.onFloor else { return }
        d.wait(0.5)
        if abs(d.spot.x - x) > 300 { _ = d.walk(to: x, 220, dt); return }
        if d.spot.y < r.maxY - 10 || d.ledgeRect != nil { d.hopUp(to: CGPoint(x: x, y: r.maxY)); goingAge = max(goingAge, 9) } // one go at the jump
    }
    private func perched() {
        p.start(.habit(.sit), 600); p.burst(.heart, 2, y: -30); Sound.shared.play(.mrrp)
        d.remark(["I'll supervise.", "*sits on your window* Carry on!", "Don't mind me. I'm helping.", "Ooh, what are we writing?", "Comfy spot. Type away!"])
    }
    private func sit(_ dt: Double) {
        guard let l = d.ledgeRect, d.able, d.onFloor else { leave(quiet: true); return }
        spot = l; sat += dt; d.wait(1)
        if case .habit(.sit) = p.act {} else if !p.busy { p.start(.habit(.sit), 600) }
        let quiet = keys.last.map { now - $0 } ?? 99
        if quiet > 9, !pausedSaid, sat > 15 { pausedSaid = true; if roll(0.4) { d.remark(["...stuck? Have a stretch.", "*waits very patiently*", "Thinking face. I know that face.", "Take your time. I'm comfy."]) } }
        if quiet > 50 || sat > 900 { leave(quiet: false) }
    }
    /// A key went down while he's sitting there.
    private func tapped() {
        p.squashV -= 1.2; pausedSaid = false
        if keys.count >= 14, now - fastAt > 40 { fastAt = now; p.burst(.spark, 4, y: -34); d.remark(["Your fingers are a BLUR.", "Speedy typer!", "Keyboard go brrrr", "So many words! So fast!"]); return }
        if now - saidAt > 45, roll(0.03) { saidAt = now; d.remark(["clack clack clack", "*watches the letters appear*", "Is it about me? Write about me.", "Very busy. Typing things.", "*supervising*", "Don't forget to save.", "I'm helping. (I'm sitting.)", "Type faster! ...no, slower. I'm reading. (I can't read.)"]) }
        if roll(0.04) { p.particles.append(Particle(kind: .note, x: .random(in: -10...10), y: -30, vx: .random(in: -10...10), vy: -20, life: 0.8, color: 0xFFD74F)) }
    }
    private func leave(quiet: Bool) {
        guard spot != nil || going != nil else { return }
        spot = nil; going = nil; d.unwait(); if case .habit(.sit) = p.act { p.start(.idle, 0) }
        nextPerch = now + .random(in: 300...900)
        if !quiet, d.able { d.remark(["All done? Almost done for the day?", "*stretches* That was productive. For you.", "Break time! We did it! Stretch with me?"]) }
    }

    // MARK: Apps

    /// Hears which app came to the front. Only its bundle id and kind are looked at.
    @objc private func switched(_ n: Notification) {
        guard let a = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        appSeen = a.bundleIdentifier.map { $0 + "|" + (a.bundleURL.flatMap { Bundle(url: $0)?.infoDictionary?["LSApplicationCategoryType"] as? String } ?? "") + "|" + (a.localizedName ?? "") }; appSince = now
    }
    /// Says something about the app you've switched to, once it's been in front a few seconds. Not often, and not every app.
    private func apps(_ dt: Double) {
        guard let seen = appSeen, now - appSince > 3 else { return }
        appSeen = nil
        let bits = seen.split(separator: "|", omittingEmptySubsequences: false).map(String.init), id = bits[0].lowercased()
        guard d.able, d.unoccupied, d.store.s.chatter, Feature.appTalk.on, now - appAt > (DesktopPet.twisty ? 5 : 420), let lines = Self.lines(id, bits.count > 1 ? bits[1] : "", bits.count > 2 ? bits[2] : "") else { return }
        // A new app gets noticed more readily than one he's already commented on.
        guard roll(appSaid.contains(id) ? 0.12 : 0.45) else { return }
        appAt = now; appSaid.insert(id); p.hop(40); d.remark(lines)
    }
    static func lines(_ id: String, _ kind: String, _ name: String) -> [String]? {
        func has(_ s: String...) -> Bool { s.contains { id.contains($0) } }
        if id.isEmpty || id.hasPrefix("local.glim") || has("zoom.us", "facetime", "teams", "webex") { return nil } // calls are for keeping quiet
        if has("com.verbog.lastfm") { return ["Scrobble scrobble.", "Checking your Last.fm? Am I in your top artists yet?"] }
        if MusicListener.isCider(name: name, bundle: id) || has("com.apple.music", "spotify") { return ["Music app! Is this a dancing song? Pick a dancing song.", "DJ time! I request something bouncy.", "Ooh, what are we listening to?"] }
        if has("xcode", "vscode", "com.apple.terminal", "iterm", "dev.warp", "sublime", "jetbrains", "dev.zed", "todesktop", "nova") || kind.hasSuffix("developer-tools") { return ["Coding time! Are you making me a new toy?", "I'll debug. (I'll sit on the keyboard.)", "Semicolons! Semicolons everywhere.", "Beep boop. I'm helping."] }
        if has("safari", "chrome", "firefox", "thebrowser", "brave", "edgemac", "opera", "vivaldi") { return ["Internet! Look up cats for me.", "So many tabs. I counted. Twice.", "Don't fall down a rabbit hole. Unless it has rabbits."] }
        if has("discord", "mobilesms", "slack", "telegram", "whatsapp", "signal") || kind.hasSuffix("social-networking") { return ["Say hi from me!", "Who's that? Tell them Glim says mrrp.", "Gossip time? I'm listening."] }
        if has("com.apple.finder") { return ["Tidying files? Don't put me in the Bin.", "Ooh, folders. Any snacks in there?"] }
        if has("systempreferences", "systemsettings") { return ["Changing settings? Don't change ME.", "Ooh, the knobs and switches room."] }
        if has("com.apple.notes", "obsidian", "notion", "bear") { return ["Notes! Write 'Glim is great'.", "Ooh, writing stuff down. Very smart."] }
        if has("com.apple.mail", "spark", "outlook", "airmail") { return ["Emails. Good luck.", "Any letters for me?"] }
        if has("ical", "calendar", "fantastical") { return ["What's on today? Is there a nap scheduled?"] }
        if has("photos", "lightroom") || kind.hasSuffix("photography") { return ["Photos! Are there any of me?"] }
        if kind.hasSuffix("games") || has("steam", "epicgames", "minecraft", "battle.net") { return ["Game time! Can I be player two?", "Go go go! I'm cheering! *waves tiny paws*"] }
        if kind.hasSuffix("graphics-design") || has("figma", "adobe", "procreate", "pixelmator", "affinity", "aseprite") { return ["Ooh, art! Draw me! My good side is both sides.", "Pretty colours..."] }
        if kind.hasSuffix("video") || kind.hasSuffix("entertainment") || has("iina", "vlc", "com.apple.tv", "netflix", "youtube") { return ["Movie time? I'll get the snacks.", "Ooh, what are we watching?"] }
        if kind.hasSuffix("productivity") || kind.hasSuffix("business") || has("pages", "numbers", "keynote", "microsoft") { return ["Work mode. I'll be very quiet. (I won't.)", "You've got this."] }
        if kind.hasSuffix("weather") || has("weather") { return ["Checking the weather? I could've told you."] }
        if kind.hasSuffix("education") || kind.hasSuffix("reference") { return ["Learning! Teach me something after."] }
        return nil
    }

    func item() -> NSMenuItem { let i = NSMenuItem(title: "Sit on My Window While I Type", action: #selector(flip), keyEquivalent: ""); i.target = self; i.state = on ? .on : .off; return i }
    @objc private func flip() { on.toggle() }
}
