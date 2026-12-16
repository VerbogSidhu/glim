import AppKit
import SwiftUI

/// Redraws a small picture a few times a second.
private struct Living: View {
    var every = 0.12, scale = 2.0
    let draw: (Double, Date) -> PixelCanvas
    var body: some View { TimelineView(.periodic(from: .now, by: every)) { c in Pixel(draw(c.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 600), c.date), scale) } }
}

struct GardenTray: View {
    let world: World
    @ObservedObject var store: PetStore
    @AppStorage("lastSeed") private var last = Food.glowcap.rawValue
    var body: some View {
        let seed = Food(rawValue: last) ?? .glowcap, have = store.s.life.seeds[seed.rawValue] ?? 0
        VStack(spacing: 8) {
            Living(every: 0.2) { t, d in LifeArt.garden(store.s.life.plots, hour: Double(Calendar.current.component(.hour, from: d)) + 0.5, t: t) }
                .overlay { HStack(spacing: 0) { ForEach(0..<4, id: \.self) { i in
                    Button { tend(i, seed) } label: { Color.clear.frame(width: 86, height: 124).contentShape(Rectangle()) }.buttonStyle(.plain).help(status(i)).accessibilityLabel("Pot \(i + 1). \(status(i))")
                } } }
            Shelf(items: Food.crops, columns: 5, cell: CGSize(width: 68, height: 44), picked: Binding(get: { seed }, set: { last = $0.rawValue }), note: { "x\(store.s.life.seeds[$0.rawValue] ?? 0)" }, name: { "\($0.title) seeds" }, dim: { (store.s.life.seeds[$0.rawValue] ?? 0) == 0 }) { Pixel(SceneArt.icon($0), 2.5) }
            Spacer(minLength: 0)
            HStack {
                VStack(alignment: .leading, spacing: 4) { PixelText(seed.title, Ink.dark); Text("Ready in \(span(seed.growMinutes)) if you keep it watered").font(typed(11.5)).fixedSize(horizontal: false, vertical: true) }
                Spacer(minLength: 4); Plate("Seed \(seed.seedPrice)", plain: have > 0) { if store.buySeed(seed) { Sound.shared.play(.coin) } else { broke(world) } }
            }
        }
    }
    private func span(_ m: Double) -> String { m < 60 ? "\(Int(m)) minutes" : m.truncatingRemainder(dividingBy: 60) == 0 ? "\(Int(m / 60)) hour\(m > 60 ? "s" : "")" : String(format: "%.1f hours", m / 60) }
    private func status(_ i: Int) -> String {
        let p = store.s.life.plots[i]; guard let f = p.crop else { return "Empty. Click to plant" }
        return store.ripe(i) ? "\(f.title), ready to pick" : "\(f.title), \(Int(p.grown / f.growMinutes * 100))% grown\(p.water > 0 ? "" : ", thirsty")"
    }
    private func tend(_ i: Int, _ seed: Food) {
        if store.s.life.plots[i].crop == nil { if store.plant(i, seed) { Sound.shared.play(.tap) } else { Sound.shared.play(.hurt); world.say("We're out of those seeds.") } }
        else if store.ripe(i) { let f = store.s.life.plots[i].crop!, n = store.harvest(i); Sound.shared.play(.coin); world.say("We picked \(n) \(f.title.lowercased())!") }
        else if store.s.life.plots[i].water < 100 { store.water(i); Sound.shared.play(.wash) }
        else { world.say(status(i) + ".") }
    }
}

