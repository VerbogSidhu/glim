import AppKit
import SwiftUI

/// "Focus With Me" and "Remind Me" on screen: menu items, the little dialog, and getting your attention.
/// Rules and lines are in Focus.swift. No repeating timers: one timer for the next reminder, and nothing else.
@MainActor final class Errands: NSObject {
    private let world: World, desk: DesktopPet
    private var book = ReminderBook.load(), day = FocusDay.load()
    private var timer: Timer?, reading = false, busyUntil = Date.distantPast
    /// Said while you weren't there, to say again when you're back.
    private var missed: [String] = [], watch: Any?
    private let note = NotePanel(), launched = Date()

    init(_ world: World, _ desk: DesktopPet) {
        self.world = world; self.desk = desk; super.init()
        world.focusDone = { [weak self] in self?.finished($0) }
        desk.focusTend = { [weak self] in self?.tend() }
        // Timers don't count time asleep, so work the next one out again after a sleep or a clock change.
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.arm() } }
        NotificationCenter.default.addObserver(forName: .NSSystemClockDidChange, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.arm() } }
        arm()
    }

    // MARK: Reading along

    /// Every frame of a session (and once after), so it has to be cheap: keep him on his book.
    private func tend() {
        let p = desk.puppet
        if let end = world.store.focusEnd {
            if case .habit(.book) = p.act { reading = true; return }
            let s = world.store.s; guard desk.onFloor, !world.hushed, !s.asleep, !s.dim, s.form != .egg else { return }
            switch p.act { case .idle, .habit, .happy: p.start(.habit(.book), max(1, end.timeIntervalSinceNow)); reading = true; default: break }
        } else if reading {
            reading = false; if case .habit(.book) = p.act { p.start(.habit(.stretch), Habit.stretch.length) }
        }
    }
    private func finished(_ minutes: Int) {
        let n = day.finish(); day.save()
        tend()
        announce(Brain.fresh(FocusTalk.done(minutes, today: n)) ?? "Done. Take a break.")
    }

    // MARK: Menu

    func fill(_ m: NSMenu) {
        let st = world.store, s = st.s
        if s.form != .egg, !s.dim, !st.away {
            let end = st.focusEnd, top = NSMenuItem(title: end.map { "Focus With Me (\(FocusTalk.minutesLeft($0)) min left)" } ?? "Focus With Me", action: nil, keyEquivalent: ""), sub = NSMenu()
            if let end {
                sub.addItem(item("\(FocusTalk.minutesLeft(end)) min left", nil))
                sub.addItem(item("Stop Early", #selector(stopFocus)))
            } else {
                for n in FocusTalk.lengths { sub.addItem(item("\(n) minutes", #selector(startFocus(_:)), tag: n)) }
            }
            if day.today() > 0 { sub.addItem(.separator()); sub.addItem(item(FocusTalk.sessions(day.today()), nil)) }
            top.submenu = sub; m.addItem(top)
        }
        m.addItem(item("Remind Me…", #selector(ask)))
        guard !book.pending.isEmpty || !book.told.isEmpty else { return }
        let top = NSMenuItem(title: book.pending.isEmpty ? "Reminders" : "Reminders (\(book.pending.count))", action: nil, keyEquivalent: ""), sub = NSMenu()
        for r in book.pending {
            let i = item("\(Self.when(r.due)) · \(Self.short(r.text))", nil), one = NSMenu()
            one.addItem(item("Remove", #selector(remove(_:)), tag: r.id)); i.submenu = one; sub.addItem(i)
        }
        if !book.told.isEmpty {
            if !sub.items.isEmpty { sub.addItem(.separator()) }
            sub.addItem(.sectionHeader(title: "Told You"))
            for r in book.told.reversed() { sub.addItem(item("\(Self.when(r.due)) · \(Self.short(r.text))", nil)) }
            sub.addItem(item("Clear", #selector(clearTold)))
        }
        top.submenu = sub; m.addItem(top)
    }
    private func item(_ t: String, _ a: Selector?, tag: Int = 0) -> NSMenuItem { let i = NSMenuItem(title: t, action: a, keyEquivalent: ""); i.target = a == nil ? nil : self; i.tag = tag; return i }
    private static func short(_ s: String) -> String { s.count > 40 ? String(s.prefix(39)) + "…" : s }
    private static func when(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_GB"); f.dateFormat = Calendar.current.isDateInToday(d) ? "HH:mm" : "EEE HH:mm"; return f.string(from: d)
    }

    @objc private func startFocus(_ i: NSMenuItem) {
        world.store.startFocus(i.tag); guard world.store.focusEnd != nil else { return }
        if let l = Brain.fresh(FocusTalk.start(i.tag)) { world.say(l, 4) }
    }
    @objc private func stopFocus() {
        guard world.store.focusEnd != nil else { return }
        world.store.stopFocus(); tend()
        if let l = Brain.fresh(FocusTalk.early) { world.say(l, 3) }
    }
    @objc private func remove(_ i: NSMenuItem) { book.remove(i.tag); book.save(); arm() }
    @objc private func clearTold() { book.told = []; book.save() }

    /// What to remind you of, and when.
    @objc private func ask() {
        let text = NSTextField(frame: NSRect(x: 0, y: 32, width: 280, height: 24)); text.placeholderString = "Water the plants"
        let pop = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 130, height: 26), pullsDown: false); pop.addItems(withTitles: RemindTalk.choices.map { "In \(RemindTalk.span($0))" }); pop.selectItem(at: 1)
        let typed = NSTextField(frame: NSRect(x: 138, y: 1, width: 142, height: 24)); typed.placeholderString = "or type: 45, 1h30"
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 58)); box.addSubview(text); box.addSubview(pop); box.addSubview(typed)
        var info = "\(world.store.s.name) will come and tell you."
        while true {
            let a = NSAlert(); a.messageText = "Remind Me"; a.informativeText = info; a.addButton(withTitle: "Remind Me"); a.addButton(withTitle: "Cancel")
            a.accessoryView = box; a.window.initialFirstResponder = text; text.nextKeyView = typed
            NSApp.activate(); guard a.runModal() == .alertFirstButtonReturn else { return }
            let own = typed.stringValue.trimmingCharacters(in: .whitespaces)
            guard let minutes = own.isEmpty ? RemindTalk.choices[max(0, pop.indexOfSelectedItem)] : RemindTalk.minutes(own) else { info = "I can't read that time. Try 45, or 2h, or 1h30. Up to a week."; continue }
            guard !ReminderBook.tidy(text.stringValue).isEmpty else { info = "Remind you of what? Write something."; continue }
            guard book.add(text.stringValue, minutes: minutes) != nil else { info = "That's \(ReminderBook.most) already. Remove one first."; continue }
            book.save(); arm()
            if let l = Brain.fresh(RemindTalk.set(minutes)) { world.say(l, 3) }
            return
        }
    }

    // MARK: When it's due

    /// One timer, for the next one due. Never sooner than a few seconds after launch, so he's there to say it.
    private func arm() {
        timer?.invalidate(); timer = nil
        guard let due = book.nextDue else { return }
        let at = max(due, launched.addingTimeInterval(6), Date().addingTimeInterval(1))
        let t = Timer(fire: at, interval: 0, repeats: false) { [weak self] _ in MainActor.assumeIsolated { self?.ring() } }
        t.tolerance = max(0.5, min(5, at.timeIntervalSinceNow / 100)); RunLoop.main.add(t, forMode: .common); timer = t
    }
    private func ring() {
        let due = book.take()
        if !due.isEmpty {
            book.save()
            let pool = RemindTalk.lateness(due) > 0 ? RemindTalk.lateOpeners : RemindTalk.openers
            announce(RemindTalk.message(due, opener: Brain.fresh(pool) ?? "Reminder:"), again: RemindTalk.message(due, opener: Brain.fresh(RemindTalk.awayOpeners) ?? "Reminder:", now: due.map(\.due).max() ?? Date()))
        }
        arm()
    }

    /// Says something you asked to hear. In his own bubble if he's there to be seen, else a bubble of its own that
    /// goes by itself. If you've stepped away, he says it once more when you're back.
    private func announce(_ text: String, again: String? = nil, repeating: Bool = false) {
        let wait = busyUntil.timeIntervalSinceNow // one thing at a time
        if wait > 0 { DispatchQueue.main.asyncAfter(deadline: .now() + wait + 0.5) { [weak self] in self?.announce(text, again: again, repeating: repeating) }; return }
        let seconds = RemindTalk.reading(text); busyUntil = Date().addingTimeInterval(seconds)
        Sound.shared.napping = false; Sound.shared.play(.done) // you asked, so even a nap doesn't keep this quiet
        if desk.showing && !world.hushed || world.roomVisible {
            world.pinnedUntil = .distantPast; world.say(text, seconds); world.pinnedUntil = busyUntil
            if desk.able, desk.onFloor, let f = desk.floorFrame {
                let m = NSEvent.mouseLocation.x, x = max(f.minX + 60, min(f.maxX - 60, m + (desk.spot.x < m ? -70 : 70)))
                desk.puppet.start(.happy, 1.2); desk.puppet.hop(80); desk.wait(seconds, to: Double(x))
            }
        } else {
            note.show(text, for: seconds, near: desk.showing ? CGPoint(x: desk.spot.x, y: desk.spot.y + world.headHeight * DesktopPet.scale) : nil)
            Voice.shared.say(text, world.store.s)
        }
        if !repeating, Senses.idleSeconds > 120 { missed.append(again ?? text); watchForReturn() }
    }
    /// Listens for the mouse only until it first moves. Nothing is read but that it did.
    private func watchForReturn() {
        guard watch == nil else { return }
        watch = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDown, .scrollWheel]) { [weak self] _ in MainActor.assumeIsolated { self?.back() } }
    }
    private func back() {
        if let w = watch { NSEvent.removeMonitor(w) }; watch = nil
        let again = missed; missed = []
        for (i, t) in again.enumerated() { DispatchQueue.main.asyncAfter(deadline: .now() + 1 + Double(i) * 0.1) { [weak self] in self?.announce(t, repeating: true) } }
    }
}

/// A speech bubble with nobody under it, for when he isn't out or is napping. Click it, or wait, and it's gone.
@MainActor private final class NotePanel {
    private var panel: NSPanel?, shownAt = 0
    func show(_ text: String, for seconds: Double, near: CGPoint?) {
        hide()
        let host = ClickHost(rootView: SpeechBubble(text: text)), z = host.fittingSize; host.onClick = { [weak self] in self?.hide() }
        let p = NSPanel(contentRect: NSRect(origin: .zero, size: z), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false; p.level = .statusBar; p.hidesOnDeactivate = false; p.isReleasedWhenClosed = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]; p.contentView = host
        let f = (near.flatMap { at in NSScreen.screens.first { $0.frame.contains(at) } } ?? NSScreen.main)?.visibleFrame ?? .zero
        let at = near.map { CGPoint(x: $0.x - z.width / 2, y: $0.y) } ?? CGPoint(x: f.maxX - z.width - 12, y: f.maxY - z.height - 8)
        p.setFrameOrigin(CGPoint(x: max(f.minX + 6, min(f.maxX - z.width - 6, at.x)), y: max(f.minY, min(f.maxY - z.height, at.y))))
        if DesktopPet.trace { p.alphaValue = 0 }
        p.orderFrontRegardless(); panel = p; shownAt += 1
        let mine = shownAt
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in if self?.shownAt == mine { self?.hide() } }
    }
    func hide() { panel?.orderOut(nil); panel = nil }
}
private final class ClickHost<V: View>: NSHostingView<V> {
    var onClick: () -> Void = {}
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { onClick() }
}
