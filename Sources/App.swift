import AppKit
import SwiftUI

final class LanternWindow: NSWindow { override var canBecomeKey: Bool { true }; override var canBecomeMain: Bool { true } }

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    private var world: World!, desk: DesktopPet!, window: LanternWindow!, item: NSStatusItem!, timer: Timer?, watchdog: DispatchSourceTimer?, last = CACurrentMediaTime(), iconIn = 0.0, owed = 0.0, odd = false, faulted = false, pace = 1 / 60.0
    private let born = CACurrentMediaTime()

    private let updater = Updater()
    /// The lantern fortune in his menu (DeskFortunes.swift). Made once the pet is, since it needs his puppet.
    private lazy var fortune = LanternFortune(world: world, puppet: desk.puppet)
    /// Focus With Me and Remind Me (Errands.swift).
    private lazy var errands = Errands(world, desk)
    func applicationDidFinishLaunching(_ n: Notification) {
        let id = Bundle.main.bundleIdentifier ?? ""
        if !id.isEmpty, let other = NSRunningApplication.runningApplications(withBundleIdentifier: id).first(where: { $0 != .current }) { other.activate(); NSApp.terminate(nil); return }
        let store = PetStore(); world = World(store); world.onOpen = { [weak self] in self?.open() }
        desk = DesktopPet(world); desk.menu = { [weak self] in self?.petMenu() ?? NSMenu() }; Decor.hearing = { [weak self] in self?.desk.music.playing ?? false }
        updater.start()
        _ = errands // reminders left from last time
        store.tick()
        NSApp.mainMenu = mainMenu()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength); let m = NSMenu(); m.delegate = self; item.menu = m
        let host = NSHostingView(rootView: DeviceView(world: world, store: store))
        window = LanternWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize), styleMask: [.borderless, .miniaturizable, .closable], backing: .buffered, defer: false)
        window.contentView = host; window.isOpaque = false; window.backgroundColor = .clear; window.hasShadow = true; window.isMovableByWindowBackground = true
        window.title = "Glim"; window.isReleasedWhenClosed = false; window.delegate = self; window.center(); window.setFrameAutosaveName("PixelLantern")
        if DesktopPet.trace { NSApp.setActivationPolicy(.accessory) } else { open() }
        startFrames()
        // An error inside a frame, or a strange wake from sleep, can leave the timer dead. This notices and starts a new one.
        let w = DispatchSource.makeTimerSource(queue: .main); w.schedule(deadline: .now() + 2, repeating: 2, leeway: .milliseconds(500))
        w.setEventHandler { [weak self] in MainActor.assumeIsolated { guard let self, CACurrentMediaTime() - self.last > 1.5 else { return }; NSLog("Glim: frames had stopped, restarting them"); self.startFrames() } }
        w.resume(); watchdog = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.world.greetDay(); self?.saveNews() }
    }
    /// Says so if his save couldn't be read, instead of quietly starting over.
    private func saveNews() {
        let store = world.store; guard let t = store.trouble else { return }
        if DesktopPet.trace { print("SAVE \(t)"); return }
        let a = NSAlert()
        switch t {
        case .restored(let day): a.messageText = "\(store.s.name) woke up from a backup"; a.informativeText = "His save couldn't be read, so he's back to how he was on \(day). The save that wouldn't open is kept in his folder."
        case .lost: a.messageText = "Glim's save couldn't be read"; a.informativeText = "There was no backup to go back to, so there's a new egg. Nothing was deleted: the old save is kept in his folder. If this happened right after an update, the version before it may still open it."
        case .stuck: a.messageText = "Glim can't look after his save right now"; a.informativeText = "His save couldn't be read or copied, so to keep it safe nothing new is being saved. Check there's space on your disk and that his folder can be opened, then quit Glim and open him again."
        }
        a.addButton(withTitle: "OK"); a.addButton(withTitle: "Show in Finder"); NSApp.activate()
        if a.runModal() == .alertSecondButtonReturn { NSWorkspace.shared.open(store.folder) }
    }
    private func startFrames() {
        timer?.invalidate()
        // 60 a second while there's something to see. With him off the desktop and the lantern shut, 4 is plenty,
        // and 10 while he naps behind something full screen.
        let t = Timer(timeInterval: pace, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.frame() } }
        t.tolerance = pace > 0.02 ? pace / 5 : 0.003; RunLoop.main.add(t, forMode: .common); timer = t
    }
    private func frame() {
        let now = CACurrentMediaTime(), dt = min(pace > 0.02 ? 0.3 : 0.1, now - last); last = now
        world.roomVisible = window.isVisible && window.occlusionState.contains(.visible)
        let shut = !world.roomVisible && world.game == nil && world.bubble == nil
        let want = shut && !desk.showing ? 0.25 : shut && desk.resting ? 0.1 : 1 / 60.0
        if want != pace { pace = want; startFrames() }
        desk.update(dt)
        if DesktopPet.trace, ProcessInfo.processInfo.environment["GLIM_FAULT"] != nil, !faulted, now - born > 6 { faulted = true; print("FAULT"); fflush(stdout); NSException(name: .genericException, reason: "test", userInfo: nil).raise() }
        // Games get all 60 frames. The quiet room is fine on half.
        owed += dt; odd.toggle(); if world.game != nil || odd { world.update(owed); owed = 0 }
        iconIn -= dt; if iconIn <= 0 { iconIn = 2; refreshIcon() }
    }
    private func refreshIcon() {
        let s = world.store.s, mood = world.store.mood, full = PixelCanvas(44, 40)
        let p = Puppet(); p.t = 1
        let img = GlimArt.draw(s.form, s.coat, hat: nil, p.pose(mood, grime: 0), custom: world.store.custom); full.blit(img, -16, -30)
        if let cg = full.image() { let i = NSImage(cgImage: cg, size: NSSize(width: 22, height: 20)); item.button?.image = i; item.button?.setAccessibilityLabel("\(s.name): \(mood.label)"); item.button?.toolTip = "\(s.name): \(mood.label)" }
    }

    @objc func open() { if window.isMiniaturized { window.deminiaturize(nil) }; NSApp.activate(); window.makeKeyAndOrderFront(nil) }
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows f: Bool) -> Bool { open(); return false }
    func applicationShouldTerminateAfterLastWindowClosed(_ a: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ n: Notification) { world?.store.save() }

    // MARK: Menus

    private func add(_ m: NSMenu, _ t: String, _ a: Selector?, _ k: String = "", on: Bool = false) { let i = NSMenuItem(title: t, action: a, keyEquivalent: k); i.target = a == nil ? nil : self; i.state = on ? .on : .off; m.addItem(i) }
    private func petMenu() -> NSMenu { let m = NSMenu(); fill(m); return m }
    func menuNeedsUpdate(_ m: NSMenu) { m.removeAllItems(); fill(m) }
    /// The top level is what you reach for: looking after him, playing, music. What he keeps for you sits under
    /// "My Things", and everything you set once sits under "Settings".
    private func fill(_ m: NSMenu) {
        let s = world.store.s, name = s.name
        add(m, "\(name): \(world.store.away ? "Out exploring" : world.store.mood.label)", nil); m.addItem(.separator())
        add(m, "Open lantern", #selector(open))
        if s.form != .egg, !s.dim, !world.store.away {
            let sub = NSMenu()
            for x in Food.allCases where (s.pantry[x.rawValue] ?? 0) > 0 { let i = NSMenuItem(title: "\(x.title) (\(s.pantry[x.rawValue]!))", action: #selector(feed(_:)), keyEquivalent: ""); i.target = self; i.representedObject = x.rawValue; sub.addItem(i) }
            if sub.items.isEmpty { sub.addItem(NSMenuItem(title: "Pantry is empty", action: nil, keyEquivalent: "")) }
            m.addItem(folder("Feed", sub))
        }
        if desk.able, !world.store.away { m.addItem(desk.kitchen.menu(name)) }
        if s.form != .egg, !s.dim, !world.store.away { add(m, "Wash", #selector(wash)); add(m, s.asleep ? "Wake up" : "Put to bed", #selector(bed)) }
        m.addItem(.separator())
        if desk.able { m.addItem(desk.play.menu(name)) }
        m.addItem(toysMenu())
        if desk.able { m.addItem(askMenu(name)) } else if canTrick { add(m, "Do a trick", #selector(trick)) }
        m.addItem(musicMenu())
        m.addItem(thingsMenu(name))
        m.addItem(.separator())
        add(m, "Roam the desktop", #selector(roam), on: s.roams); if s.roams, !world.store.away { add(m, "Come here", #selector(come)) }
        m.addItem(settingsMenu(name))
        m.addItem(.separator()); add(m, "Check for Updates…", #selector(checkUpdates)); let q = NSMenuItem(title: "Quit Glim", action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""); m.addItem(q)
    }
    private func folder(_ title: String, _ sub: NSMenu) -> NSMenuItem { let i = NSMenuItem(title: title, action: nil, keyEquivalent: ""); i.submenu = sub; return i }
    private var canTrick: Bool { !world.store.away && !world.store.s.dim && Trick.allCases.contains(where: world.store.knows) }
    /// The desktop toys, plus the two balls.
    private func toysMenu() -> NSMenuItem {
        let top = desk.able ? desk.toys.menu() : folder("Toys", NSMenu())
        guard let m = top.submenu else { return top }
        if !m.items.isEmpty { m.addItem(.separator()) }
        add(m, world.ballOut ? "Put the ball away" : "Throw a ball", #selector(ball))
        let bs = NSMenu()
        for p in BallKind.bombChoices { let i = NSMenuItem(title: p == 0 ? "Never" : p == 100 ? "Every time" : "\(p)%", action: #selector(bombs(_:)), keyEquivalent: ""); i.target = self; i.tag = p; i.state = world.store.s.bombChance == p ? .on : .off; bs.addItem(i) }
        m.addItem(folder("Bomb chance", bs))
        return top
    }
    private func askMenu(_ name: String) -> NSMenuItem {
        let sub = NSMenu()
        errands.fill(sub); AskMenu.add(to: sub, world: world, desk: desk); sub.addItem(.separator())
        if canTrick { add(sub, "Do a trick", #selector(trick)); sub.addItem(.separator()) }
        for c in DesktopPet.Caper.allCases { let i = NSMenuItem(title: c.title, action: #selector(caper(_:)), keyEquivalent: ""); i.target = self; i.representedObject = c.rawValue; sub.addItem(i) }
        sub.addItem(.separator())
        for k in Habit.allCases { let i = NSMenuItem(title: k.title, action: #selector(habit(_:)), keyEquivalent: ""); i.target = self; i.representedObject = k.rawValue; sub.addItem(i) }
        sub.addItem(.separator())
        let vs = NSMenu()
        let any = NSMenuItem(title: "Surprise me", action: #selector(visitor(_:)), keyEquivalent: ""); any.target = self; vs.addItem(any); vs.addItem(.separator())
        for k in DesktopPet.Visit.allCases { let i = NSMenuItem(title: k.title, action: #selector(visitor(_:)), keyEquivalent: ""); i.target = self; i.representedObject = k.rawValue; vs.addItem(i) }
        sub.addItem(folder("Invite a visitor", vs))
        let es = NSMenu()
        let r = NSMenuItem(title: "Surprise me", action: #selector(happening(_:)), keyEquivalent: ""); r.target = self; es.addItem(r); es.addItem(.separator())
        for k in Happening.allCases { let i = NSMenuItem(title: k.title, action: #selector(happening(_:)), keyEquivalent: ""); i.target = self; i.representedObject = k.rawValue; es.addItem(i) }
        sub.addItem(folder("Something random", es))
        return folder("Ask \(name) to", sub)
    }
    /// What he's made and kept: letters, diary, dreams, fortunes, doodles and his plant.
    private func thingsMenu(_ name: String) -> NSMenuItem {
        let m = NSMenu()
        if !desk.able { errands.fill(m); AskMenu.add(to: m, world: world, desk: desk); m.addItem(.separator()) } // otherwise they're under "Ask him to"
        add(m, "Letters from \(name)…", #selector(openLetters)); add(m, "\(name)'s Diary…", #selector(openDiary)); m.addItem(world.dreams.menu())
        if Feature.fortunes.on { m.addItem(fortune.menu(name)) }
        if desk.able { m.addItem(desk.doodles.menu(name)) }
        if world.store.s.roams, DeskPlant.on { m.addItem(desk.plant.menu(name)) }
        return folder("My Things", m)
    }
    private func settingsMenu(_ name: String) -> NSMenuItem {
        let m = NSMenu()
        m.addItem(featuresMenu(name))
        if world.store.s.roams {
            let sub = NSMenu()
            for e in DesktopPet.Energy.allCases { let i = NSMenuItem(title: e.title, action: #selector(lively(_:)), keyEquivalent: ""); i.target = self; i.tag = e.rawValue; i.state = desk.energy == e ? .on : .off; sub.addItem(i) }
            m.addItem(folder("How lively", sub))
            add(m, "Nap During Full Screen", #selector(napping), on: desk.naps)
        }
        m.addItem(SoundMenu.item(world.store) { [weak self] in self?.world.say($0, 3) }); m.addItem(WeatherMenu.item { [weak self] in self?.world.around.refresh() })
        return folder("Settings", m)
    }
    /// "Things He Does": one place to switch off whatever he does by himself (see Switches.swift), plus the
    /// switches that already live in other menus, so you don't have to go hunting. Everything starts on.
    private var switches: [(get: @MainActor () -> Bool, set: @MainActor (Bool) -> Void)] = []
    private func featuresMenu(_ name: String) -> NSMenuItem {
        let top = NSMenuItem(title: "Things \(name) Does", action: nil, keyEquivalent: ""), m = NSMenu(); switches = []
        func toggle(_ t: String, _ get: @escaping @MainActor () -> Bool, _ set: @escaping @MainActor (Bool) -> Void) { let i = NSMenuItem(title: t, action: #selector(flip(_:)), keyEquivalent: ""); i.target = self; i.tag = switches.count; i.state = get() ? .on : .off; switches.append((get, set)); m.addItem(i) }
        for g in Feature.Group.allCases {
            if !m.items.isEmpty { m.addItem(.separator()) }
            m.addItem(.sectionHeader(title: g.rawValue))
            for f in Feature.allCases where f.group == g { toggle(f.title, { f.on }, { f.on = $0 }) }
            if g == .talking { toggle("Talking at All", { [unowned self] in world.store.s.chatter }, { [unowned self] in world.store.s.chatter = $0 }); toggle("\(name)'s Voice", { Sound.voiceOn }, { Sound.voiceOn = $0 }) }
            if g == .play { let perch = desk.toys.perch; toggle("Sitting on Your Window While You Type", { perch.on }, { perch.on = $0 }) }
        }
        m.addItem(.separator()); m.addItem(.sectionHeader(title: "Music and the World"))
        let music = desk.music
        toggle("Dancing to Music", { music.on }, { music.on = $0 }); toggle("Singing Along", { music.sings }, { music.sings = $0 })
        toggle("Checking the Weather", { Weatherman.on }, { [unowned self] in Weatherman.on = $0; world.around.refresh() })
        toggle("Napping During Full Screen", { [unowned self] in desk.naps }, { [unowned self] in desk.naps = $0 })
        if switches.contains(where: { !$0.get() }) { m.addItem(.separator()); add(m, "Turn Everything Back On", #selector(allOn)) }
        top.submenu = m; return top
    }
    @objc private func flip(_ i: NSMenuItem) { guard switches.indices.contains(i.tag) else { return }; let s = switches[i.tag]; s.set(!s.get()) }
    @objc private func openDiary() { DiaryWindow.shared.show(name: world.store.s.name) }
    @objc private func allOn() { for s in switches where !s.get() { s.set(true) } }
    /// Now playing, controls for whichever app is playing, and which app to listen to.
    private func musicMenu() -> NSMenuItem {
        let music = desk.music, top = NSMenuItem(title: "Music", action: nil, keyEquivalent: ""), m = NSMenu()
        func item(_ t: String, _ a: Selector?, tag: Int = 0, on: Bool = false) { let i = NSMenuItem(title: t, action: a, keyEquivalent: ""); i.target = a == nil ? nil : self; i.tag = tag; i.state = on ? .on : .off; m.addItem(i) }
        if MusicBox.shared.playing != nil { item("Stop the Lantern's Music", #selector(hush)); m.addItem(.separator()) }
        if let song = music.song {
            item("\(music.playing ? "♪" : "❙❙") \(song.name)", nil)
            if !song.artist.isEmpty { item("    \(song.artist)\(song.album.isEmpty ? "" : " · \(song.album)")  (\(music.from.title))", nil) }
            m.addItem(.separator())
        }
        item(music.playing ? "Pause" : "Play", #selector(control(_:)), tag: 0); item("Next Song", #selector(control(_:)), tag: 1); item("Previous Song", #selector(control(_:)), tag: 2)
        if music.song != nil { item("Love This Song", #selector(control(_:)), tag: 3); if music.from == .cider { item("Add to Library", #selector(control(_:)), tag: 4) } }
        m.addItem(.separator())
        let l = NSMenuItem(title: "Listen To", action: nil, keyEquivalent: ""), ls = NSMenu()
        for (n, src) in MusicListener.Source.allCases.enumerated() { let i = NSMenuItem(title: src.title, action: #selector(listenTo(_:)), keyEquivalent: ""); i.target = self; i.tag = n; i.state = music.source == src ? .on : .off; ls.addItem(i) }
        ls.addItem(.separator()); let t = NSMenuItem(title: Cider.token.isEmpty ? "Cider App Token…" : "Cider App Token (set)…", action: #selector(ciderToken), keyEquivalent: ""); t.target = self; ls.addItem(t)
        l.submenu = ls; m.addItem(l)
        if music.ciderLocked { item("Cider wants an app token", #selector(ciderToken)) }
        let b = NSMenuItem(title: "Album Birthdays", action: nil, keyEquivalent: ""), bs = NSMenu(), now = Date()
        for r in Releases.on(now) { let i = NSMenuItem(title: "Today · \(r.Called) turns \(Releases.age(r, on: now)) 🎉", action: nil, keyEquivalent: ""); bs.addItem(i) }
        if !bs.items.isEmpty { bs.addItem(.separator()) }
        for u in Releases.upcoming(after: now) { bs.addItem(NSMenuItem(title: Releases.menuLine(u.release, date: u.date, days: u.days), action: nil, keyEquivalent: "")) }
        b.submenu = bs; m.addItem(b)
        songOfTheDayMenu(m)
        if let today = todaysListening() { m.addItem(.separator()); item(today, nil) }
        if ListenLog.load().week().plays > 0 { item("How's This Week Going?", #selector(recap)) }
        m.addItem(poemMenu())
        if world.store.s.roams { m.addItem(.separator()); item("Dance to Music", #selector(dance), on: music.on); if music.on { item("Sing Along", #selector(singAlong), on: music.sings) } }
        top.submenu = m; return top
    }
    /// Today's song of the day, with why, a Play button and the past picks. Nothing on the desktop.
    private func songOfTheDayMenu(_ m: NSMenu) {
        let sod = desk.songDay, now = Date()
        func plain(_ t: String, _ a: Selector? = nil) -> NSMenuItem { let i = NSMenuItem(title: t, action: a, keyEquivalent: ""); if a != nil { i.target = self }; return i }
        m.addItem(.separator())
        let top = sod.today(now).map { "Song of the Day: \($0.name)" } ?? "Song of the Day"
        let s = NSMenu(), item = NSMenuItem(title: top, action: nil, keyEquivalent: "")
        if let p = sod.today(now) {
            s.addItem(plain("\(p.name) · \(p.artist)"))
            s.addItem(plain("“\(p.reason)”"))
            s.addItem(.separator())
            s.addItem(plain("Play in Music", #selector(playSongOfTheDay)))
        } else {
            s.addItem(plain(ListenLog.load().plays.isEmpty ? "Not enough songs yet. He needs a few he's heard properly." : "No pick yet today. He picks in the morning, from songs he's heard."))
        }
        s.addItem(.separator())
        s.addItem(plain(sod.today(now) == nil ? "Pick One Now" : "Pick Another", #selector(pickSongOfTheDayNow)))
        let past = NSMenu(), pm = NSMenuItem(title: "Past Picks", action: nil, keyEquivalent: "")
        for p in sod.history.suffix(10).reversed() { past.addItem(plain("\(p.day) · \(p.name) · \(p.artist)")) }
        if past.items.isEmpty { past.addItem(plain("None yet")) }
        pm.submenu = past; s.addItem(pm)
        item.submenu = s; m.addItem(item)
    }
    @objc private func pickSongOfTheDayNow() { desk.pickSongOfTheDayNow() }
    /// Starts today's pick in the Music app. Cider isn't wired up for this yet.
    @objc private func playSongOfTheDay() {
        guard let p = desk.songDay.today() else { return }
        let q = { (t: String) in t.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") }
        let src = "tell application \"Music\"\nplay (first track of library playlist 1 whose name is \"\(q(p.name))\" and artist is \"\(q(p.artist))\")\nend tell"
        DispatchQueue.global().async { var e: NSDictionary?; NSAppleScript(source: src)?.executeAndReturnError(&e); if let e { NSLog("Glim: Music said no: \(e)") } }
    }

    /// "12 songs today · mostly Jane Remover", from what he's counted himself.
    private func todaysListening() -> String? {
        let today = PetStore.stamp(Date()), mine = world.store.s.life.memories.filter { $0.key.hasPrefix("artist:") && $0.value.day == today }
        let n = mine.values.reduce(0) { $0 + $1.today }
        guard n > 0, let top = mine.max(by: { $0.value.today < $1.value.today })?.value else { return nil }
        return "\(n) song\(n == 1 ? "" : "s") today\(top.today > 1 ? " · mostly \(top.note)" : "")"
    }
    @objc private func control(_ i: NSMenuItem) { let all: [MusicListener.Control] = [.playPause, .next, .previous, .love, .library]; desk.musicControl(all[i.tag]) }
    @objc private func recap() { desk.recapAloud() }
    /// Poems he's written about songs: ask for a new one about what's playing, or read one of the last few again.
    private func poemMenu() -> NSMenuItem {
        let top = NSMenuItem(title: "Poems", action: nil, keyEquivalent: ""), m = NSMenu()
        let write = NSMenuItem(title: "Write One About This Song", action: #selector(writePoem), keyEquivalent: ""); write.target = self; m.addItem(write)
        let book = desk.poems.poems
        if !book.isEmpty {
            m.addItem(.separator()); m.addItem(.sectionHeader(title: "Poem Book"))
            for (i, p) in book.enumerated().reversed().prefix(12) {
                let t = p.song.isEmpty ? Poems.title(p.text) : "\(p.song): \(Poems.title(p.text))"
                let it = NSMenuItem(title: t, action: #selector(readPoem(_:)), keyEquivalent: ""); it.target = self; it.tag = i; m.addItem(it)
            }
        }
        top.submenu = m; return top
    }
    @objc private func writePoem() { desk.writePoem() }
    @objc private func readPoem(_ i: NSMenuItem) { desk.poemAloud(i.tag) }
    @objc private func openLetters() { LettersWindow.shared.show(name: world.store.s.name) }
    @objc private func listenTo(_ i: NSMenuItem) { desk.music.source = MusicListener.Source.allCases[i.tag] }
    /// A little box asking for one line of text. Nil if cancelled.
    private func askFor(_ title: String, _ info: String, _ now: String, secret: Bool = false) -> String? {
        let a = NSAlert(); a.messageText = title; a.informativeText = info; a.addButton(withTitle: "Save"); a.addButton(withTitle: "Cancel")
        let f: NSTextField = secret ? NSSecureTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24)) : NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        f.stringValue = now; a.accessoryView = f; a.window.initialFirstResponder = f
        NSApp.activate(); return a.runModal() == .alertFirstButtonReturn ? f.stringValue : nil
    }
    @objc private func ciderToken() {
        guard let t = askFor("Cider App Token", "In Cider, turn its API on under Settings > Connectivity, make a token under Manage External Application Access, and paste it here. Leave it empty if Cider doesn't ask for one. If the Last.fm app already has one, Glim uses that.", Cider.token, secret: true) else { return }
        Cider.token = t
    }
    @objc private func feed(_ i: NSMenuItem) { if let r = i.representedObject as? String, let f = Food(rawValue: r) { world.store.feed(f) } }
    @objc private func wash() { world.store.wash() }
    @objc private func bed() { world.store.s.asleep ? world.store.wake() : world.store.sleep() }
    @objc private func checkUpdates() { updater.check(quietly: false) }
    @objc private func dance() { desk.music.on.toggle() }
    @objc private func singAlong() { desk.music.sings.toggle() }
    @objc private func roam() { world.store.s.roams.toggle() }
    @objc private func caper(_ i: NSMenuItem) { if let r = i.representedObject as? String, let c = DesktopPet.Caper(rawValue: r) { desk.ask(c) } }
    @objc private func happening(_ i: NSMenuItem) { desk.surprise((i.representedObject as? String).flatMap(Happening.init(rawValue:))) }
    @objc private func visitor(_ i: NSMenuItem) { desk.invite((i.representedObject as? String).flatMap(DesktopPet.Visit.init(rawValue:))) }
    @objc private func habit(_ i: NSMenuItem) { if let r = i.representedObject as? String, let h = Habit(rawValue: r) { desk.ask(h) } }
    @objc private func lively(_ i: NSMenuItem) { if let e = DesktopPet.Energy(rawValue: i.tag) { desk.energy = e } }
    @objc private func napping() { desk.naps.toggle() }
    @objc private func bombs(_ i: NSMenuItem) { world.store.s.bombChance = i.tag }
    @objc private func ball() { world.ballOut.toggle() }
    @objc private func trick() { if let k = Trick.allCases.filter(world.store.knows).randomElement() { world.store.practise(k) } }
    @objc private func hush() { MusicBox.shared.stop() }
    @objc private func come() { desk.comeHere() }
    private func mainMenu() -> NSMenu {
        let bar = NSMenu()
        func sub(_ t: String, _ items: [(String, Selector, String)]) { let h = NSMenuItem(), m = NSMenu(title: t); for i in items { m.addItem(NSMenuItem(title: i.0, action: i.1, keyEquivalent: i.2)) }; h.submenu = m; bar.addItem(h) }
        sub("Glim", [("About Glim", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""), ("Check for Updates…", #selector(checkUpdates), ""), ("Hide Glim", #selector(NSApplication.hide(_:)), "h"), ("Quit Glim", #selector(NSApplication.terminate(_:)), "q")])
        sub("Edit", [("Undo", Selector(("undo:")), "z"), ("Cut", #selector(NSText.cut(_:)), "x"), ("Copy", #selector(NSText.copy(_:)), "c"), ("Paste", #selector(NSText.paste(_:)), "v"), ("Select All", #selector(NSText.selectAll(_:)), "a")])
        sub("Window", [("Minimise", #selector(NSWindow.performMiniaturize(_:)), "m"), ("Close", #selector(NSWindow.close), "w")])
        return bar
    }
}

@main struct Main {
    @MainActor static func main() {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--icon"), i + 1 < args.count { Shots.icon(args[i + 1]); return }
        if let i = args.firstIndex(of: "--shots"), i + 1 < args.count { Shots.run(args[i + 1]); return }
        if let i = args.firstIndex(of: "--desk"), i + 1 < args.count { Shots.desk(args[i + 1]); return }
        if let i = args.firstIndex(of: "--chat"), i + 1 < args.count { Shots.chat(args[i + 1]); return }
        let app = NSApplication.shared, d = AppDelegate(); app.delegate = d; app.setActivationPolicy(.regular); app.run(); _ = d
    }
}

/// Developer tools: draws the app icon, and renders every screen to PNGs for checking.
@MainActor enum Shots {
    static func icon(_ dir: String) {
        let c = PixelCanvas(64, 64)
        for y in 0..<64 { for x in 0..<64 { let dx = max(0, abs(Double(x) - 31.5) - 17), dy = max(0, abs(Double(y) - 31.5) - 17); if dx * dx + dy * dy < 121 { c.set(x, y, mix(0x4A3F8F, 0x1B1540, (Double(y) / 64 * 8 + ((x + y) & 1 == 0 ? 0.3 : -0.3)).rounded() / 8)) } } }
        for i in 0..<16 { let x = 8 + Int(SceneArt.noise(i) * 48), y = 8 + Int(SceneArt.noise(i + 50) * 26); c.set(x, y, 0xE9E2FF) }
        c.glow(18, 24, 20, 0xFFC65C, 0.5)
        c.blit(GlimArt.draw(.beacon, .dusk, hat: nil, { var p = Pose(t: 0.8); p.mouth = .grin; p.blush = true; return p }()), -6, -12)
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        for (n, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256), ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
            let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            ctx.interpolationQuality = px < 64 ? .high : .none; ctx.draw(c.image()!, in: CGRect(x: 0, y: 0, width: px, height: px))
            _ = CustomLook.write(ctx.makeImage()!, to: URL(fileURLWithPath: "\(dir)/icon_\(n).png"))
        }
    }
    /// A contact sheet of everything he does on the desktop.
    static func desk(_ dir: String) {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        var s = Save(); s.form = .wick; s.clean = 100
        func cell(_ set: (Puppet) -> Void, _ fx: Double = 60, _ fy: Double = 108, form: Form, flip: Bool = false) -> PixelCanvas {
            s.form = form; let p = Puppet(); p.t = 20; p.flip = flip; p.tall = form == .wick ? 34 : 50; set(p); let c = PixelCanvas(120, 120); p.draw(c, s, .content, custom: nil, fx: fx, fy: fy); return c
        }
        func sheet(_ name: String, _ cells: [PixelCanvas]) { let o = PixelCanvas(120 * 6, 120 * ((cells.count + 5) / 6)); o.clear(0xFF6C8FA8); for (i, c) in cells.enumerated() { o.blit(c, i % 6 * 120, i / 6 * 120) }; if let im = o.upscaled(2).image() { _ = CustomLook.write(im, to: URL(fileURLWithPath: "\(dir)/\(name).png")) } }
        for (n, form, q) in [("early", Form.wick, 0.36), ("late", .beacon, 0.86)] { sheet(n, Habit.allCases.enumerated().map { i, h in cell({ $0.start(.habit(h), h.length); $0.actSeed = Double(i % 6) / 6; $0.actAge = h.length * q }, 60, h == .fishing ? 78 : 108, form: form, flip: n == "late" && i % 2 == 0) }) }
        let f = Form.wick
        sheet("singed", [cell({ $0.soot = 5; $0.start(.singed, 3.7); $0.actAge = 0.5 }, form: f), cell({ $0.soot = 5; $0.start(.singed, 3.7); $0.actAge = 1 }, form: .beacon), cell({ $0.soot = 5; $0.start(.singed, 3.7); $0.actAge = 3 }, form: .flicker), cell({ $0.soot = 5; $0.start(.blasted, 3.7); $0.actAge = 0.2 }, form: .flicker), cell({ $0.soot = 5; $0.start(.singed, 3.7); $0.actAge = 0.5 }, form: .flicker), cell({ $0.soot = 5; $0.start(.splat, 2); $0.stance = .rightWall }, 108, 60, form: .flicker)])
        let bombs = PixelCanvas(40 * 6, 40), frames = PixelCanvas(170 * 4, 170 * 2); bombs.clear(0xFF6C8FA8); frames.clear(0xFF6C8FA8)
        for (i, b) in [(0.0, 1.0, false), (0, 1, true), (1, 0.7, true), (3, 0.5, true), (5, 0.25, true), (0.3, 0.05, true)].enumerated() { bombs.blit(BombArt.bomb(b.0, left: b.1, lit: b.2, hot: i == 5, t: Double(i) * 0.06), i * 40, 0) }
        for (i, t) in [0.03, 0.12, 0.25, 0.42, 0.7, 1.15, 1.8, 2.5].enumerated() { frames.blit(BombArt.boom(t, seed: 3, grounded: true), i % 4 * 170, i / 4 * 170) }
        for (n, c, k) in [("bombs", bombs, 6), ("boom", frames, 2)] { if let im = c.upscaled(k).image() { _ = CustomLook.write(im, to: URL(fileURLWithPath: "\(dir)/\(n).png")) } }
        let jokes: [PixelCanvas] = [JokeArt.whoopee(0, size: 1, limp: false, blowing: false, t: 0), JokeArt.whoopee(2, size: 0.6, limp: false, blowing: true, t: 1), JokeArt.whoopee(0, size: 1, limp: true, blowing: false, t: 0), JokeArt.bowling(0.4, broken: 0), JokeArt.bowling(0, broken: 1), JokeArt.egg(0, cracks: 0, shake: 0),
            JokeArt.egg(0.5, cracks: 2, shake: 0), JokeArt.egg(0, cracks: 3, shake: 0), JokeArt.jelly(flat: 0, bites: 0), JokeArt.jelly(flat: 0.6, bites: 0), JokeArt.jelly(flat: 0, bites: 2), JokeArt.runner(0.5, legs: true, run: 1, tired: false, glad: false, left: false),
            JokeArt.runner(0.5, legs: true, run: 1, tired: true, glad: false, left: false), JokeArt.runner(0.5, legs: true, run: 1, tired: false, glad: true, left: true), JokeArt.mini(0.3, 1), JokeArt.mini(1, 5), JokeArt.disco(0, on: false), JokeArt.disco(2, on: true),
            JokeArt.chicken(1, left: false, angry: true, peck: false), JokeArt.chicken(2.5, left: true, angry: true, peck: false), JokeArt.chicken(0, left: false, angry: true, peck: true), JokeArt.chicken(0, left: false, angry: false, peck: false)]
        let js = PixelCanvas(40 * 6, 40 * 4); js.clear(0xFF6C8FA8); for (i, b) in jokes.enumerated() { js.blit(b, i % 6 * 40, i / 6 * 40) }
        let fx = PixelCanvas(340, 170); fx.clear(0xFF6C8FA8); fx.blit(JokeArt.lights(3, 9.4), 0, 0); fx.blit(JokeArt.puff(0.2, 0.5), 170, 0)
        for (n, c, k) in [("jokes", js, 6), ("fx", fx, 3)] { if let im = c.upscaled(k).image() { _ = CustomLook.write(im, to: URL(fileURLWithPath: "\(dir)/\(n).png")) } }
        sheet("outfits", [cell({ _ in s.worn = [.scarf, .party, .shades] }, form: .flicker), cell({ _ in s.worn = [.headphones, .beanie, .goggles, .flower] }, form: .flicker), cell({ _ in s.worn = [.scarf, .crown, .bow] }, form: .beacon), cell({ _ in s.worn = [.toadstool, .shades, .headphones] }, form: .beacon), cell({ _ in s.worn = [.topper, .scarf, .goggles] }, form: .wick), cell({ _ in s.worn = [.wizard, .flower, .scarf, .shades] }, form: .ember)])
        s.worn = []
        let guests: [PixelCanvas] = [VisitArt.bird(0, flying: false, left: false), VisitArt.bird(0.1, flying: true, left: true), VisitArt.snail(0, left: false), VisitArt.snail(0, left: true, zoom: true), VisitArt.coin(0.3), VisitArt.cookie(), VisitArt.present(open: false, inside: 0, t: 0), VisitArt.present(open: true, inside: 1, t: 1), VisitArt.sock(), VisitArt.cake(), VisitArt.fly(0), VisitArt.frog(0, hopping: false, left: false), VisitArt.frog(0, hopping: true, left: false), VisitArt.tumbleweed(0.4), VisitArt.ghost(0, boo: false, wave: true, alpha: 1), VisitArt.ghost(0.5, boo: true, wave: false, alpha: 0.7)]
        let gs = PixelCanvas(40 * 8, 80); gs.clear(0xFF6C8FA8); for (i, b) in guests.enumerated() { gs.blit(b, (i % 8) * 40, (i / 8) * 40) }; if let im = gs.upscaled(5).image() { _ = CustomLook.write(im, to: URL(fileURLWithPath: "\(dir)/guests.png")) }
        let sk = PixelCanvas(260, 130); sk.clear(0xFF22304A); sk.blit(VisitArt.ufo(0.3, beam: 1), 0, 0); sk.blit(VisitArt.star(0, left: true), 130, 0); if let im = sk.upscaled(4).image() { _ = CustomLook.write(im, to: URL(fileURLWithPath: "\(dir)/sky.png")) }
        sheet("tricks", [cell({ $0.statue = 3 }, form: .beacon), cell({ $0.gum = 0.8; $0.start(.stuck, 2) }, form: .flicker), cell({ $0.gum = 1 }, form: .beacon), cell({ $0.float = 30 }, form: .flicker), cell({ $0.tint = 0xE5483A; $0.start(.startle, 1) }, form: .flicker), cell({ $0.size = 0.3 }, form: .flicker), cell({ $0.groove = 0.02; $0.grooveCount = 2 }, form: .beacon), cell({ $0.groove = 0.5; $0.grooveCount = 3 }, form: .beacon), cell({ $0.groove = 0.1; $0.grooveCount = 13 }, form: .beacon)])
        sheet("music", [cell({ $0.groove = 0.3; $0.held = .guitar }, form: .beacon), cell({ $0.groove = 0.3; $0.held = .lighter }, form: .beacon), cell({ $0.groove = 0.3; $0.held = .glowsticks }, form: .beacon), cell({ $0.singing = 2; $0.held = .mic }, form: .beacon), cell({ $0.singing = 2; $0.held = .mic; $0.flip = true }, form: .flicker), cell({ $0.groove = 0.3; $0.rain = 5 }, form: .beacon), cell({ $0.start(.brood, 5); $0.held = .katana; $0.lolly = true; $0.moody = 1 }, form: .beacon), cell({ $0.start(.brood, 5); $0.held = .katana; $0.lolly = true; $0.moody = 1 }, form: .flicker)])
        let pose = PixelCanvas(120, 120); pose.clear(0xFFD9DDE3); pose.blit(cell({ $0.start(.brood, 5); $0.held = .katana; $0.lolly = true; $0.moody = 1 }, form: .beacon), 0, 0)
        let half = PixelCanvas(120, 120); half.clear(0xFF2B3A4C); half.blit(cell({ $0.start(.brood, 5); $0.held = .katana; $0.lolly = true; $0.moody = 0.5 }, form: .beacon), 0, 0)
        let both = PixelCanvas(240, 120); both.blit(half, 0, 0); both.blit(pose, 120, 0); if let im = both.upscaled(3).image() { _ = CustomLook.write(im, to: URL(fileURLWithPath: "\(dir)/pose.png")) }
        let more: [PixelCanvas] = [JokeArt.magnet(0.4), JokeArt.paint(0.3), JokeArt.shrink(0.7), JokeArt.ice(0.2), JokeArt.gum(0, stretch: 0), JokeArt.gum(0, stretch: 0.5), JokeArt.plane(0, left: false), JokeArt.plane(-0.4, left: true)]
        let ms = PixelCanvas(40 * 8, 40); ms.clear(0xFF6C8FA8); for (i, b) in more.enumerated() { ms.blit(b, i * 40, 0) }; if let im = ms.upscaled(6).image() { _ = CustomLook.write(im, to: URL(fileURLWithPath: "\(dir)/more.png")) }
        sheet("goofy", [cell({ $0.tint = 0x3E7CC9 }, form: .flicker), cell({ $0.tint = 0xE5483A; $0.flip = true }, form: .beacon), cell({ $0.size = 0.5 }, form: .flicker), cell({ $0.ice = 2 }, form: .flicker), cell({ $0.start(.stuck, 3); $0.actAge = 0.3 }, form: .flicker), cell({ $0.gear = .flag; $0.walking = true; $0.stride = 1 }, form: .flicker),
            cell({ $0.start(.habit(.hiccups), 7.5); $0.actAge = 0.65 }, form: .flicker), cell({ $0.start(.dragged, 1) }, form: .beacon), cell({ $0.start(.shiver, 1.6); $0.actAge = 0.3 }, form: .flicker), cell({ $0.tint = 0x66B155; $0.size = 0.5 }, form: .beacon)])
        sheet("ouch", [cell({ $0.start(.ouch, 2); $0.actAge = 0.15 }, form: .flicker), cell({ $0.start(.ouch, 2); $0.actAge = 0.6; $0.flip = true }, form: .flicker), cell({ $0.start(.splat, 2) }, form: .flicker)])
        sheet("moves", [cell({ $0.stance = .rightWall; $0.walking = true; $0.stride = 1 }, 108, 60, form: f), cell({ $0.stance = .leftWall; $0.flip = true }, 12, 60, form: f), cell({ $0.stance = .roof; $0.bat = true }, 60, 12, form: f), cell({ $0.gear = .balloon }, form: f), cell({ $0.gear = .parasol }, form: .beacon), cell({ $0.mound = true; $0.sink = 18 }, form: f),
            cell({ $0.mound = true; $0.sink = 999 }, form: f), cell({ $0.start(.purr, 2); $0.actAge = 1 }, form: f), cell({ $0.start(.giggle, 2); $0.actAge = 1 }, form: f), cell({ $0.start(.dizzy, 2); $0.actAge = 1 }, form: .beacon), cell({ $0.start(.crouch, 2); $0.actAge = 1 }, form: f), cell({ $0.stance = .rightWall; $0.start(.splat, 2) }, 108, 60, form: .beacon)])
    }
    static func chat(_ text: String) {
        let store = PetStore(folder: FileManager.default.temporaryDirectory.appendingPathComponent("glim-chat-check")), brain = Brain(); store.s.form = .beacon
        var done = false; Task { await brain.send(text, store); done = true }
        while !done { RunLoop.main.run(until: Date().addingTimeInterval(0.1)) }
        print(brain.smart ? "model:" : "script:", brain.log.last?.text ?? "nothing")
    }
    static func run(_ dir: String) {
        _ = NSApplication.shared; Sound.shared.enabled = false
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let store = PetStore(folder: URL(fileURLWithPath: dir).appendingPathComponent("save")), world = World(store)
        store.s.form = .beacon; store.s.coat = .dusk; store.s.hats = [.scarf, .crown, .shades]; store.s.worn = [.scarf, .crown, .shades]; store.s.coins = 312; store.s.food = 64; store.s.joy = 88; store.s.energy = 47; store.s.clean = 20
        store.s.messes = [0.85]; store.s.sound = false; store.s.album = [Ancestor(name: "Pip", form: .ember, coat: .fern, hat: .bow, days: 12)]
        func shot(_ name: String, _ tray: Tray, board: Int = 0) {
            world.render()
            let v = NSHostingView(rootView: DeviceView(world: world, store: store, tray: tray, board: board)); v.frame = NSRect(origin: .zero, size: v.fittingSize)
            let w = NSWindow(contentRect: v.frame, styleMask: .borderless, backing: .buffered, defer: false); w.isOpaque = false; w.backgroundColor = .clear; w.contentView = v
            RunLoop.main.run(until: Date().addingTimeInterval(0.25)); v.layoutSubtreeIfNeeded()
            guard let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { return }
            v.cacheDisplay(in: v.bounds, to: rep); try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
        }
        world.roomVisible = true
        for f in [Form.spark, .wick, .beacon] { store.s.form = f; world.say("Hello up there!"); shot("bubble-\(f.rawValue)", .home); world.bubble = nil }
        // The desktop speech bubble on its own, sized the way DesktopPet sizes it, with a short line and two long ones that must wrap whole.
        for (i, t) in ["Shaabang!", "marroW. First brakence album in four years. Worth the wait.", String(repeating: "Long line, every word kept. ", count: 3)].enumerated() {
            let b = NSHostingView(rootView: SpeechBubble(text: t)); b.frame = NSRect(origin: .zero, size: b.fittingSize); b.layoutSubtreeIfNeeded()
            if let rep = b.bitmapImageRepForCachingDisplay(in: b.bounds) { b.cacheDisplay(in: b.bounds, to: rep); try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: "\(dir)/desk-bubble-\(i).png")) }
        }
        shot("home", .home); shot("feed", .feed); shot("play", .play); shot("closet", .closet); shot("chat", .chat); shot("settings", .settings); shot("journal", .journal); store.startFocus(25); shot("focus", .focus); store.stopFocus()
        store.s.form = .wick; store.s.worn = [.goggles, .headphones]; store.s.messes = []; store.s.clean = 90; store.s.energy = 80
        store.s.life.plots = [Plot(), Plot(crop: .glowcap, grown: 9, water: 30), Plot(crop: .dewmelon, grown: 60, water: 0), Plot(crop: .sunroot, grown: 45, water: 3)]
        store.s.life.recipes = [.berrypie, .goldensoup, .mysterymush]; store.s.pantry["sunroot"] = 3; store.s.pantry["berrypie"] = 1; store.s.life.skill = ["spin": 100, "boing": 62, "tumble": 20]
        store.s.life.day = PetStore.stamp(Date()); store.s.life.wishes = ["bath", "cook", "ball"]; store.s.life.counts = ["bath": 1, "ball": 4]; store.s.life.finds = ["acorn": 2, "seaglass": 1, "moonpebble": 1, "tinwhistle": 1]; store.s.life.visitor = .button; store.s.life.visitorLeaves = Date().addingTimeInterval(900)
        store.s.life.postcards = [Postcard(place: .tinharbor, date: Date(), form: .wick, coat: .dusk, hat: .goggles)]
        shot("life", .home, board: 1); shot("garden", .garden); shot("cook", .cook); shot("travel", .travel); shot("tricks", .tricks); shot("wishes", .wishes); shot("music", .music); shot("finds", .finds)
        for (k, q) in [(Trick.backflip, 0.35), (.tumble, 0.4), (.spin, 0.12)] { world.roomPet.start(.trick(k, true), k.length); world.roomPet.actAge = k.length * q; shot("trick-\(k.rawValue)", .tricks); world.roomPet.start(.idle, 0) }
        store.s.life.trip = .cloudorchard; store.s.life.tripEnd = Date().addingTimeInterval(4210); shot("away", .travel); store.s.life.trip = nil
        for g in GameKind.allCases {
            world.play(g); let game = world.game!
            for i in 0..<(g == .rolyHill ? 95 : 130) { if !game.over { if g == .starFishing { if i > 40 { game.held.insert(.action) } } else if i == 80 { game.press(.action) }; game.update(1 / 30.0) } }
            shot("game-\(g.rawValue)", .home); world.quitGame()
        }
        store.s.form = .egg; store.s.warmth = 35; store.s.shell = .butter; shot("egg", .home)
        // Press real buttons with synthetic mouse events and report what happened.
        store.s.form = .beacon; store.s.shell = .moss; store.s.messes = [0.5]; store.s.clean = 10; store.s.food = 40; store.s.asleep = false; store.s.pantry = ["moonberry": 5]
        let v = NSHostingView(rootView: DeviceView(world: world, store: store)), w = LanternWindow(contentRect: NSRect(origin: .zero, size: v.fittingSize), styleMask: .borderless, backing: .buffered, defer: false)
        w.isReleasedWhenClosed = false; w.contentView = v; w.alphaValue = 0.01; w.makeKeyAndOrderFront(nil); RunLoop.main.run(until: Date().addingTimeInterval(0.4))
        func press(_ x: Double, _ y: Double) {
            let p = NSPoint(x: 8 + x * 2, y: v.bounds.height - 8 - y * 2)
            for t in [NSEvent.EventType.leftMouseDown, .leftMouseUp] { w.sendEvent(NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!); RunLoop.main.run(until: Date().addingTimeInterval(0.12)) }
            RunLoop.main.run(until: Date().addingTimeInterval(0.35))
        }
        func check(_ ok: Bool, _ m: String) { print(ok ? "pass" : "FAIL", m) }
        press(127, 300); check(store.s.clean > 99 && store.s.messes.isEmpty, "Wash tool washes")
        press(170, 300); check(store.s.asleep, "Sleep tool sleeps"); press(170, 300); check(!store.s.asleep, "Wake tool wakes")
        press(41, 300); let f0 = store.s.food; press(130, 362); check(store.s.food > f0, "Pantry opens and feeds (\(Int(f0)) to \(Int(store.s.food)))")
        press(30, 210); press(84, 300); press(176, 362); check(world.game != nil, "Games opens and starts a game")
        press(30, 210); check(world.game == nil, "Stop ends the game"); press(30, 210); press(127, 300); check(store.s.baths >= 2, "Back returns to the tools")
        let pets = store.s.pets; press(106, 170); check(store.s.pets > pets, "Clicking the pet pets it")
        store.s.form = .wick; store.s.dim = false; store.s.energy = 90; store.s.food = 80; store.s.life.plots = [Plot(), Plot(), Plot(), Plot(crop: .glowcap, grown: 20, water: 5)]; store.s.life.seeds = ["glowcap": 1]; store.s.pantry["glowcap"] = 0
        UserDefaults.standard.set("glowcap", forKey: "lastSeed")
        press(150, 267); press(41, 300); press(41, 260); check(store.s.life.plots[0].crop == .glowcap, "Adventure tab, garden, plants a pot"); press(170, 260); check((store.s.pantry["glowcap"] ?? 0) >= 2, "Ripe pot is picked")
        press(30, 210); press(170, 300); let e0 = store.s.energy; press(173, 268); check(store.s.energy < e0, "Tricks trains")
        press(30, 210); press(127, 346); press(30, 210); press(127, 300); press(172, 362); check(store.away, "Travel sets off"); w.close(); store.callHome()
        // Play both new games with a simple scripted player.
        var caught = 0, rounds = 0, i = 0 // it fishes blind, so give it a few goes
        while caught == 0, rounds < 12 { let fish = StarFishing(.starFishing, store.s, nil); i = 0; while !fish.over, i < 3000 { if i % 60 < 36 { fish.held.insert(.action) } else { fish.held.remove(.action) }; fish.update(1 / 30.0); i += 1 }; caught = fish.over ? fish.score : -1; rounds += 1 }
        check(caught > 0, "Star Fishing plays to the end and scores")
        let tower = SnackTower(.snackTower, store.s, nil); i = 0
        while !tower.over, i < 6000 { tower.update(1 / 30.0); i += 1; if i % 47 == 0 { tower.press(.action) } }
        check(tower.over, "Snack Tower ends when a snack misses (score \(tower.score))")
        for r in Reel.allCases { let a = Composer.render(r); check(a.count > 44100 * 10 && a.allSatisfy { $0.isFinite && abs($0) <= 0.71 } && a.contains { abs($0) > 0.3 }, "\(r.title) renders \(a.count / 44100)s of clean sound") }
        print(store.mood.label, Senses.battery.map { "battery \($0.level)" } ?? "no battery", "idle \(Int(Senses.idleSeconds))s", "smart chat \(world.brain.smart)")
    }
}
