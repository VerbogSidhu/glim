import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// His photo album, on its own page of the book: every polaroid he's taken, a star for favourites, and saving to your Mac.
struct PhotoShelf: View {
    let world: World
    @ObservedObject var store: PetStore
    @State private var picked: UUID?
    var body: some View {
        let snaps = store.s.photos.snaps, name = store.s.name
        VStack(spacing: 6) {
            if snaps.isEmpty {
                VStack(spacing: 10) {
                    Pixel(LanternArt.glyph(.photo), 3)
                    Text("No photos yet! \(name) snaps one whenever something worth remembering happens: a visitor, something rare in the sky, a new hat, growing up. Or press the camera on the lantern and say cheese :3").font(typed(12.5)).fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.center)
                }.padding(.top, 16).frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            } else {
                ScrollView { LazyVGrid(columns: Array(repeating: GridItem(.fixed(Double(PhotoArt.w + 10)), spacing: 6), count: 3), spacing: 10) { ForEach(snaps) { p in
                    Button { picked = picked == p.id ? nil : p.id; Sound.shared.play(.tap) } label: {
                        Pixel(PhotoArt.polaroid(p, custom: store.custom), 1).shadow(color: .black.opacity(0.18), radius: 0, x: 2, y: 2)
                            .overlay(alignment: .topTrailing) { if p.kept { Pixel(LanternArt.glyph(.star), 1.5).offset(x: 4, y: -4) } }
                            .overlay { if picked == p.id { Rectangle().stroke(Color(Ink.red), lineWidth: 2).padding(-3) } }
                            .rotationEffect(.degrees(Double(p.seed % 5 - 2) * 0.8)).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityLabel("\(p.shot?.title ?? "Photo"), \(p.date.formatted(.dateTime.month(.wide).day())). \(p.caption)").accessibilityAddTraits(picked == p.id ? .isSelected : [])
                } }.padding(.vertical, 6).padding(.trailing, 10) }
                Tear().stroke(Color(Ink.paperEdge), style: StrokeStyle(lineWidth: 2, dash: [4, 4])).frame(height: 2)
                foot(snaps)
            }
        }
    }

    @ViewBuilder private func foot(_ snaps: [Snap]) -> some View {
        if let p = snaps.first(where: { $0.id == picked }) {
            VStack(alignment: .leading, spacing: 4) {
                HStack { Text(p.shot?.title ?? "A photo").font(typed(13, bold: true)); Spacer(); Text(p.date.formatted(.dateTime.month(.abbreviated).day().year())).font(typed(11)).foregroundStyle(Color(Ink.soft)) }
                Text("\u{201C}\(p.caption)\u{201D}").font(typed(11.5)).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) { Spacer(); Plate(p.kept ? "Unstar" : "Keep", plain: true) { store.keep(p.id); Sound.shared.play(.click) }; Plate("Save PNG") { save([p]) } }
            }.frame(maxWidth: .infinity, alignment: .topLeading)
        } else {
            HStack(alignment: .center, spacing: 8) {
                Text("\(snaps.count) photo\(snaps.count == 1 ? "" : "s"). Tap one to read what \(store.s.name) wrote on it. Starred ones are kept forever.").font(typed(11.5)).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0); Plate("Save all") { save(snaps) }
            }.frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
        }
    }

    /// One photo to a file you pick, or every photo into a folder you pick. Saved big, with his note underneath.
    private func save(_ list: [Snap]) {
        func png(_ p: Snap) -> CGImage? { PhotoArt.polaroid(p, custom: store.custom, caption: true).upscaled(6).image() }
        var done = 0
        if list.count == 1, let p = list.first {
            let panel = NSSavePanel(); panel.allowedContentTypes = [.png]; panel.nameFieldStringValue = store.fileName(p)
            guard panel.runModal() == .OK, let u = panel.url else { return }
            if let img = png(p), CustomLook.write(img, to: u) { done = 1 }
        } else {
            let panel = NSOpenPanel(); panel.canChooseDirectories = true; panel.canChooseFiles = false; panel.canCreateDirectories = true; panel.prompt = "Save Here"; panel.message = "Pick a folder for \(store.s.name)'s photos"
            guard panel.runModal() == .OK, let dir = panel.url else { return }
            var used: Set<String> = []
            for p in list.reversed() {
                var f = store.fileName(p), n = 2; while used.contains(f) { f = store.fileName(p).replacingOccurrences(of: ".png", with: " \(n).png"); n += 1 }; used.insert(f)
                if let img = png(p), CustomLook.write(img, to: dir.appendingPathComponent(f)) { done += 1 }
            }
        }
        guard done > 0 else { Sound.shared.play(.hurt); world.say("That photo didn't save. Try another folder."); return }
        store.exported(); Sound.shared.play(.gift)
        world.say(done > 1 ? ["All \(done) photos, saved! A whole exhibition of me :3", "Saved \(done) photos. Put the best one on the fridge!"].randomElement()! : ["Saved! Put me on the fridge :3", "Framed forever. I look great.", "Ooh, a print! Show your friends. All of them."].randomElement()!, 4)
    }
}

extension World {
    /// The camera going off. A moment later, once whatever it is has turned up: a click and a little flash.
    func flash() {
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.5)); guard let self else { return }
            Sound.shared.play(.click); for p in [roomPet, deskPet] { p.burst(.spark, 8, color: 0xFFFFFF, y: -44) }
        }
    }
}

private struct Tear: Shape { func path(in r: CGRect) -> Path { var p = Path(); p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)); return p } }