struct CookTray: View {
    let world: World
    @ObservedObject var store: PetStore
    @State private var a: Food?
    @State private var b: Food?
    @State private var made: (Food, Bool)?
    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) { slot(a) { a = nil }; PixelText("+", Ink.soft); slot(b) { b = nil }; PixelText(">", Ink.soft)
                ZStack { Notched(3).fill(Color(Ink.paperLo)); if let m = made { Pixel(SceneArt.icon(m.0), 3) } else if let g = guess { Pixel(SceneArt.icon(g), 3) } else { PixelText("?", Ink.soft, 4) } }.frame(width: 60, height: 60).accessibilityLabel(made?.0.title ?? guess?.title ?? "Unknown dish")
                Spacer(minLength: 0); Plate("Cook", off: a == nil || b == nil) { cook() }
            }
            Text(line).font(typed(12.5)).foregroundStyle(Color(made == nil ? Ink.dark : Ink.red)).frame(maxWidth: .infinity, minHeight: 32, alignment: .leading).fixedSize(horizontal: false, vertical: true)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(62), spacing: 6), count: 5), spacing: 5) { ForEach(Food.basics + Food.crops) { f in
                let n = (store.s.pantry[f.rawValue] ?? 0), used = a == f || b == f
                Button { choose(f) } label: {
                    HStack(spacing: 3) { Pixel(SceneArt.icon(f), 2); PixelText("\(n)", n == 0 ? Ink.soft : Ink.dark) }.frame(width: 62, height: 40).background(Notched(2).fill(Color(used ? 0xF3C777 : 0xFFFCF1))).opacity(n == 0 ? 0.42 : 1).contentShape(Rectangle())
                }.buttonStyle(.plain).disabled(n == 0).help(f.title).accessibilityLabel("\(f.title), \(n) left")
            } }
        }
    }
    /// Once a recipe is known, the pot shows what it will make.
    private var guess: Food? { guard let a, let b else { return nil }; return store.s.life.recipes.first { $0.recipe == [a, b] } }
    private var line: String {
        if let m = made { return m.1 ? (m.0 == .mysterymush ? "Oh no. You invented Mystery mush." : "New recipe! \(m.0.title).") : "\(m.0.title), ready in the pantry." }
        let found = store.s.life.recipes.filter { $0 != .mysterymush }.count
        return found == 9 ? "You know every recipe by heart." : "Put two different things in the pot. \(found) of 9 recipes found."
    }
    private func slot(_ f: Food?, _ clear: @escaping () -> Void) -> some View {
        Button(action: clear) { ZStack { Notched(3).fill(Color(0xFFFCF1)); Notched(3).stroke(Color(Ink.paperEdge), style: StrokeStyle(lineWidth: 2, dash: f == nil ? [4, 4] : [])); if let f { Pixel(SceneArt.icon(f), 3) } }.frame(width: 60, height: 60).contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel(f.map { "\($0.title). Click to take out" } ?? "Empty slot")
    }
    private func choose(_ f: Food) {
        made = nil; Sound.shared.play(.tap)
        if a == f { a = nil } else if b == f { b = nil } else if a == nil { a = f } else { b = f }
    }
    private func cook() {
        guard let x = a, let y = b, let r = store.cook(x, y) else { return }
        made = (r.0, r.isNew); a = nil; b = nil; Sound.shared.play(r.0 == .mysterymush ? .hurt : .gift)
    }
}

