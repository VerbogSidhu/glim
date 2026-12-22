import AppKit
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

enum Tray { case home, feed, play, closet, focus, chat, journal, settings, garden, cook, travel, tricks, wishes, music, finds }

/// Two points to the pixel, everywhere.
private let px = 2.0
private extension View {
    /// Places a control on the lantern's pixel grid.
    func at(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ align: Alignment = .center) -> some View { frame(width: w * px, height: h * px, alignment: align).offset(x: x * px, y: y * px) }
}
/// Long text is typewritten: pixel capitals are for labels only.
func typed(_ size: Double = 13, bold: Bool = false) -> Font { .custom(bold ? "AmericanTypewriter-Semibold" : "AmericanTypewriter", size: size) }

struct DeviceView: View {
    @ObservedObject var world: World
    @ObservedObject var store: PetStore
    @State var tray = Tray.home
    @State var board = 0
    @Environment(\.accessibilityReduceMotion) private var calm

    var body: some View {
        ZStack(alignment: .topLeading) {
            Pixel(LanternArt.shell(store.s.shell), px).accessibilityHidden(true)
            GlyphButton(.minimise, "Minimise") { NSApp.keyWindow?.miniaturize(nil) }.at(114, 39, 16, 16)
            GlyphButton(.close, "Close window") { NSApp.keyWindow?.close() }.at(130, 39, 16, 16)
            screen.at(22, 66, 168, 126)
            nameTag.at(17, 199, 178, 15)
            candles.at(18, 217, 123, 41, .topLeading)
            pocket.at(141, 217, 54, 40, .topLeading)
            boards.at(17, 260, 178, 15)
            tools.at(20, 278, 172, 92, .topLeading)
            if let g = world.game { sheet(g.kind.title) { GamePad(game: g, world: world) } }
            else if tray != .home { sheet(title) { panel } }
        }
        .frame(width: Double(LanternArt.w) * px, height: Double(LanternArt.h) * px, alignment: .topLeading)
        .padding(8).font(typed()).foregroundStyle(Color(Ink.dark)).environment(\.colorScheme, .light)
        .animation(calm ? nil : .linear(duration: 0.14), value: tray == .home && world.game == nil)
    }

    private var title: String {
        switch tray { case .home: ""; case .feed: "Pantry"; case .play: "Games"; case .closet: "Closet"; case .focus: "Focus"; case .chat: "Talk"; case .journal: "Journal"; case .settings: "Settings"; case .garden: "Garden"; case .cook: "Kitchen"; case .travel: "Travel"; case .tricks: "Tricks"; case .wishes: "Wishes"; case .music: "Music"; case .finds: "Finds" }
    }

    // MARK: Front of the lantern

    private var screen: some View {
        ScreenImage(feed: world.feed)
            .overlay { InputCatcher(world: world).accessibilityElement().accessibilityLabel("\(store.s.name): \(store.mood.label). Press to pet.").accessibilityAddTraits(.isButton).accessibilityAction { store.pet() } }
            .overlay { if let b = world.bubble, world.game == nil { RoomBubble(feed: world.feed, text: b).allowsHitTesting(false) } }
            .overlay { if let r = world.result { scoreCard(r) } }
            .clipShape(Notched(2))
    }

