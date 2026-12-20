import SwiftUI

/// His book: everyone he's met and everything he's found, his stickers, and his postcards and recipe cards.
struct BookTray: View {
    let world: World
    @ObservedObject var store: PetStore
    @State private var tab = 0
    @State private var entry: Entry?
    @State private var sticker: String?
    var body: some View {
        VStack(spacing: 8) {
            Tabs(names: ["Book", "Stickers", "Cards", "Photos", "Art"], tab: $tab)
            switch tab {
            case 0: book
            case 1: stickers
            case 3: PhotoShelf(world: world, store: store)
            case 4: DoodleShelf(world: world, store: store)
            default: cards
            }
        }
    }

    // MARK: Book

    private var book: some View {
        VStack(spacing: 6) {
            ScrollView { VStack(alignment: .leading, spacing: 6) { ForEach(Entry.Page.allCases, id: \.self) { p in
                let f = store.filled(p)
                HStack { PixelText(p.title, Ink.dark); Spacer(); Text(f.got == f.of ? "All found!" : "\(f.got) of \(f.of)").font(typed(11.5, bold: true)).foregroundStyle(Color(Ink.red)) }.padding(.top, 4)
                grid(Entry.on(p), columns: 5, cell: CGSize(width: 62, height: 42), picked: entry, tag: { let n = store.count($0); return n > 0 ? "x\(n)" : "?" }) { e in
                    let i = BookArt.icon(e); Pixel(store.has(e) ? i : BookArt.shadow(i), min(2, 58 / Double(i.w), 40 / Double(i.h)))
                } pick: { entry = $0 }
            } }.padding(.trailing, 10) }
            Rule().stroke(Color(Ink.paperEdge), style: StrokeStyle(lineWidth: 2, dash: [4, 4])).frame(height: 2)
            foot
        }
    }
    @ViewBuilder private var foot: some View {
        let all = store.filled()
        if let e = entry {
            let got = store.has(e), seen = store.s.book.seen[e.key]
            VStack(alignment: .leading, spacing: 2) {
                HStack { Text(got ? e.title : "Not found yet").font(typed(13, bold: true)); Spacer(); if let seen { Text("first \(seen.first.formatted(.dateTime.month(.abbreviated).day()))").font(typed(11)).foregroundStyle(Color(Ink.soft)) } }
                Text(got ? e.note : e.page.hint).font(typed(11.5)).fixedSize(horizontal: false, vertical: true).foregroundStyle(Color(got ? Ink.dark : Ink.soft))
            }.frame(maxWidth: .infinity, minHeight: 46, alignment: .topLeading)
        } else {
            Text("\(store.s.name)'s book: \(all.got) of \(all.of) found. Tap one to read what \(store.s.name) wrote about it.").font(typed(11.5)).fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, minHeight: 46, alignment: .topLeading)
        }
    }

    // MARK: Stickers

    private var stickers: some View {
        let s = store.s
        return VStack(spacing: 6) {
            ScrollView { VStack(alignment: .leading, spacing: 4) {
                Text("\(s.unlocked.count) of \(Achievement.all.count) stickers").font(typed(12, bold: true)).foregroundStyle(Color(Ink.red))
                grid(Achievement.all.map(\.id), columns: 6, cell: CGSize(width: 52, height: 50), picked: sticker, tag: { _ in "" }) { id in
                    Pixel(StickerArt.sticker(id, got: s.unlocked[id] != nil), 2)
                } pick: { sticker = $0 }
            }.padding(.trailing, 10) }
            Rule().stroke(Color(Ink.paperEdge), style: StrokeStyle(lineWidth: 2, dash: [4, 4])).frame(height: 2)
            Group {
                if let id = sticker, let a = Achievement.all.first(where: { $0.id == id }) {
                    let got = s.unlocked[id]
                    VStack(alignment: .leading, spacing: 2) {
                        HStack { Text(a.title).font(typed(13, bold: true)); Spacer(); PixelText("+\(a.reward)", got == nil ? Ink.dark : Ink.soft) }
                        Text(got.map { "\(a.detail). Stuck in on \($0.formatted(.dateTime.month(.abbreviated).day()))." } ?? a.detail).font(typed(11.5)).foregroundStyle(Color(got == nil ? Ink.soft : Ink.dark))
                    }
                } else { Text("A sticker for every little thing you do together. Tap one to see what it's for.").font(typed(11.5)).fixedSize(horizontal: false, vertical: true) }
            }.frame(maxWidth: .infinity, minHeight: 40, alignment: .topLeading)
        }
    }

    // MARK: Postcards and recipe cards

    private var cards: some View {
        let l = store.s.life
        return ScrollView { VStack(alignment: .leading, spacing: 8) {
            PixelText("Recipes", Ink.dark)
            ForEach(Food.dishes.filter { $0.recipe != nil }) { d in let known = store.s.knows(d), parts = d.recipe!.sorted { $0.rawValue < $1.rawValue }
                HStack(spacing: 8) { Pixel(known ? SceneArt.icon(d) : BookArt.shadow(SceneArt.icon(d)), 2); Text(known ? d.title : "Undiscovered").font(typed(13, bold: true)); Spacer(); if known { Pixel(SceneArt.icon(parts[0]), 2); PixelText("+", Ink.soft); Pixel(SceneArt.icon(parts[1]), 2) } else { Text("Try something with \(parts[0].title.lowercased())").font(typed(11)).foregroundStyle(Color(Ink.soft)) } }.frame(height: 32)
            }
            PixelText("Postcards", Ink.dark).padding(.top, 6)
            if l.postcards.isEmpty { Text("No postcards yet. Send \(store.s.name) on a trip and one will turn up here.").font(typed(13)).fixedSize(horizontal: false, vertical: true) }
            ForEach(l.postcards) { p in VStack(spacing: 4) { Pixel(LifeArt.postcard(p), 3).overlay(Rectangle().stroke(Color(Ink.paperEdge), lineWidth: 2)); Text("\(p.place.title), \(p.date.formatted(.dateTime.month(.abbreviated).day()))").font(typed(12, bold: true)) }.frame(maxWidth: .infinity).accessibilityElement(children: .combine) }
        }.padding(.trailing, 10).frame(maxWidth: .infinity, alignment: .leading) }
    }

    /// Rows of little things, one picked, each with a tag underneath.
    private func grid<Item: Hashable, Art: View>(_ items: [Item], columns: Int, cell: CGSize, picked: Item?, tag: @escaping (Item) -> String, @ViewBuilder art: @escaping (Item) -> Art, pick: @escaping (Item) -> Void) -> some View {
        VStack(alignment: .leading, spacing: 4) { ForEach(Array(stride(from: 0, to: items.count, by: columns)), id: \.self) { start in
            HStack(spacing: 2) { ForEach(Array(items[start..<min(items.count, start + columns)]), id: \.self) { it in
                Button { pick(it); Sound.shared.play(.tap) } label: {
                    VStack(spacing: 1) {
                        art(it).frame(width: cell.width, height: cell.height, alignment: .bottom)
                        let t = tag(it); if !t.isEmpty { PixelText(t, picked == it ? Ink.cream : Ink.dark).padding(.horizontal, 4).padding(.vertical, 2).background(picked == it ? Color(Ink.red) : .clear) }
                    }.padding(2).background(picked == it && tag(it).isEmpty ? Color(Ink.paperLo) : .clear).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityAddTraits(picked == it ? .isSelected : [])
            } }
        } }
    }
}

