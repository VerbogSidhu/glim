import AppKit
import Network

/// Watches for the very specific things in Quirks.swift and lets Glim remark on them, now and then.
/// Nothing here needs a permission prompt, and nothing is kept but counts and times: which app is in front (by its bundle id),
/// that keys were pressed or the page scrolled (never what), that the clipboard changed (never what's on it), drives coming
/// and going, screens, the network being up or down, free disk space, Low Power Mode, the time zone and the battery.
@MainActor final class Noticer: NSObject {
    static var on: Bool { get { UserDefaults.standard.object(forKey: "quirksOn") as? Bool ?? true } set { UserDefaults.standard.set(newValue, forKey: "quirksOn") } }
    private unowned let world: World
    private var book = QuirkBook.load()
    private let born = Date(), net = NWPathMonitor()
    private var second = 0.0, minuteIn = 20.0, hops: [Double] = [], copies: [Double] = [], paste = NSPasteboard.general.changeCount, clock = 0.0
    private var typing = 0.0, scrolling = 0.0, caps = 0.0, front: (id: String, name: String, since: Double, used: Double)?
    private var screens = NSScreen.screens.count, lastBattery: Int?, lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled, zone = (TimeZone.current.identifier, TimeZone.current.secondsFromGMT())
    private var online: Bool?, offlineSince: Double?, lunch = (day: 0.0, here: 0.0, left: false)
    private var started = false

    init(_ w: World) { world = w; super.init() }