    private func scoreCard(_ r: (GameKind, Int, Int)) -> some View {
        VStack(spacing: 10) {
            PixelText(r.1 > 0 && r.1 >= (store.s.best[r.0.rawValue] ?? 0) ? "New best!" : r.0.title, Ink.soft)
            PixelText("\(r.1)", Ink.dark, 6)
            HStack(spacing: 4) { Pixel(LanternArt.glyph(.coin), px).accessibilityHidden(true); PixelText("+\(r.2)", Ink.dark) }
            HStack(spacing: 10) { Plate("Again") { world.play(r.0) }; Plate("Done", plain: true) { world.result = nil } }
        }.padding(.horizontal, 22).padding(.vertical, 14).background(Paper()).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color(0x120E1E).opacity(0.55))
    }

    private var nameTag: some View {
        HStack(spacing: 0) {
            PixelText(store.s.name, Ink.dark); Spacer(minLength: 6)
            PixelText(store.away ? "Exploring" : store.tagLine, !store.away && [.sick, .dim, .hungry, .grubby].contains(store.mood) && store.s.form != .egg ? Ink.red : Ink.soft)
        }.padding(.horizontal, 10).frame(maxWidth: .infinity, maxHeight: .infinity).background(Paper())
    }

    private var needs: [(String, String, Double, RGB)] {
        let s = store.s
        return [("FOOD", "Food", s.food, 0xE79A4B), ("JOY", "Joy", s.joy, 0xE27A8C), ("NAP", "Energy", s.energy, 0xE6CF7A), ("BATH", "Cleanliness", s.clean, 0x86BFC4), ("WELL", "Health", s.health, 0x8DB77C)]
    }
    private var candles: some View {
        let egg = store.s.form == .egg, lit = !egg && !store.s.dim
        return HStack(spacing: 0) { ForEach(Array(needs.enumerated()), id: \.offset) { i, n in
            LivePixel(every: 0.25, scale: px, paused: calm || !lit) { t, _ in LanternArt.candle(n.0, egg ? 100 : n.2, n.3, t: calm ? 0 : t, seed: Double(i), lit: lit) }
                .contentShape(Rectangle()).help("\(n.1): \(Int(n.2))%").accessibilityElement(children: .ignore).accessibilityLabel("\(n.1) \(Int(n.2)) percent")
        } }
    }

    private var pocket: some View {
        VStack(spacing: 6) {
            Coins(count: store.s.coins, ink: Ink.cream).frame(height: 32)
            HStack(spacing: 2) {
                GlyphButton(.journal, "Journal") { tray = .journal }; GlyphButton(.photo, "Take a photo") { snapshot() }; GlyphButton(.settings, "Settings") { tray = .settings }
            }
        }.frame(width: 108, height: 62)
    }

    /// The tool that would help most right now, if anything is getting low.
    private var wanted: Tool? {
        let s = store.s
        if s.form == .egg || s.dim || s.asleep || store.away || store.focusEnd != nil { return nil }
        if s.sick { return .heal }
        let low = [(Tool.feed, s.food), (.play, s.joy), (.sleep, s.energy), (.wash, s.messes.isEmpty ? s.clean : min(s.clean, 25))].min { $0.1 < $1.1 }!
        return low.1 < 35 ? low.0 : nil
    }
    /// Things on the adventure board that are waiting for you.
    private var calling: Set<Tool> {
        var o: Set<Tool> = []
        if store.s.life.plots.indices.contains(where: store.ripe) { o.insert(.garden) }
        if store.wishes.contains(where: store.isReady) { o.insert(.wishes) }
        return o
    }
    private var boards: some View {
        HStack(spacing: 6) { ForEach(0..<2, id: \.self) { i in
            let alert = i != board && (i == 1 ? !calling.isEmpty : wanted != nil)
            Button { board = i; Sound.shared.play(.tap) } label: {
                PixelText(["Everyday", "Adventure"][i], board == i ? Ink.dark : alert ? Ink.dark : Ink.cream).frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background { Notched(2).fill(Color(Ink.dark)); Notched(2).fill(Color(board == i ? Ink.paper : alert ? Ink.ember : Ink.wood)).padding(2) }.contentShape(Rectangle())
            }.buttonStyle(Nudge()).accessibilityAddTraits(board == i ? .isSelected : []).accessibilityHint(alert ? "Something here needs you" : "")
        } }
    }
    private func blocked(_ k: Tool) -> String? {
        let s = store.s, egg = s.form == .egg
        if [.closet, .music, .finds, .ball].contains(k) { return nil }
        if egg { return k == .play || k == .talk ? nil : "Hatch the egg first" }
        if store.away { return [.garden, .cook, .travel, .wishes].contains(k) ? nil : "\(s.name) is out exploring" }
        if s.dim { return [.talk, .garden, .cook].contains(k) ? nil : "Pet \(s.name) to rekindle them first" }
        if k == .heal, !s.sick { return "\(s.name) is feeling fine" }
        if k == .travel || k == .tricks, !store.canRoam { return "\(s.name) is still too little" }
        return nil
    }
    private var tools: some View {
        let s = store.s, wish = wanted, waiting = calling, set = board == 0 ? Tool.care : Tool.life
        return VStack(spacing: 0) { ForEach(0..<2, id: \.self) { row in HStack(spacing: 0) { ForEach(Array(set[(row * 4)..<(row * 4 + 4)]), id: \.self) { k in
            HangingTool(kind: k, label: k == .sleep && s.asleep ? "WAKE" : k.rawValue.uppercased(), wanted: wish == k || waiting.contains(k) || (k == .ball && world.ballOut), why: blocked(k), calm: calm) { use(k) }
        } } } }
    }
    private func use(_ k: Tool) {
        Sound.shared.play(.click)
        switch k {
        case .feed: tray = .feed
        case .play: tray = .play
        case .wash: store.wash()
        case .sleep: if store.s.asleep { store.wake() } else { store.sleep() }
        case .heal: if store.s.medicine == 0, !store.buyMedicine() { world.say("We can't afford medicine. Games earn coins!") } else { store.heal() }
        case .closet: tray = .closet
        case .focus: tray = .focus
        case .talk: tray = .chat
        case .garden: tray = .garden
        case .cook: tray = .cook
        case .travel: tray = .travel
        case .tricks: tray = .tricks
        case .wishes: tray = .wishes
        case .music: tray = .music
        case .finds: tray = .finds
        case .ball: world.ballOut.toggle(); world.say(world.ballOut ? "Ball! It's on your desktop. Throw it!" : "Bye, ball.")
        }
    }
    private func snapshot() {
        store.snap(.you)
        let c = PixelCanvas(SceneArt.w, SceneArt.h); world.drawRoom(c)
        guard let img = c.upscaled(8).image() else { return }
        let p = NSSavePanel(); p.allowedContentTypes = [.png]; p.nameFieldStringValue = "\(store.s.name).png"
        if p.runModal() == .OK, let u = p.url { world.say(CustomLook.write(img, to: u) ? "Did I blink?" : "That photo didn't save. Try another folder.") }
    }

    // MARK: The paper that slides out

    private func sheet(_ title: String, @ViewBuilder _ body: () -> some View) -> some View {
        VStack(spacing: 8) {
            ZStack {
                PixelText(title, Ink.dark)
                HStack {
                    Button { world.game == nil ? (tray = .home) : world.quitGame() } label: { HStack(spacing: 0) { Pixel(LanternArt.glyph(.back), px); PixelText(world.game == nil ? "Back" : "Stop", Ink.dark) }.frame(height: 32).contentShape(Rectangle()) }
                        .buttonStyle(.plain).keyboardShortcut(.cancelAction)
                    Spacer(); Coins(count: store.s.coins, ink: Ink.dark)
                }
            }.frame(height: 32)
            Dashes().stroke(Color(Ink.paperEdge), style: StrokeStyle(lineWidth: 2, dash: [4, 4])).frame(height: 2)
            body().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .padding(.horizontal, 14).padding(.top, 6).padding(.bottom, 12)
        .at(13, 199, 186, 177, .top).background(alignment: .topLeading) { Paper(deep: true).at(13, 199, 186, 177) }
        .transition(calm ? .identity : .modifier(active: Slide(p: 1), identity: Slide(p: 0)))
    }

    @ViewBuilder private var panel: some View {
        switch tray {
        case .home: EmptyView()
        case .feed: PantryTray(world: world, store: store)
        case .play: games
        case .closet: ClosetTray(world: world, store: store)
        case .focus: focus
        case .chat: ChatTray(brain: world.brain, store: store)
        case .journal: JournalTray(store: store) { tray = .home }
        case .settings: SettingsTray(world: world, store: store)
        case .garden: GardenTray(world: world, store: store)
        case .cook: CookTray(world: world, store: store)
        case .travel: TravelTray(world: world, store: store)
        case .tricks: TricksTray(store: store)
        case .wishes: WishesTray(store: store)
        case .music: MusicTray(name: store.s.name)
        case .finds: BookTray(world: world, store: store)
        }
    }

    @AppStorage("lastGame") private var lastGame = GameKind.crumbRain.rawValue
    private var games: some View {
        let g = GameKind(rawValue: lastGame) ?? .crumbRain
        return VStack(spacing: 8) {
            // Eleven games now, so the shelf scrolls once it runs to a third row.
            ScrollView { Shelf(items: GameKind.allCases, columns: 5, cell: CGSize(width: 68, height: 52), picked: Binding(get: { g }, set: { lastGame = $0.rawValue }), note: { "*\(store.s.best[$0.rawValue] ?? 0)" }, name: { $0.title }, dim: { _ in false }) { Pixel(LanternArt.ticket($0), 1.5) } }.frame(maxHeight: .infinity)
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 5) { PixelText(g.title, Ink.dark); Text(g.how).font(typed(12)).fixedSize(horizontal: false, vertical: true) }
                Spacer(minLength: 0); Plate("Play") { world.play(g) }
            }
        }
    }

    private var focus: some View {
        HStack(alignment: .top, spacing: 18) {
            if let end = store.focusEnd {
                HStack(alignment: .top, spacing: 18) {
                    let all = Double(max(1, store.focusLength) * 60)
                    LivePixel(every: calm ? 1 : 0.12, scale: px * 1.5) { t, now in LanternArt.hourglass(max(0, end.timeIntervalSince(now)) / all, t: t) }.accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 14) {
                        TimelineView(.periodic(from: end.addingTimeInterval(0.02 - all), by: 1)) { c in // just after each second goes by
                            let whole = Int(max(0, end.timeIntervalSince(c.date)).rounded(.up))
                            PixelText(String(format: "%d:%02d", whole / 60, whole % 60), Ink.dark, 4)
                        }.padding(.top, 22)
                        Text("\(store.s.name) is reading quietly beside you.").font(typed(13)).fixedSize(horizontal: false, vertical: true)
                        Plate("End early", plain: true) { store.stopFocus() }
                    }
                }
            } else {
                Pixel(LanternArt.hourglass(1, t: 0), px * 1.5).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 10) {
                    Text("\(store.s.name) reads while you work. You earn a coin a minute.").font(typed(13)).fixedSize(horizontal: false, vertical: true)
                    ForEach([15, 25, 50], id: \.self) { m in Plate("\(m) minutes", wide: true) { store.startFocus(m) } }
                    Text("\(store.s.focusMinutes) minutes together so far").font(typed(11.5)).foregroundStyle(Color(Ink.soft))
                }.padding(.top, 8)
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: Trays

/// A grid of things on shelves, with one tag at the bottom for whichever is picked.
struct Shelf<Item: Hashable, Art: View>: View {
    let items: [Item], columns: Int, cell: CGSize
    @Binding var picked: Item
    let note: (Item) -> String, name: (Item) -> String, dim: (Item) -> Bool
    @ViewBuilder let art: (Item) -> Art
    var body: some View {
        VStack(spacing: 0) { ForEach(Array(stride(from: 0, to: items.count, by: columns)), id: \.self) { start in
            HStack(spacing: 0) { ForEach(Array(items[start..<min(items.count, start + columns)]), id: \.self) { it in
                Button { picked = it } label: {
                    VStack(spacing: 2) {
                        art(it).opacity(dim(it) ? 0.4 : 1).frame(width: cell.width, height: cell.height, alignment: .bottom)
                        Rectangle().fill(Color(Ink.wood)).frame(height: 4).overlay(alignment: .top) { Rectangle().fill(Color(0x8A6142)).frame(height: 2) }
                        PixelText(note(it), picked == it ? Ink.cream : Ink.dark).padding(.horizontal, 5).padding(.vertical, 3).background(picked == it ? Color(Ink.red) : .clear)
                    }.frame(width: cell.width).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel("\(name(it)), \(note(it))").accessibilityAddTraits(picked == it ? .isSelected : []).help(name(it))
            } }.frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 5)
        } }
    }
}

private struct PantryTray: View {
    let world: World
    @ObservedObject var store: PetStore
    @AppStorage("lastFood") private var last = Food.moonberry.rawValue
    @State private var tab = 0
    private var sets: [[Food]] { [Food.basics, Food.treats, Food.crops, Food.dishes] }
    var body: some View {
        let picked = Food(rawValue: last) ?? .moonberry, food = sets[tab].contains(picked) ? picked : sets[tab][0], have = store.s.pantry[food.rawValue] ?? 0
        let secret = tab == 3 && !store.s.knows(food) && have == 0
        VStack(spacing: 8) {
            Tabs(names: ["Snacks", "Treats", "Grown", "Cooked"], tab: $tab)
            ScrollView { Shelf(items: sets[tab], columns: 5, cell: CGSize(width: 68, height: 50), picked: Binding(get: { food }, set: { last = $0.rawValue }),
                  note: { let n = store.s.pantry[$0.rawValue] ?? 0; return n > 0 ? "x\(n)" : "none" }, name: { tab == 3 && !store.s.knows($0) ? "Undiscovered" : $0.title }, dim: { (store.s.pantry[$0.rawValue] ?? 0) == 0 }) { Pixel(SceneArt.icon($0), 3) } }.frame(maxHeight: .infinity) // the cooked shelf runs to five rows
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 4) { PixelText(secret ? "Undiscovered" : food.title, Ink.dark); Text(secret ? "Two things in the pot make this" : have == 0 && tab == 2 ? "Grow it in the garden" : have == 0 && tab == 3 ? "Cook another in the kitchen" : about(food)).font(typed(11.5)).fixedSize(horizontal: false, vertical: true) }
                Spacer(minLength: 0)
                Plate("Feed", off: have == 0) { store.feed(food) }
                if food.price > 0 { Plate("Buy \(food.price)", plain: true) { if store.buyFood(food) { Sound.shared.play(.coin) } else { broke(world) } } }
            }
        }.onAppear { tab = sets.firstIndex { $0.contains(picked) } ?? 0 }
    }
    private func about(_ f: Food) -> String {
        let e = f.effect
        var t = [e.0 >= 30 ? "Very filling" : e.0 >= 15 ? "A good bite" : "Light snack"]
        if e.1 >= 15 { t.append("a real treat") }
        if e.2 <= -5 { t.append("makes them sleepy") } else if e.3 >= 4 { t.append("good for them") } else if e.3 <= -2 { t.append("a bit naughty") }
        return (store.s.knowsFavourite && f == store.s.favourite ? "Their favourite! " : store.tasteNote(f)) + t.joined(separator: ", ")
    }
}