/// The decor shop, on its own tab in the closet. Buying something puts it straight out in his room.
struct DecorShelf: View {
    let world: World
    @ObservedObject var store: PetStore
    @State private var decor = Decor.fairylights
    var body: some View {
        let s = store.s, lock = store.locked(decor)
        VStack(spacing: 8) {
            Shelf(items: Decor.allCases, columns: 5, cell: CGSize(width: 68, height: 36), picked: $decor, note: { store.isOut($0) ? "out" : store.owns($0) ? "own" : store.locked($0) != nil ? "?" : "\($0.price)" },
                  name: { store.locked($0) == nil ? $0.title : "Not yet" }, dim: { store.locked($0) != nil }) { d in let i = DecorArt.icon(d); Pixel(store.locked(d) == nil ? i : BookArt.shadow(i), min(2, 64 / Double(i.w), 34 / Double(i.h))) }
            Spacer(minLength: 0)
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) { PixelText(lock == nil ? decor.title : "Not yet", Ink.dark); Text(lock ?? (decor.grooves ? "\(decor.spot.title.capitalized) \u{00B7} likes music" : decor.spot.title.capitalized)).font(typed(11)).foregroundStyle(Color(lock == nil ? Ink.soft : Ink.red)) }
                Spacer()
                if lock == nil { Plate(store.owns(decor) ? (store.isOut(decor) ? "Put away" : store.clash(decor) != nil ? "Swap" : "Put out") : "Buy \(decor.price)") { act() } }
            }.frame(height: 34)
            Text("\(s.book.out.count) of \(Decor.Spot.allCases.count) spots decorated. Poke things in his room and he'll show them off.").font(typed(11)).foregroundStyle(Color(Ink.soft)).frame(maxWidth: .infinity, alignment: .leading)
        }.onAppear { decor = s.book.out.last ?? .fairylights }
    }
    private func act() {
        let buying = !store.owns(decor)
        guard let line = store.pick(decor) else { broke(world); return }
        Sound.shared.play(buying ? .coin : .click); world.say(line, 4)
    }
}

private struct Rule: Shape { func path(in r: CGRect) -> Path { var p = Path(); p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)); return p } }