    /// Starts listening. Safe to call more than once.
    func start() {
        guard !started else { return }
        started = true
        if let a = NSWorkspace.shared.frontmostApplication { front = (a.bundleIdentifier ?? "", a.localizedName ?? "that", clock, 0) }
        let ws = NSWorkspace.shared.notificationCenter, nc = NotificationCenter.default
        ws.addObserver(self, selector: #selector(switched(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        ws.addObserver(self, selector: #selector(mounted(_:)), name: NSWorkspace.didMountNotification, object: nil)
        ws.addObserver(self, selector: #selector(unmounted(_:)), name: NSWorkspace.didUnmountNotification, object: nil)
        nc.addObserver(self, selector: #selector(screensChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        nc.addObserver(self, selector: #selector(powerChanged), name: .NSProcessInfoPowerStateDidChange, object: nil)
        nc.addObserver(self, selector: #selector(zoneChanged), name: .NSSystemTimeZoneDidChange, object: nil)
        net.pathUpdateHandler = { [weak self] path in let up = path.status == .satisfied; DispatchQueue.main.async { MainActor.assumeIsolated { self?.network(up) } } }
        net.start(queue: DispatchQueue(label: "glim.noticer.net"))
    }

    /// Up and about, chatty, not napping through a film, and not already mid-sentence.
    private var free: Bool {
        let st = world.store, s = st.s
        return Self.on && s.form != .egg && !s.dim && !s.asleep && !st.away && s.chatter && st.focusEnd == nil && !world.hushed && world.bubble == nil && world.game == nil
    }
    /// Says it if he's free and hasn't said it lately. Returns whether he did.
    @discardableResult private func notice(_ q: Quirk, n: Int? = nil, fill: [String: String] = [:]) -> Bool {
        guard free, !book.resting(q), let line = book.say(q, n: n, fill: fill) else { return false }
        book.save()
        world.say(line, 5)
        let p = world.deskPet, r = world.roomPet
        func act(_ a: Puppet.Act, _ s: Double) { for x in [p, r] where !x.busy { x.start(a, s) } }
        switch q {
        case .appHopping: act(.dizzy, 2)
        case .capsLock, .offline, .screenRemoved: act(.startle, 0.8)
        case .driveIn, .preview, .console, .screenshot: act(.sniff, 1.6)
        case .screenAdded, .online, .fullPower: act(.happy, 1.4); p.hop(50)
        case .noLunch, .fridayLate, .lateTyping, .uptime: act(.purr, 1.6)
        case .lowPower: p.burst(.zed, 2, color: 0xCFE8FF, y: -30)
        case .photoBooth: act(.happy, 1.2)
        default: if q.isApp { p.hop(36) }
        }
        return true
    }

    /// From the world's clock, every frame. The real work happens about once a second.
    func update(_ dt: Double) {
        if !started { start() }
        second += dt; clock += dt
        guard second >= 1 else { return }
        let dt = second; second = 0
        input(dt)
        minuteIn -= dt; if minuteIn <= 0 { minuteIn = 60; slow() }
    }

    // MARK: You

    private func input(_ dt: Double) {
        let src = CGEventSourceStateID.combinedSessionState
        let k = CGEventSource.secondsSinceLastEventType(src, eventType: .keyDown), sc = CGEventSource.secondsSinceLastEventType(src, eventType: .scrollWheel)
        typing = QuirkRules.streak(typing, gap: k, dt: dt, grace: 20)
        scrolling = QuirkRules.streak(scrolling, gap: sc, dt: dt, grace: 6)
        let shouting = CGEventSource.flagsState(src).contains(.maskAlphaShift)
        caps = shouting ? (k < 3 ? caps + dt : caps) : 0
        if caps > 20 { notice(.capsLock) }
        if scrolling > 240 { notice(.scrolling) }
        if typing > 15 * 60 { notice(.essay, n: Int(typing / 60)) }
        let now = Date(), hour = Calendar.current.component(.hour, from: now)
        if typing > 300, QuirkRules.smallHours(hour) { notice(.lateTyping, fill: ["time": QuirkRules.clock(now)]) }
        if typing > 300, QuirkRules.fridayEvening(now) { notice(.fridayLate, fill: ["time": QuirkRules.clock(now)]) }
        // The clipboard: only that it changed.
        let c = NSPasteboard.general.changeCount
        if c != paste { paste = c; copies.append(clock); copies.removeAll { clock - $0 > 120 } }
        if QuirkRules.copyingLots(copies, now: clock), notice(.copying) { copies = [] }
        if QuirkRules.frenzy(hops, now: clock), notice(.appHopping) { hops = [] }
        // Hours in one app, only counting time you're actually using it.
        if var f = front {
            if Senses.idleSeconds < 120 { f.used += dt }
            front = f
            let h = Int(f.used / 3600)
            if h >= 2 { notice(.longHaul, n: h, fill: ["app": f.name, "time": QuirkRules.clock(Date().addingTimeInterval(f.since - clock))]) }
        }
        lunchCheck(dt, now)
    }
    private func lunchCheck(_ dt: Double, _ now: Date) {
        let day = Calendar.current.startOfDay(for: now).timeIntervalSince1970, w = QuirkRules.lunchWindow(now)
        if lunch.day != day { lunch = (day, 0, false) }
        if w.inside { if Senses.idleSeconds > 900 { lunch.left = true } else if Senses.idleSeconds < 120 { lunch.here += dt } }
        // Around for nearly the whole three hours and never away for a quarter of an hour.
        if w.over, !lunch.left, lunch.here > 9000, Senses.idleSeconds < 60, notice(.noLunch, fill: ["time": QuirkRules.clock(now)]) { lunch.left = true }
    }

    @objc private func switched(_ n: Notification) {
        guard let a = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication, a.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
        hops.append(clock); hops.removeAll { clock - $0 > 30 }
        let id = a.bundleIdentifier ?? ""
        if front?.id != id { front = (id, a.localizedName ?? "that", clock, 0) }
        // The odd app, once it's been in front a few seconds (so a quick Cmd-Tab past it doesn't count).
        guard let q = Quirk.app(id) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            guard let self, NSWorkspace.shared.frontmostApplication?.bundleIdentifier == id, !QuirkRules.frenzy(self.hops, now: self.clock) else { return }
            self.notice(q)
        }
    }

    // MARK: The Mac

    private func slow() {
        if let d = QuirkRules.uptimeDays(Self.bootAge) { notice(.uptime, n: d) }
        let h = Int(Date().timeIntervalSince(born) / 3600); if h >= 24 { notice(.glimUptime, n: h) }
        if QuirkRules.hoard(NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }.count) {
            notice(.appHoard, n: NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }.count)
        }
        if let free = (try? URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]))?.volumeAvailableCapacityForImportantUsage, let g = QuirkRules.lowDisk(free) { notice(.lowDisk, n: g) }
        if let b = Senses.battery { if QuirkRules.crossedHalf(from: lastBattery, to: b.level, charging: b.charging) { notice(.halfBattery) }; lastBattery = b.level }
        // The clocks going forward or back: same place, different offset.
        NSTimeZone.resetSystemTimeZone()
        let z = (TimeZone.current.identifier, TimeZone.current.secondsFromGMT())
        if z.0 == zone.0, z.1 != zone.1 { notice(.clockShift) }
        zone = z
    }
    /// Seconds since the Mac last started, sleep included.
    private static var bootAge: Double {
        var tv = timeval(), size = MemoryLayout<timeval>.size
        guard sysctlbyname("kern.boottime", &tv, &size, nil, 0) == 0, tv.tv_sec > 0 else { return 0 }
        return Date().timeIntervalSince1970 - Double(tv.tv_sec)
    }
    @objc private func zoneChanged() {
        NSTimeZone.resetSystemTimeZone()
        let z = (TimeZone.current.identifier, TimeZone.current.secondsFromGMT())
        if z.0 != zone.0 { notice(.timeZone) }
        zone = z
    }
    @objc private func mounted(_ n: Notification) {
        guard let (name, ok) = Self.drive(n), ok else { return }
        notice(.driveIn, fill: ["name": name])
    }
    @objc private func unmounted(_ n: Notification) {
        guard let (name, ok) = Self.drive(n), ok else { return }
        notice(.driveOut, fill: ["name": name])
    }
    /// A drive's name, and whether it's a real one you plugged in (not a system or Time Machine volume).
    private static func drive(_ n: Notification) -> (String, Bool)? {
        guard let url = n.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL else { return nil }
        let name = n.userInfo?[NSWorkspace.localizedVolumeNameUserInfoKey] as? String ?? url.lastPathComponent
        let v = try? url.resourceValues(forKeys: [.volumeIsInternalKey, .volumeIsBrowsableKey])
        return (name, url.path.hasPrefix("/Volumes/") && !url.path.contains("com.apple") && v?.volumeIsInternal != true && v?.volumeIsBrowsable != false)
    }
    @objc private func screensChanged() {
        let n = NSScreen.screens.count; defer { screens = n }
        if n > screens { notice(.screenAdded) } else if n < screens { notice(.screenRemoved) }
    }
    @objc private func powerChanged() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            let lp = ProcessInfo.processInfo.isLowPowerModeEnabled; defer { self.lowPower = lp }
            if lp, !self.lowPower { self.notice(.lowPower) } else if !lp, self.lowPower { self.notice(.fullPower) }
        }
    }
    /// The network going down and coming back. A blip under ten seconds doesn't count.
    private func network(_ up: Bool) {
        defer { online = up }
        guard let was = online, was != up else { return }
        if !up {
            let at = clock; offlineSince = at
            DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
                guard let self, self.online == false, self.offlineSince == at else { return }
                if !self.notice(.offline) { self.offlineSince = nil } // he didn't mention it going, so he won't mention it coming back
            }
        } else if let gone = offlineSince {
            offlineSince = nil
            if clock - gone > 10 { notice(.online) }
        }
    }

    func item() -> NSMenuItem { let i = NSMenuItem(title: "Notice Little Things", action: #selector(flip), keyEquivalent: ""); i.target = self; i.state = Self.on ? .on : .off; return i }
    @objc private func flip() { Self.on.toggle() }
}