struct TravelTray: View {
    let world: World
    @ObservedObject var store: PetStore
    @State private var pick = Place.mosswood
    var body: some View {
        if let p = store.s.life.trip {
            VStack(spacing: 10) {
                Living(every: 0.12, scale: 3) { t, _ in
                    let c = LifeArt.place(p, t: t); var q = Pose(t: t); q.walking = true; q.stride = t * 8; q.eyes = .happy
                    c.blit(GlimArt.draw(store.s.form, store.s.coat, wear: store.s.worn, q, custom: store.custom), 52 - GlimArt.size / 2, 53 - GlimArt.footY); c.frame(0, 0, 104, 56, Ink.dark); return c
                }
                TimelineView(.periodic(from: .now, by: 1)) { c in
                    let left = max(0, Int(store.s.life.tripEnd.timeIntervalSince(c.date).rounded(.up)))
                    PixelText(left >= 3600 ? String(format: "%d:%02d:%02d", left / 3600, left / 60 % 60, left % 60) : String(format: "%d:%02d", left / 60, left % 60), Ink.dark, 4)
                }
                Text("Exploring \(p.title)").font(typed(13)); Plate("Call home", plain: true) { store.callHome() }.help("They'll come back without a souvenir")
            }.frame(maxWidth: .infinity)
        } else {
            VStack(spacing: 8) {
                Shelf(items: Place.allCases, columns: 3, cell: CGSize(width: 113, height: 60), picked: $pick, note: { $0.span }, name: { $0.title }, dim: { _ in false }) { Pixel(LifeArt.thumb($0), 2) }
                Spacer(minLength: 0)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 5) {
                        PixelText(pick.title, Ink.dark); Text(pick.blurb).font(typed(12.5)); let got = pick.finds.filter { store.s.life.finds[$0.rawValue] != nil }.count
                        Text(store.tripProblem ?? "\(got) of 3 souvenirs found").font(typed(12, bold: true)).foregroundStyle(Color(Ink.red))
                    }
                    Spacer(minLength: 4); Plate("Set off", off: store.tripProblem != nil) { store.depart(pick) }
                }
            }
        }
    }
}

struct TricksTray: View {
    @ObservedObject var store: PetStore
    var body: some View {
        VStack(spacing: 6) {
            Text(store.s.energy < 8 ? "\(store.s.name) is too tired. A nap will help." : "Practise until the bar is full. Mastered tricks turn up on your desktop.").font(typed(12)).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
            ForEach(Trick.allCases) { k in let v = store.s.life.skill[k.rawValue] ?? 0, done = v >= 100
                HStack(spacing: 8) {
                    PixelText(k.title, Ink.dark).frame(width: 100, alignment: .leading)
                    HStack(spacing: 2) { ForEach(0..<10, id: \.self) { i in Rectangle().fill(Color(v >= Double(i + 1) * 10 - 0.01 ? (done ? 0xE0A346 : Ink.ember) : Ink.paperLo)).frame(width: 10, height: 14) } }.accessibilityElement(children: .ignore).accessibilityLabel("\(Int(v)) percent learned")
                    Spacer(minLength: 0); Plate(done ? "Show" : "Train", plain: !done, off: store.s.energy < 8) { store.practise(k) }.accessibilityLabel("\(done ? "Show" : "Train") \(k.title)")
                }.frame(height: 36)
            }
        }
    }
}

struct WishesTray: View {
    @ObservedObject var store: PetStore
    var body: some View {
        VStack(spacing: 9) {
            Text("Three small wishes, new every day. Grant them all for 30 extra coins and a seed.").font(typed(12.5)).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
            ForEach(store.wishes) { w in let n = min(w.count, store.s.life.counts[w.id] ?? 0), done = store.s.life.granted.contains(w.id)
                HStack(spacing: 10) {
                    Pixel(LanternArt.glyph(done || store.isReady(w) ? .star : .starOff), 2).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) { Text(w.text).font(typed(14, bold: true)).fixedSize(horizontal: false, vertical: true); Text(done ? "Came true" : "\(n) of \(w.count)").font(typed(12)).foregroundStyle(Color(Ink.red)) }
                    Spacer(minLength: 0)
                    if !done { Plate("+\(w.coins)", off: !store.isReady(w)) { store.grant(w); Sound.shared.play(.gift) }.accessibilityLabel("Collect \(w.coins) coins for \(w.text)") }
                }.padding(.horizontal, 10).frame(height: 62).background(Notched(3).fill(Color(0xFFFCF1))).overlay(Notched(3).stroke(Color(Ink.paperEdge), lineWidth: 2))
            }
        }
    }
}