@MainActor func broke(_ w: World) { Sound.shared.play(.hurt); w.say("Not enough coins. Games and focus earn more.") }

private struct ClosetTray: View {
    let world: World
    @ObservedObject var store: PetStore
    @State private var tab = 0
    @State private var hat = Hat.bow
    @State private var room = Room.attic
    @State private var shell = Shell.moss
    var body: some View {
        let s = store.s
        VStack(spacing: 8) {
            Tabs(names: ["Outfits", "Rooms", "Lantern", "Decor"], tab: $tab)
            switch tab {
            case 0:
                Shelf(items: Hat.allCases, columns: 5, cell: CGSize(width: 68, height: 36), picked: $hat, note: { s.worn.contains($0) ? "on" : s.hats.contains($0) ? "own" : "\($0.price)" }, name: { $0.title }, dim: { _ in false }) { Pixel(SceneArt.hatIcon($0).trimmed(), 2) }
                foot(hat.title + " \u{00B7} " + hat.slot.title, s.hats.contains(hat) ? (s.worn.contains(hat) ? "Take off" : store.clash(hat) != nil ? "Swap" : "Wear") : "Buy \(hat.price)", extra: s.worn.isEmpty ? nil : ("All off", { store.undress(); return true })) { store.pick(hat) }
            case 1:
                Shelf(items: Room.allCases, columns: 3, cell: CGSize(width: 113, height: 56), picked: $room, note: { s.room == $0 ? "here" : s.rooms.contains($0) ? "own" : "\($0.price)" }, name: { $0.title }, dim: { _ in false }) { RoomThumb(room: $0) }
                foot(room.title, s.room == room ? nil : s.rooms.contains(room) ? "Move in" : "Buy \(room.price)") { store.pick(room) }
            case 2:
                Shelf(items: Shell.allCases, columns: 5, cell: CGSize(width: 68, height: 76), picked: $shell, note: { s.shell == $0 ? "on" : s.shells.contains($0) ? "own" : "\($0.price)" }, name: { $0.title }, dim: { _ in false }) { Pixel(LanternArt.lanternIcon($0), px) }
                foot(shell.title + " enamel", s.shell == shell ? nil : s.shells.contains(shell) ? "Use" : "Buy \(shell.price)") { store.pick(shell) }
            default: DecorShelf(world: world, store: store)
            }
        }.onAppear { hat = s.worn.last ?? .bow; room = s.room; shell = s.shell }
    }
    private func foot(_ name: String, _ action: String?, extra: (String, () -> Bool)? = nil, _ act: @escaping () -> Bool) -> some View {
        Group {
            Spacer(minLength: 0)
            HStack { PixelText(name, Ink.dark); Spacer(); if let extra { Plate(extra.0, plain: true) { _ = extra.1(); Sound.shared.play(.click) } }; if let action { Plate(action) { if act() { Sound.shared.play(action.hasPrefix("Buy") ? .coin : .click) } else { broke(world) } } } else { Text("In use").font(typed(12.5, bold: true)).foregroundStyle(Color(Ink.red)) } }.frame(height: 32)
        }
    }
}

