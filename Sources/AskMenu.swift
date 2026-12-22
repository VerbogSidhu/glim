import AppKit

/// "Help Me Decide" and "Ask Me Something" in his menu (the lines are in Decide.swift and Questions.swift).
/// Everything happens in speech bubbles and small boxes, only when picked; nothing stays on the desktop.
@MainActor final class AskMenu: NSObject {
    private static var shared: AskMenu?
    private unowned let world: World
    private unowned let desk: DesktopPet
    /// Goes up with each new decision, so an older one still mid-show keeps quiet.
    private var turn = 0

    private init(_ world: World, _ desk: DesktopPet) { self.world = world; self.desk = desk }

    static func add(to m: NSMenu, world: World, desk: DesktopPet) {
        let s = world.store.s
        guard s.form != .egg, !s.dim, !world.store.away else { return }
        let me = shared ?? AskMenu(world, desk); shared = me
        m.addItem(me.decideMenu()); m.addItem(me.askMenu())
    }

    private func item(_ t: String, _ a: Selector?) -> NSMenuItem { let i = NSMenuItem(title: t, action: a, keyEquivalent: ""); i.target = a == nil ? nil : self; return i }

    private func decideMenu() -> NSMenuItem {
        let top = NSMenuItem(title: "Help Me Decide", action: nil, keyEquivalent: ""), m = NSMenu()
        m.addItem(item("Flip a Coin", #selector(coin))); m.addItem(item("Roll a Die", #selector(die))); m.addItem(item("Yes or No", #selector(yesNo))); m.addItem(item("Pick for Me…", #selector(pick)))
        let n = DecideBook.load().total
        if n > 0 { m.addItem(.separator()); m.addItem(item("\(n) decision\(n == 1 ? "" : "s") made", nil)) }
        top.submenu = m; return top
    }

    private func askMenu() -> NSMenuItem {
        let top = NSMenuItem(title: "Ask Me Something", action: nil, keyEquivalent: ""), m = NSMenu()
        m.addItem(item("Ask Me a Question…", #selector(question)))
        let told = NSMenuItem(title: "What You've Told Me", action: nil, keyEquivalent: ""), sub = NSMenu()
        for line in AskBook.load().recent() { sub.addItem(item(line, nil)) }
        if sub.items.isEmpty { sub.addItem(item("Nothing yet", nil)) }
        told.submenu = sub; m.addItem(told)
        top.submenu = m; return top
    }

    @objc private func coin() { decide(.coin) }
    @objc private func die() { decide(.die) }
    @objc private func yesNo() { decide(.yesNo) }
    @objc private func pick() {
        let a = NSAlert(); a.messageText = "Pick for Me"; a.informativeText = "Type the options, separated by commas or on separate lines."
        a.addButton(withTitle: "Pick"); a.addButton(withTitle: "Cancel")
        let scroll = NSTextView.scrollableTextView(); scroll.frame = NSRect(x: 0, y: 0, width: 260, height: 96); scroll.borderType = .bezelBorder
        guard let text = scroll.documentView as? NSTextView else { return }
        text.isRichText = false; text.font = .systemFont(ofSize: NSFont.systemFontSize)
        a.accessoryView = scroll; a.window.initialFirstResponder = text
        NSApp.activate()
        guard a.runModal() == .alertFirstButtonReturn else { return }
        let options = Decide.options(text.string)
        if options.isEmpty { speak("You gave me nothing. I pick nothing.", 4) } else { decide(.pick(options)) }
    }

    /// Makes the answer, then puts on a little show before saying it.
    private func decide(_ kind: Decide.Kind) {
        var book = DecideBook.load(), g = SystemRandomNumberGenerator()
        let d = Decide.make(kind, book: &book, using: &g); book.save()
        turn += 1; let mine = turn
        reveal()
        let remark = Brain.fresh(d.remarks) ?? ""
        if world.store.s.asleep { speak("*one eye opens* \(d.answer) Night.", 7); return }
        if desk.able { desk.wait(Double(d.beats.count) * 1.6 + 2) }
        for p in pets { p.start(.crouch, Double(d.beats.count) * 1.6); p.hop() }
        Sound.shared.play(.tap)
        for (n, pool) in d.beats.enumerated() {
            later(Double(n) * 1.6, mine) { [self] in speak(Brain.fresh(pool) ?? "*thinks*", 1.6); if n > 0 { for p in pets { p.hop() } } }
        }
        later(Double(d.beats.count) * 1.6, mine) { [self] in
            for p in pets { p.start(.happy, 1.8); p.hop(); p.burst(.spark, 6) }
            Sound.shared.play(.done)
            speak("\(d.answer) \(remark)", 7)
        }
    }

    @objc private func question() {
        if world.store.s.asleep { reveal(); speak("*mumbles* Ask me when I'm up.", 4); return }
        var book = AskBook.load(), g = SystemRandomNumberGenerator()
        let q = book.next(using: &g); book.save()
        let a = NSAlert(); a.messageText = q.text; a.informativeText = "\(world.store.s.name) would like to know."
        a.addButton(withTitle: AskBook.capital(q.a)); a.addButton(withTitle: AskBook.capital(q.b)); a.addButton(withTitle: "Skip").keyEquivalent = "\u{1b}"
        NSApp.activate()
        let r = a.runModal()
        turn += 1; reveal()
        guard r == .alertFirstButtonReturn || r == .alertSecondButtonReturn else { speak(Brain.fresh(["Fine. A mystery.", "Skipped. I'll wonder.", "No answer. Very mysterious of you.", "*writes down: won't say*", "That's all right. Some things are private."]) ?? "Fine.", 4); return }
        let said = book.answer(q, r == .alertFirstButtonReturn ? 0 : 1); book.save()
        for p in pets { p.start(.happy, 1.6); p.hop() }
        speak(said, 7)
    }

    private var pets: [Puppet] { [world.deskPet, world.roomPet] }
    /// With him off the desktop and the lantern shut there'd be no bubble to read, so open the lantern.
    private func reveal() { if !desk.showing, !world.roomVisible { world.onOpen() } }
    /// You asked, so he answers even while napping behind something full screen.
    private func speak(_ text: String, _ seconds: Double) { let h = world.hushed; world.hushed = false; world.say(text, seconds, .keep); world.hushed = h }
    /// Once, after a pause, unless something newer has been asked since.
    private func later(_ after: Double, _ mine: Int, _ f: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + after) { [weak self] in MainActor.assumeIsolated { if self?.turn == mine { f() } } }
    }
}
