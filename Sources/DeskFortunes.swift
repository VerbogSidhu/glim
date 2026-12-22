import AppKit
import SwiftUI

/// The lantern fortune in his menu (Fortunes.swift has the words and the once-a-day rule). Picking it makes him glow for a
/// moment and say it in a speech bubble. Nothing is left on the desktop. "Past Fortunes" opens a window of the ones he's read.
/// Its switch is "Reading His Lantern Fortune" in Things He Does; off takes the menu item away.
@MainActor final class LanternFortune: NSObject {
    private unowned let world: World
    private let puppet: Puppet
    private var window: NSWindow?

    init(world: World, puppet: Puppet) { self.world = world; self.puppet = puppet }

    func menu(_ name: String) -> NSMenuItem {
        let top = NSMenuItem(title: "Lantern Fortune", action: nil, keyEquivalent: ""), m = NSMenu()
        let book = FortuneBook.load(), read = book.readToday()
        let today = NSMenuItem(title: read ? "Already Read Today's" : "Read My Fortune", action: read ? nil : #selector(readNow), keyEquivalent: "")
        today.target = self; today.isEnabled = !read; m.addItem(today)
        m.addItem(.separator())
        let past = NSMenuItem(title: book.log.isEmpty ? "No Fortunes Yet" : "Past Fortunes (\(book.log.count))…", action: book.log.isEmpty ? nil : #selector(showPast), keyEquivalent: "")
        past.target = self; past.isEnabled = !book.log.isEmpty; m.addItem(past)
        top.submenu = m; return top
    }

    @objc private func readNow() {
        let s = world.store.s
        guard s.form != .egg else { world.say("The lantern can wait till I've hatched.", 4); return }
        guard !s.asleep else { world.say("*mumbles* Not now. Ask me when I'm awake.", 4); return }
        var book = FortuneBook.load()
        guard let text = book.read() else { world.say("I've read today's already. The lantern needs a nap. So do I.", 4); return }
        book.save()
        glow()
        world.say("\(FortuneBook.openers.randomElement()!) \(text)", 7, .keep)
    }

    /// Sparkles and a grin, no tint, so he keeps his own colours.
    private func glow() {
        puppet.start(.happy, 2.4); puppet.face = (.sparkle, .grin); puppet.faceLeft = 3
        puppet.burst(.spark, 10, color: 0xFFE27A); Sound.shared.play(.done)
    }

    @objc private func showPast() {
        let book = FortuneBook.load()
        let v = NSHostingView(rootView: PastFortunes(log: book.log, name: world.store.s.name))
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 480), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        w.title = "\(world.store.s.name)'s Lantern Fortunes"; w.contentView = v; w.isReleasedWhenClosed = false; w.center()
        window = w; w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
    }
}

/// Every fortune he's read, newest first.
private struct PastFortunes: View {
    let log: [FortuneBook.Entry], name: String
    var body: some View {
        if log.isEmpty {
            Text("\(name) hasn't read you a fortune yet. Ask from his menu.").padding()
        } else {
            List(log.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 3) {
                    Text(FortuneBook.date(log[i].day).map { $0.formatted(date: .long, time: .omitted) } ?? "").font(.caption).foregroundStyle(.secondary)
                    Text(log[i].text).fixedSize(horizontal: false, vertical: true)
                }.padding(.vertical, 2)
            }
        }
    }
}