struct ChatTray: View {
    @ObservedObject var brain: Brain
    let store: PetStore
    @State private var draft = ""
    @FocusState private var focused: Bool
    var body: some View {
        VStack(spacing: 8) {
            ScrollViewReader { r in ScrollView { VStack(alignment: .leading, spacing: 8) {
                if brain.log.isEmpty { Text(brain.smart ? "Say anything into the tin can. Replies are made on this Mac and stay here." : "Say anything into the tin can. This Mac's on-device model isn't available, so \(store.s.name) sticks to a small set of replies.").foregroundStyle(Color(Ink.soft)).fixedSize(horizontal: false, vertical: true) }
                ForEach(brain.log) { l in
                    Text(l.text).font(typed(13.5)).textSelection(.enabled).fixedSize(horizontal: false, vertical: true).padding(.horizontal, 10).padding(.vertical, 7)
                        .background(Notched(2).fill(Color(l.mine ? 0xF3C777 : 0xFFFCF1))).overlay(Notched(2).stroke(Color(Ink.paperEdge), lineWidth: 2)).frame(maxWidth: 270, alignment: l.mine ? .trailing : .leading).frame(maxWidth: .infinity, alignment: l.mine ? .trailing : .leading).id(l.id)
                }
                if brain.thinking { Text("\(store.s.name) is thinking...").foregroundStyle(Color(Ink.soft)) }
            }.padding(2).frame(maxWidth: .infinity, alignment: .leading) }.onChange(of: brain.log.count) { if let l = brain.log.last { r.scrollTo(l.id, anchor: .bottom) } } }
            HStack(spacing: 8) {
                TextField("", text: $draft, prompt: Text("Say something to \(store.s.name)").foregroundStyle(Color(Ink.soft))).textFieldStyle(.plain).font(typed(13.5)).focused($focused).onSubmit(send)
                    .padding(.horizontal, 10).frame(height: 32).background(Notched(2).fill(Color(0xFFFCF1))).overlay(Notched(2).stroke(Color(Ink.dark), lineWidth: 2))
                Plate("Send", off: brain.thinking || draft.trimmingCharacters(in: .whitespaces).isEmpty, act: send)
            }
        }.onAppear { focused = true }
    }
    private func send() {
        let t = draft.trimmingCharacters(in: .whitespaces); guard !t.isEmpty, !brain.thinking else { return }
        draft = ""; store.bump("talk"); Task { await brain.send(String(t.prefix(500)), store) }
    }
}