struct MusicTray: View {
    @ObservedObject var box = MusicBox.shared
    var body: some View {
        VStack(spacing: 7) {
            ForEach(Reel.allCases) { r in let on = box.playing == r
                Button { box.toggle(r) } label: {
                    HStack { VStack(alignment: .leading, spacing: 4) { PixelText(r.title, on ? Ink.cream : Ink.dark); Text(r.blurb).font(typed(11.5)).foregroundStyle(Color(on ? Ink.cream : Ink.soft)) }; Spacer(); PixelText(on ? "Stop" : "Play", on ? Ink.cream : Ink.dark) }
                        .padding(.horizontal, 12).frame(height: 44).background(Notched(3).fill(Color(on ? Ink.red : 0xFFFCF1))).overlay(Notched(3).stroke(Color(on ? 0x6B2118 : Ink.paperEdge), lineWidth: 2)).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("\(on ? "Stop" : "Play") \(r.title)")
            }
            HStack(spacing: 8) { Text("Volume").font(typed(13)); Spacer(); ForEach(1...3, id: \.self) { v in Plate(["Low", "Mid", "High"][v - 1], plain: box.volume != v) { box.volume = v } } }
        }
    }
}

struct FindsTray: View {
    @ObservedObject var store: PetStore
    @State private var tab = 0
    @State private var find = Find.acorn
    var body: some View {
        let l = store.s.life
        VStack(spacing: 8) {
            Tabs(names: ["Shelf", "Cards", "Recipes"], tab: $tab)
            switch tab {
            case 0:
                Shelf(items: Find.allCases, columns: 5, cell: CGSize(width: 68, height: 40), picked: $find, note: { let n = l.finds[$0.rawValue] ?? 0; return n > 0 ? "x\(n)" : "?" }, name: { l.finds[$0.rawValue] == nil ? "Not found yet" : $0.title }, dim: { _ in false }) { f in Pixel(l.finds[f.rawValue] == nil ? shadow(LifeArt.find(f)) : LifeArt.find(f), 2) }
                Spacer(minLength: 0)
                HStack { PixelText(l.finds[find.rawValue] == nil ? "Not found yet" : find.title, Ink.dark); Spacer(); Text(find.place.title).font(typed(12, bold: true)).foregroundStyle(Color(Ink.red)) }.frame(height: 22)
            case 1:
                if l.postcards.isEmpty { Text("No postcards yet. Send \(store.s.name) on a trip and one will turn up here.").font(typed(13)).fixedSize(horizontal: false, vertical: true).padding(.top, 20) }
                ScrollView { VStack(spacing: 12) { ForEach(l.postcards) { p in VStack(spacing: 4) { Pixel(LifeArt.postcard(p), 3).overlay(Rectangle().stroke(Color(Ink.paperEdge), lineWidth: 2)); Text("\(p.place.title), \(p.date.formatted(.dateTime.month(.abbreviated).day()))").font(typed(12, bold: true)) }.accessibilityElement(children: .combine) } }.padding(2).frame(maxWidth: .infinity) }
            default:
                ScrollView { VStack(spacing: 6) { ForEach(Food.dishes.filter { $0.recipe != nil }) { d in let known = l.recipes.contains(d), parts = d.recipe!.sorted { $0.rawValue < $1.rawValue }
                    HStack(spacing: 8) { Pixel(known ? SceneArt.icon(d) : shadow(SceneArt.icon(d)), 2); Text(known ? d.title : "Undiscovered").font(typed(13, bold: true)); Spacer(); if known { Pixel(SceneArt.icon(parts[0]), 2); PixelText("+", Ink.soft); Pixel(SceneArt.icon(parts[1]), 2) } else { Text("Try something with \(parts[0].title.lowercased())").font(typed(11)).foregroundStyle(Color(Ink.soft)) } }.frame(height: 32)
                } }.padding(.trailing, 10) }
            }
        }
    }
    private func shadow(_ c: PixelCanvas) -> PixelCanvas { let o = PixelCanvas(c.w, c.h); for i in 0..<c.px.count where c.px[i] >> 24 > 0 { o.px[i] = 0xFF000000 | Ink.paperEdge }; return o }
}
