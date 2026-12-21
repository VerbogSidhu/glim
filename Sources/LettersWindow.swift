import AppKit
import SwiftUI

/// His letters to you, in their own little window from his menu. Nothing about them goes on the desktop.
@MainActor final class LettersWindow {
    static let shared = LettersWindow()
    private var window: NSWindow?

    func show(name: String) {
        let w = window ?? NSWindow(contentRect: NSRect(x: 0, y: 0, width: 380, height: 440), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        if window == nil { w.isReleasedWhenClosed = false; w.center(); window = w }
        w.title = "Letters from \(name)"
        w.contentView = NSHostingView(rootView: LettersView(name: name, letters: Letters.load().newest, kept: Feature.weeklyLetter.on))
        NSApp.activate(); w.makeKeyAndOrderFront(nil)
    }
}

/// Newest week first, with Newer and Older to step through them.
struct LettersView: View {
    let name: String, letters: [Letter], kept: Bool
    @State private var at = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if letters.isEmpty {
                Text("No letters yet. I write one each week about the week before, once I've heard you play something.").font(typed(12.5)).fixedSize(horizontal: false, vertical: true)
            } else {
                let l = letters[min(at, letters.count - 1)]
                HStack(spacing: 6) {
                    Plate("Newer", plain: true, off: at == 0) { at = max(0, at - 1) }
                    Spacer(minLength: 4)
                    Plate("Older", plain: true, off: at >= letters.count - 1) { at = min(letters.count - 1, at + 1) }
                }
                PixelText("Week of \(Date(timeIntervalSince1970: l.weekStart).formatted(.dateTime.day().month(.wide)))", Ink.dark, 1.5)
                ScrollView {
                    Text(l.text).font(typed(13.5)).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                        .padding(10).background(Notched(2).fill(Color(0xFFFCF1))).overlay(Notched(2).stroke(Color(Ink.paperEdge), lineWidth: 2))
                        .padding(.trailing, 10)
                }
            }
            if !kept { Text("\(name) isn't writing letters right now. Turn it back on under Things \(name) Does.").font(typed(11.5)).foregroundStyle(Color(Ink.red)).fixedSize(horizontal: false, vertical: true) }
        }
        .padding(14).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(Ink.paper))
    }
}