private struct JournalTray: View {
    @ObservedObject var store: PetStore
    let leave: () -> Void
    @State private var tab = 0
    @State private var sure = false
    var body: some View {
        VStack(spacing: 8) {
            Tabs(names: ["Diary", "Stars", "Family"], tab: $tab)
            ScrollView { VStack(alignment: .leading, spacing: 9) {
                switch tab {
                case 0:
                    ForEach(store.s.journal) { e in VStack(alignment: .leading, spacing: 1) { Text(e.date, format: .dateTime.month(.abbreviated).day().hour().minute()).font(typed(11, bold: true)).foregroundStyle(Color(Ink.red)); Text(e.text).font(typed(13.5)).fixedSize(horizontal: false, vertical: true) } }
                case 1:
                    Text("\(store.s.unlocked.count) of \(Achievement.all.count) found").font(typed(12, bold: true)).foregroundStyle(Color(Ink.red))
                    ForEach(Achievement.all) { a in let got = store.s.unlocked[a.id] != nil
                        HStack(spacing: 8) { Pixel(LanternArt.glyph(got ? .star : .starOff), px).accessibilityLabel(got ? "Earned" : "Not yet"); VStack(alignment: .leading, spacing: 1) { Text(a.title).font(typed(13, bold: true)); Text(a.detail).font(typed(11.5)) }; Spacer(); PixelText("+\(a.reward)", got ? Ink.soft : Ink.dark) }.foregroundStyle(Color(got ? Ink.dark : Ink.soft))
                    }
                default: family
                }
            }.padding(.trailing, 10).frame(maxWidth: .infinity, alignment: .leading) }
        }
    }
    @ViewBuilder private var family: some View {
        let s = store.s
        HStack(alignment: .center, spacing: 10) {
            Pixel(GlimArt.draw(s.form, s.coat, wear: s.form == .egg ? [] : s.worn, Pose(), custom: store.custom).trimmed(), px).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                PixelText(s.name, Ink.dark); Text(s.form == .egg ? "An egg" : "\(s.form.title), day \(store.ageDays + 1)").font(typed(12.5, bold: true)); Text(s.form.blurb).font(typed(12)).fixedSize(horizontal: false, vertical: true)
                if let p = store.stageProgress { Text("\(Int(min(1, max(0, p)) * 100))% of the way to the next stage").font(typed(12)).foregroundStyle(Color(Ink.red)) }
            }
        }
        if s.form.isAdult {
            if sure { Text("\(s.name) will move to this album for good. Coins and belongings stay.").font(typed(12.5)); HStack { Plate("Goodbye") { store.newGeneration(); leave() }; Plate("Stay", plain: true) { sure = false } } } else { Plate("Start a new egg", plain: true) { sure = true } }
        }
        if !s.album.isEmpty { HStack(alignment: .bottom, spacing: 12) { ForEach(s.album.prefix(4)) { a in VStack(spacing: 3) { Pixel(GlimArt.draw(a.form, a.coat, wear: a.outfit, Pose()).trimmed(), 1); Text(a.name).font(typed(11.5, bold: true)) } } } }
    }
}

struct SettingsTray: View {
    let world: World
    @ObservedObject var store: PetStore
    @State private var login = SMAppService.mainApp.status == .enabled
    @State private var problem: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack { Text("Name").font(typed(13.5)); TextField("Name", text: Binding(get: { store.s.name }, set: { store.s.name = String($0.prefix(12)) })).textFieldStyle(.plain).font(typed(13.5, bold: true)).padding(.horizontal, 8).frame(height: 28).background(Notched(2).fill(Color(0xFFFCF1))).overlay(Notched(2).stroke(Color(Ink.paperEdge), lineWidth: 2)) }.padding(.bottom, 2)
            Toggle("Roam the desktop", isOn: $store.s.roams); Toggle("Climb on windows", isOn: $store.s.climbs).disabled(!store.s.roams)
            Toggle("Chatter", isOn: $store.s.chatter); Toggle("Sounds", isOn: Binding(get: { store.s.sound }, set: { store.s.sound = $0; Sound.shared.enabled = $0 }))
            HStack(spacing: 8) {
                Text("Bomb chance").font(typed(13.5)); Spacer(minLength: 0)
                let all = BallKind.bombChoices, at = all.firstIndex(of: store.s.bombChance) ?? 1, p = store.s.bombChance
                Plate("-", plain: true, off: at == 0) { store.s.bombChance = all[max(0, at - 1)] }
                Text(p == 0 ? "Never" : p == 100 ? "Always" : "\(p)%").font(typed(13.5, bold: true)).frame(width: 58)
                Plate("+", plain: true, off: at == all.count - 1) { store.s.bombChance = all[min(all.count - 1, at + 1)] }
            }
            Toggle("Open when I log in", isOn: Binding(get: { login }, set: { on in do { if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }; login = on; problem = nil } catch { problem = "macOS didn't allow that. Move Glim to Applications and try again." } }))
            HStack(spacing: 8) {
                if let c = store.custom { Pixel(c, 0.7) }
                Text(problem ?? "Use your own picture as the pet").font(typed(12)).foregroundStyle(Color(problem == nil ? Ink.dark : Ink.red)).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if store.custom != nil { Plate("Undo", plain: true) { store.clearCustomLook() } }
                Plate("Pick", plain: true) { choose() }
            }.padding(.top, 2)
        }.toggleStyle(Lever())
    }
    private func choose() {
        let p = NSOpenPanel(); p.allowedContentTypes = [.png, .jpeg, .gif, .heic, .webP]
        if p.runModal() == .OK, let u = p.url { problem = store.setCustomLook(from: u) ? nil : "That picture couldn't be opened. Try a PNG." }
    }
}

