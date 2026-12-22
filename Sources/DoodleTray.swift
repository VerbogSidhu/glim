import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// His doodle stack, on its own page of the book: everything he's drawn, newest on top, a star to keep one, and saving to your Mac.
struct DoodleShelf: View {
    let world: World
    @ObservedObject var store: PetStore
    @State private var picked: UUID?
    var body: some View {
        let pages = store.s.doodles.pages, name = store.s.name
        VStack(spacing: 6) {
            if pages.isEmpty {
                VStack(spacing: 10) {
                    Pixel(DoodleArt.paper(Doodle(date: Date(), sketch: .me, caption: "", coat: store.s.coat, seed: 3), drawn: 0.35), 2)
                    Text("Nothing on the stack yet. Now and then \(name) draws something on the desktop: the song that's on, the weather, the time, something he noticed. Or ask him under My Things, then Doodles, in his menu.").font(typed(12.5)).fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.center)
                }.padding(.top, 12).frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            } else {
                ScrollView { LazyVGrid(columns: Array(repeating: GridItem(.fixed(Double(DoodleArt.w) * 1.5 + 4), spacing: 8), count: 3), spacing: 8) { ForEach(pages) { d in
                    Button { picked = picked == d.id ? nil : d.id; Sound.shared.play(.tap) } label: {
                        Pixel(DoodleArt.paper(d), 1.5).shadow(color: .black.opacity(0.16), radius: 0, x: 2, y: 2)
                            .overlay(alignment: .topTrailing) { if d.kept { Pixel(LanternArt.glyph(.star), 1.5).offset(x: 2, y: -2) } }
                            .overlay { if picked == d.id { Rectangle().stroke(Color(Ink.red), lineWidth: 2).padding(-2) } }
                            .rotationEffect(.degrees(Double(d.seed % 7 - 3) * 0.9)).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel("\(d.sketch.title), \(d.date.formatted(.dateTime.month(.wide).day())). \(d.caption)").accessibilityAddTraits(picked == d.id ? .isSelected : [])
                } }.padding(.vertical, 6).padding(.trailing, 10) }
                Rectangle().fill(Color(Ink.paperEdge)).frame(height: 2)
                foot(pages)
            }
        }
    }

    @ViewBuilder private func foot(_ pages: [Doodle]) -> some View {
        if let d = pages.first(where: { $0.id == picked }) {
            VStack(alignment: .leading, spacing: 4) {
                HStack { Text(d.sketch.title).font(typed(13, bold: true)); Spacer(); Text(d.date.formatted(.dateTime.month(.abbreviated).day().hour().minute())).font(typed(11)).foregroundStyle(Color(Ink.soft)) }
                Text("\u{201C}\(d.caption)\u{201D}").font(typed(11.5)).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) { Spacer(); Plate(d.kept ? "Unstar" : "Keep", plain: true) { store.keepDoodle(d.id); Sound.shared.play(.click) }; Plate("Save PNG") { save([d]) } }
            }.frame(maxWidth: .infinity, alignment: .topLeading)
        } else {
            HStack(alignment: .center, spacing: 8) {
                Text("\(pages.count) doodle\(pages.count == 1 ? "" : "s"), newest on top. Tap one to read what \(store.s.name) wrote. Starred ones stay for good.").font(typed(11.5)).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0); Plate("Save all") { save(pages) }
            }.frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
        }
    }

    /// One doodle to a file you pick, or every one into a folder you pick. Saved big, with his note underneath.
    private func save(_ list: [Doodle]) {
        func png(_ d: Doodle) -> CGImage? { DoodleArt.page(d).upscaled(6).image() }
        var done = 0
        if list.count == 1, let d = list.first {
            let panel = NSSavePanel(); panel.allowedContentTypes = [.png]; panel.nameFieldStringValue = store.fileName(d)
            guard panel.runModal() == .OK, let u = panel.url else { return }
            if let img = png(d), CustomLook.write(img, to: u) { done = 1 }
        } else {
            let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false; panel.canCreateDirectories = true; panel.prompt = "Save Here"; panel.message = "Pick a folder for \(store.s.name)'s doodles"
            guard panel.runModal() == .OK, let dir = panel.url else { return }
            var used: Set<String> = []
            for d in list.reversed() {
                var f = store.fileName(d), n = 2; while used.contains(f) { f = store.fileName(d).replacingOccurrences(of: ".png", with: " \(n).png"); n += 1 }; used.insert(f)
                if let img = png(d), CustomLook.write(img, to: dir.appendingPathComponent(f)) { done += 1 }
            }
        }
        guard done > 0 else { Sound.shared.play(.hurt); world.say("That didn't save. Try another folder."); return }
        store.doodleSaved(done); Sound.shared.play(.gift)
        world.say(done > 1 ? ["All \(done) of them. Saved. That's an exhibition.", "Saved \(done) doodles. I counted. Twice."].randomElement()! : ["Saved. Put it on the fridge.", "Saved. It's a real file now. I'm a real artist.", "Saved. Frame it. Or don't. It's fine."].randomElement()!, 4)
    }
}