/// Real controls for whichever game is running, so the lantern is the gamepad.
private struct GamePad: View {
    let game: MiniGame, world: World
    private var keys: [(String, GameKey)] { switch game.kind { case .crumbRain: [("<", .left), (">", .right)]; case .echoLanterns: [("1", .n1), ("2", .n2), ("3", .n3), ("4", .n4)]; case .rolyHill: [("Hop!", .action)]; case .starFishing: [("Hold", .action)]; case .snackTower: [("Drop", .action)]; default: game.kind.pads } }
    var body: some View {
        VStack(spacing: 22) {
            Text(game.kind.how).font(typed(13)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).padding(.top, 14)
            HStack(spacing: 12) { ForEach(keys, id: \.0) { k in PadKey(label: k.0) { down in if down { game.held.insert(k.1); game.press(k.1) } else { game.held.remove(k.1) } } } }.frame(height: 150)
        }
    }
}
private struct PadKey: View {
    let label: String, act: (Bool) -> Void
    @State private var down = false
    var body: some View {
        PixelText(label, Ink.dark, 4).frame(maxWidth: .infinity, maxHeight: .infinity).background(Brass(pressed: down)).offset(y: down ? 4 : 0).contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { _ in if !down { down = true; act(true) } }.onEnded { _ in down = false; act(false) })
            .accessibilityElement(children: .ignore).accessibilityLabel(label == "<" ? "Left" : label == ">" ? "Right" : label).accessibilityAddTraits(.isButton).accessibilityAction { act(true); act(false) }
    }
}

// MARK: Pieces

private struct HangingTool: View {
    let kind: Tool, label: String, wanted: Bool, why: String?, calm: Bool, act: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: act) { Color.clear.frame(width: 86, height: 92).contentShape(Rectangle()) }
            .buttonStyle(Hung(kind: kind, label: label, wanted: wanted, off: why != nil, hover: hover, calm: calm)).disabled(why != nil)
            .onHover { hover = $0 }.help(why ?? "").accessibilityLabel(label.capitalized).accessibilityHint(why ?? (wanted ? "Needed now" : ""))
    }
    private struct Hung: ButtonStyle {
        let kind: Tool, label: String, wanted: Bool, off: Bool, hover: Bool, calm: Bool
        func makeBody(configuration c: Configuration) -> some View {
            let moving = !calm && !off && (hover || wanted)
            let pressed = c.isPressed
            c.label.background { LivePixel(every: 0.08, scale: px, paused: !moving) { t, _ in
                LanternArt.tool(kind, label: label, swing: moving ? sin(t * (hover ? 7 : 4)) * (hover ? 0.5 : 0.35) : 0, off: off, wanted: wanted && !off, hover: hover && !off, pressed: pressed, t: t)
            }.allowsHitTesting(false) }
        }
    }
}

private struct GlyphButton: View {
    let glyph: LanternArt.Glyph, name: String, act: () -> Void
    @State private var hover = false
    init(_ g: LanternArt.Glyph, _ n: String, _ a: @escaping () -> Void) { glyph = g; name = n; act = a }
    var body: some View { Button(action: act) { Pixel(LanternArt.glyph(glyph, hover: hover), px).contentShape(Rectangle()) }.buttonStyle(Nudge()).onHover { hover = $0 }.help(name).accessibilityLabel(name) }
}
private struct Nudge: ButtonStyle { func makeBody(configuration c: Configuration) -> some View { c.label.offset(y: c.isPressed ? 2 : 0) } }

private struct Coins: View {
    let count: Int, ink: RGB
    var body: some View { HStack(spacing: 2) { Pixel(LanternArt.glyph(.coin), px); PixelText("\(count)", ink) }.accessibilityElement(children: .ignore).accessibilityLabel("\(count) coins") }
}

struct Tabs: View {
    let names: [String]
    @Binding var tab: Int
    var body: some View {
        HStack(spacing: 6) { ForEach(names.indices, id: \.self) { i in
            Button { tab = i } label: { PixelText(names[i], tab == i ? Ink.cream : Ink.dark).frame(maxWidth: .infinity).frame(height: 26).background(Notched(2).fill(Color(tab == i ? Ink.red : Ink.paperLo))).contentShape(Rectangle()) }
                .buttonStyle(.plain).accessibilityAddTraits(tab == i ? .isSelected : [])
        } }
    }
}

/// A stamped brass plate, the one button shape on paper.
struct Plate: View {
    let label: String, plain: Bool, wide: Bool, off: Bool, act: () -> Void
    init(_ l: String, plain: Bool = false, wide: Bool = false, off: Bool = false, act: @escaping () -> Void) { label = l; self.plain = plain; self.wide = wide; self.off = off; self.act = act }
    var body: some View { Button(action: act) { PixelText(label, off ? Ink.soft : Ink.dark).padding(.horizontal, 10).frame(maxWidth: wide ? .infinity : nil).frame(height: 30).contentShape(Rectangle()) }.buttonStyle(Look(plain: plain, off: off)).disabled(off).fixedSize(horizontal: !wide, vertical: true) }
    private struct Look: ButtonStyle {
        let plain: Bool, off: Bool
        func makeBody(configuration c: Configuration) -> some View {
            c.label.background { if plain || off { Notched(2).fill(Color(off ? Ink.paperLo : 0xFFFCF1)).overlay(Notched(2).stroke(Color(off ? Ink.paperEdge : Ink.dark), lineWidth: 2)) } else { Brass(pressed: c.isPressed) } }.offset(y: c.isPressed ? 2 : 0)
        }
    }
}
private struct Ticket: ButtonStyle { func makeBody(configuration c: Configuration) -> some View { c.label.background(Notched(3).fill(Color(c.isPressed ? Ink.paperLo : 0xFFFCF1))).overlay(Notched(3).stroke(Color(Ink.paperEdge), lineWidth: 2)).offset(y: c.isPressed ? 2 : 0) } }

private struct Brass: View {
    let pressed: Bool
    var body: some View {
        GeometryReader { g in ZStack(alignment: .top) {
            Notched(2).fill(Color(Ink.brassDk)); Notched(2).fill(Color(Ink.brass)).padding(2)
            Rectangle().fill(Color(pressed ? Ink.brassLo : Ink.brassHi)).frame(width: max(0, g.size.width - 12), height: 2).padding(.top, 4)
            Rectangle().fill(Color(pressed ? Ink.brass : Ink.brassLo)).frame(width: max(0, g.size.width - 8), height: 2).padding(.top, max(0, g.size.height - 4))
        } }
    }
}
private struct Paper: View {
    var deep = false
    var body: some View { ZStack { Notched(deep ? 4 : 2).fill(Color(Ink.dark)).offset(y: 2); Notched(deep ? 4 : 2).fill(Color(Ink.paperEdge)); Notched(deep ? 4 : 2).fill(Color(Ink.paper)).padding(2) } }
}

/// A rectangle whose corners step in on the pixel grid instead of curving.
struct Notched: Shape {
    let n: Int
    init(_ n: Int) { self.n = n }
    func path(in r: CGRect) -> Path {
        var p = Path(); let k = Double(n)
        func steps(_ cx: Double, _ cy: Double, _ sx: Double, _ sy: Double, _ rev: Bool) -> [CGPoint] {
            var o: [CGPoint] = []
            for i in 0...n { let a = Double(i) * px, b = (k - Double(i)) * px; o.append(CGPoint(x: cx + sx * a, y: cy + sy * b)); if i < n { o.append(CGPoint(x: cx + sx * (a + px), y: cy + sy * b)) } }
            return rev ? o.reversed() : o
        }
        p.addLines(steps(r.minX, r.minY, 1, 1, false) + steps(r.maxX, r.minY, -1, 1, true) + steps(r.maxX, r.maxY, -1, -1, false) + steps(r.minX, r.maxY, 1, -1, true)); p.closeSubpath()
        return p
    }
}
private struct Dashes: Shape { func path(in r: CGRect) -> Path { var p = Path(); p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY)); return p } }
/// Moves in four hard steps, like a drawer on a ratchet.
private struct Slide: ViewModifier, Animatable {
    var p: Double
    var animatableData: Double { get { p } set { p = newValue } }
    func body(content: Content) -> some View { content.offset(y: (p * 4).rounded(.up) * 24).opacity(p > 0.95 ? 0 : 1) }
}

private struct Lever: ToggleStyle {
    @Environment(\.isEnabled) private var on
    func makeBody(configuration c: Configuration) -> some View {
        Button { c.isOn.toggle(); Sound.shared.play(.click) } label: { HStack { c.label.font(typed(13.5)); Spacer(); Pixel(LanternArt.lever(c.isOn), px) }.frame(height: 30).contentShape(Rectangle()) }.buttonStyle(.plain).opacity(on ? 1 : 0.45).accessibilityRepresentation { Toggle(isOn: c.$isOn) { c.label } }
    }
}

/// Pixel capitals. Names with letters the bitmap font lacks fall back to Menlo.
struct PixelText: View {
    let text: String, color: RGB, scale: Double
    init(_ t: String, _ c: RGB, _ s: Double = 2) { text = t; color = c; scale = s }
    var body: some View {
        let t = text.replacingOccurrences(of: "\u{2019}", with: "'")
        if t.uppercased().allSatisfy({ PixelFont.glyphs[$0] != nil }) {
            let c = PixelCanvas(max(1, t.count * 6 - 1), 7); let _ = c.text(t, 0, 0, color)
            Pixel(c, scale).accessibilityElement(children: .ignore).accessibilityLabel(text)
        } else { Text(text).font(.custom("Menlo-Bold", size: scale * 7)).foregroundStyle(Color(color)).lineLimit(1) }
    }
}

struct ScreenImage: NSViewRepresentable {
    let feed: ScreenFeed
    func makeNSView(context: Context) -> PixelView { let v = PixelView(); v.layer?.backgroundColor = NSColor(Color(0x1B1533)).cgColor; feed.view = v; return v }
    func updateNSView(_ v: PixelView, context: Context) { if feed.view !== v { feed.view = v } }
}
/// Shows a pixel picture, and changes it without SwiftUI having to lay anything out. Clicks go to whatever it's part of.
class PixelView: NSView {
    private var canvas: PixelCanvas?
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true; layerContentsRedrawPolicy = .never
        layer?.magnificationFilter = .nearest; layer?.contentsGravity = .resize; layer?.actions = ["contents": NSNull()]
    }
    required init?(coder: NSCoder) { nil }
    func show(_ c: PixelCanvas) { if !c.same(as: canvas) { canvas = c; layer?.contents = c.image() } }
    override func hitTest(_ p: NSPoint) -> NSView? { nil }
    /// Only for taking pictures of the window. On screen the layer has it already.
    override func draw(_ r: NSRect) {
        guard let g = NSGraphicsContext.current?.cgContext, let i = canvas?.image() else { return }
        g.interpolationQuality = .none; g.draw(i, in: bounds)
    }
}
/// A small picture that moves by itself, redrawn every so often while its window can be seen.
struct LivePixel: NSViewRepresentable {
    let every: Double, scale: Double, paused: Bool, draw: @MainActor (Double, Date) -> PixelCanvas
    init(every: Double, scale: Double = 2, paused: Bool = false, _ draw: @escaping @MainActor (Double, Date) -> PixelCanvas) { self.every = every; self.scale = scale; self.paused = paused; self.draw = draw }
    func makeNSView(context: Context) -> Mover { Mover() }
    func updateNSView(_ v: Mover, context: Context) { v.set(every, paused, draw) }
    static func dismantleNSView(_ v: Mover, coordinator: ()) { v.stop() }
    func sizeThatFits(_ p: ProposedViewSize, nsView v: Mover, context: Context) -> CGSize? { CGSize(width: v.size.width * scale, height: v.size.height * scale) }
    final class Mover: PixelView {
        private(set) var size = CGSize.zero
        private var every = 1.0, paused = true, paint: (@MainActor (Double, Date) -> PixelCanvas)?, timer: Timer?, watching: NSObjectProtocol?
        func set(_ e: Double, _ p: Bool, _ d: @escaping @MainActor (Double, Date) -> PixelCanvas) { if e != every { stop() }; every = e; paused = p; paint = d; refresh(); run() }
        private func refresh() { let now = Date(); if let c = paint?(now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 600), now) { size = CGSize(width: c.w, height: c.h); show(c) } }
        func stop() { timer?.invalidate(); timer = nil }
        private func run() {
            guard !paused, let window, window.occlusionState.contains(.visible) else { stop(); return }
            guard timer == nil else { return }
            let t = Timer(timeInterval: every, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
            t.tolerance = every / 5; RunLoop.main.add(t, forMode: .common); timer = t
        }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let watching { NotificationCenter.default.removeObserver(watching) }; watching = nil
            if let window { watching = NotificationCenter.default.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.run() } } }
            run()
        }
    }
}
/// Speech that follows the pet around its room, resting just above its head.
struct RoomBubble: View {
    @ObservedObject var feed: ScreenFeed
    let text: String
    @State private var size = CGSize.zero
    var body: some View {
        GeometryReader { g in
            let k = g.size.width / Double(SceneArt.w), half = size.width / 2
            SpeechBubble(text: text).onGeometryChange(for: CGSize.self, of: \.size) { size = $0 }
                .position(x: min(max(feed.head.x * k, half), g.size.width - half), y: max(feed.head.y * k - size.height / 2, size.height / 2))
        }
    }
}
struct Pixel: View {
    let canvas: PixelCanvas, scale: Double
    init(_ c: PixelCanvas, _ s: Double) { canvas = c; scale = s }
    var body: some View { if let i = canvas.image() { Image(decorative: i, scale: 1).interpolation(.none).resizable().frame(width: Double(canvas.w) * scale, height: Double(canvas.h) * scale) } }
}
struct RoomThumb: View {
    private static var cache: [Room: PixelCanvas] = [:]
    let room: Room
    var body: some View {
        // Every third pixel of the real room, so thumbnails stay on the grid.
        let c: PixelCanvas = Self.cache[room] ?? {
            let n = PixelCanvas(SceneArt.w, SceneArt.h); SceneArt.room(n, room, date: Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 4, hour: 17))!, t: 3, weather: .clear)
            let o = PixelCanvas(52, 28); for y in 0..<28 { for x in 0..<52 { o.px[y * 52 + x] = n.px[min(n.h - 1, 10 + y * 3) * n.w + 6 + x * 3] } }; o.frame(0, 0, 52, 28, Ink.dark); Self.cache[room] = o; return o
        }()
        Pixel(c, 2)
    }
}
/// Feeds mouse and keyboard to the pixel screen.
struct InputCatcher: NSViewRepresentable {
    let world: World
    func makeNSView(context: Context) -> Catcher { let v = Catcher(); v.world = world; return v }
    func updateNSView(_ v: Catcher, context: Context) { if world.game != nil, v.window?.firstResponder !== v { v.window?.makeFirstResponder(v) } }
    final class Catcher: NSView {
        weak var world: World?
        override var acceptsFirstResponder: Bool { true }
        override var mouseDownCanMoveWindow: Bool { false }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override func updateTrackingAreas() { super.updateTrackingAreas(); trackingAreas.forEach(removeTrackingArea); addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways], owner: self)) }
        private func at(_ e: NSEvent) -> (Double, Double) { let p = convert(e.locationInWindow, from: nil); return (p.x / bounds.width * 168, (1 - p.y / bounds.height) * 126) }
        override func mouseMoved(with e: NSEvent) { let p = at(e); world?.pointer = p; world?.game?.point(p.0) }
        override func mouseDragged(with e: NSEvent) { mouseMoved(with: e) }
        override func mouseExited(with e: NSEvent) { world?.pointer = nil }
        override func mouseUp(with e: NSEvent) { world?.game?.held.remove(.action) }
        override func mouseDown(with e: NSEvent) { window?.makeFirstResponder(self); world?.game?.held.insert(.action); let p = at(e); world?.screenClick(p.0, p.1) }
        private func key(_ e: NSEvent) -> GameKey? { switch e.keyCode { case 123: .left; case 124: .right; case 49, 126, 36: .action; case 18: .n1; case 19: .n2; case 20: .n3; case 21: .n4; default: nil } }
        override func keyDown(with e: NSEvent) { guard let g = world?.game, let k = key(e) else { super.keyDown(with: e); return }; if !e.isARepeat { g.held.insert(k); g.press(k) } }
        override func keyUp(with e: NSEvent) { if let k = key(e) { world?.game?.held.remove(k) } }
    }
}
