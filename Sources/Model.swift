import Foundation
import SwiftUI

// MARK: Catalogue

enum Food: String, Codable, CaseIterable, Identifiable {
    case moonberry, toast, riceball, carrot, dumpling, noodles, pudding, honeymilk, starcandy, hotcocoa
    case glowcap, sunroot, dewmelon, emberpepper, moonbean
    case berrypie, sunroottoastie, glowcapnoodles, melonfloat, emberdumplings, moonbeanmousse, cometcocoa, goldensoup, fireflysalad, mysterymush
    // More snacks and dishes, in Tastes.swift
    case pancake, mochi, cheese, apple, cookie, popcorn, fishcake, lemon, broccoli, marshmallow
    case honeypancakes, berrymochi, cheesytoast, applecrumble, starpopcorn, fishyriceball, lemonade, cheesytrees, fluffycocoa, smore, carrotcake, fishnoodles
    var id: String { rawValue }
    var title: String {
        switch self {
        case .riceball: "Rice ball"
        case .honeymilk: "Honey milk"
        case .starcandy: "Star candy"
        case .hotcocoa: "Hot cocoa"
        case .emberpepper: "Ember pepper"
        case .berrypie: "Berry pie"
        case .sunroottoastie: "Root toastie"
        case .glowcapnoodles: "Glow noodles"
        case .melonfloat: "Melon float"
        case .emberdumplings: "Hot dumplings"
        case .moonbeanmousse: "Bean mousse"
        case .cometcocoa: "Comet cocoa"
        case .goldensoup: "Golden soup"
        case .fireflysalad: "Firefly salad"
        case .mysterymush: "Mystery mush"
        default: Food.moreTitles[self] ?? rawValue.capitalized
        }
    }
    var price: Int {
        switch self {
        case .moonberry: 4
        case .toast: 5
        case .carrot: 6
        case .riceball: 9
        case .honeymilk: 10
        case .dumpling: 13
        case .starcandy: 14
        case .hotcocoa: 15
        case .noodles: 18
        case .pudding: 20
        default: Food.morePrices[self] ?? 0 // grown or cooked, never sold
        }
    }
    /// food, joy, energy, health
    var effect: (Double, Double, Double, Double) {
        switch self {
        case .moonberry: (12, 4, 0, 2)
        case .toast: (18, 2, 2, 0)
        case .carrot: (14, -1, 2, 6)
        case .riceball: (26, 4, 3, 1)
        case .honeymilk: (10, 8, -8, 4)
        case .dumpling: (32, 8, 2, 0)
        case .starcandy: (6, 18, 8, -4)
        case .hotcocoa: (10, 16, 4, 1)
        case .noodles: (44, 8, 4, 0)
        case .pudding: (20, 20, 2, -2)
        case .glowcap: (12, 8, 4, 3)
        case .sunroot: (18, 2, 10, 4)
        case .dewmelon: (16, 12, 4, 5)
        case .emberpepper: (8, 6, 18, 0)
        case .moonbean: (14, 10, -6, 8)
        case .berrypie: (36, 22, 6, 2)
        case .sunroottoastie: (44, 14, 18, 5)
        case .glowcapnoodles: (60, 22, 10, 4)
        case .melonfloat: (26, 32, 6, 8)
        case .emberdumplings: (50, 22, 28, 2)
        case .moonbeanmousse: (36, 42, -8, 10)
        case .cometcocoa: (20, 40, 22, 0)
        case .goldensoup: (48, 12, 14, 16)
        case .fireflysalad: (34, 24, 20, 14)
        case .mysterymush: (15, -4, 0, 0)
        default: Food.moreEffects[self] ?? (10, 4, 0, 0)
        }
    }
    var isSweet: Bool { [.starcandy, .pudding, .hotcocoa, .berrypie, .cometcocoa, .moonbeanmousse].contains(self) || Food.moreSweets.contains(self) }
}

enum Room: String, Codable, CaseIterable, Identifiable {
    case attic, greenhouse, seaside, cabin, observatory
    var id: String { rawValue }
    var title: String { self == .cabin ? "Snow cabin" : rawValue.capitalized }
    var price: Int { [.attic: 0, .greenhouse: 180, .seaside: 260, .cabin: 260, .observatory: 420][self]! }
}

enum Shell: String, Codable, CaseIterable, Identifiable {
    case moss, plum, ink, berry, butter
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    var price: Int { self == .moss ? 0 : 120 }
}

enum Trait: String, Codable, CaseIterable {
    case cheeky, dreamy, brave, shy, gluttonous, cuddly, musical
    var title: String { self == .gluttonous ? "Always snacking" : rawValue.capitalized }
}

enum GameKind: String, Codable, CaseIterable, Identifiable {
    case crumbRain, echoLanterns, rolyHill, starFishing, snackTower
    case boopPatrol, mrrpMelody, sockDrawer, wigglePounce, wheresSqueak // Arcade.swift
    case nameThatSong // NameThatSong.swift
    var id: String { rawValue }
    var title: String {
        switch self {
        case .crumbRain: "Crumb Rain"
        case .echoLanterns: "Echo Lanterns"
        case .rolyHill: "Roly Hill"
        case .starFishing: "Star Fishing"
        case .snackTower: "Snack Tower"
        default: arcadeTitle
        }
    }
    var how: String {
        switch self {
        case .crumbRain: "Catch snacks, dodge soot. Move with the mouse or arrow keys."
        case .echoLanterns: "Repeat the lantern pattern. Click them or press 1 to 4."
        case .rolyHill: "Roll downhill. Click or press space to hop, twice for a double hop."
        case .starFishing: "Hold to lower the line, let go to reel up. Catch stars, not soot eels."
        case .snackTower: "Click or press space to drop each snack. Keep the stack neat."
        default: arcadeHow
        }
    }
}

struct Achievement: Identifiable {
    let id: String, title: String, detail: String, reward: Int
    static let all: [Achievement] = [
        .init(id: "hatch", title: "Hello, small light", detail: "Hatch an egg", reward: 20),
        .init(id: "snack1", title: "First bite", detail: "Feed Glim once", reward: 10),
        .init(id: "snack50", title: "Full pantry", detail: "Serve 50 meals", reward: 80),
        .init(id: "fave", title: "Found the favourite", detail: "Discover the food they love most", reward: 40),
        .init(id: "pet100", title: "Certified squishy", detail: "Pet them 100 times", reward: 50),
        .init(id: "bath", title: "Bubble trouble", detail: "Give 10 baths", reward: 30),
        .init(id: "grow", title: "Growth spurt", detail: "Reach the Flicker stage", reward: 60),
        .init(id: "adult", title: "All lit up", detail: "Raise a Glim to adulthood", reward: 120),
        .init(id: "nova", title: "Once in a blue moon", detail: "Raise a Nova", reward: 500),
        .init(id: "rain", title: "Crumb catcher", detail: "Score 30 in Crumb Rain", reward: 60),
        .init(id: "echo", title: "Perfect recall", detail: "Reach round 8 in Echo Lanterns", reward: 60),
        .init(id: "hill", title: "Rolling thunder", detail: "Score 60 in Roly Hill", reward: 60),
        .init(id: "focus1", title: "Study buddies", detail: "Finish a focus session", reward: 30),
        .init(id: "focus600", title: "Ten quiet hours", detail: "Focus for 600 minutes together", reward: 200),
        .init(id: "nibble", title: "That was a spreadsheet", detail: "Let Glim sniff a file", reward: 20),
        .init(id: "throw", title: "Wheee", detail: "Toss Glim across the desktop", reward: 20),
        .init(id: "window", title: "High places", detail: "Glim climbs onto a window", reward: 25),
        .init(id: "hats", title: "Well dressed", detail: "Own five accessories", reward: 80),
        .init(id: "streak7", title: "Seven sunrises", detail: "Visit seven days in a row", reward: 100),
        .init(id: "green", title: "Green paws", detail: "Pick your first crop", reward: 20),
        .init(id: "farm", title: "Windowsill farmer", detail: "Pick 25 crops", reward: 120),
        .init(id: "chef", title: "It's edible!", detail: "Discover a recipe", reward: 30),
        .init(id: "mush", title: "Bold flavours", detail: "Invent Mystery mush", reward: 10),
        .init(id: "cookbook", title: "The whole cookbook", detail: "Discover every dish", reward: 250),
        .init(id: "trip", title: "Wish you were here", detail: "Finish a trip", reward: 30),
        .init(id: "moon", title: "One small hop", detail: "Visit the Quiet Moon", reward: 100),
        .init(id: "museum", title: "Curator", detail: "Find all 15 souvenirs", reward: 400),
        .init(id: "trick1", title: "Ta-da", detail: "Master a trick", reward: 40),
        .init(id: "tricks", title: "Show-off", detail: "Master every trick", reward: 250),
        .init(id: "wishes", title: "Three for three", detail: "Grant every wish in a day", reward: 40),
        .init(id: "guest", title: "Come on in", detail: "Greet a visitor", reward: 20),
        .init(id: "ball", title: "Rally", detail: "Bump the ball 50 times", reward: 50),
        .init(id: "boom", title: "That's no ball", detail: "Find out what's ticking", reward: 75),
        .init(id: "jokes", title: "None of these are balls", detail: "Meet every odd ball", reward: 200),
        .init(id: "fish", title: "The big one", detail: "Score 40 in Star Fishing", reward: 60),
        .init(id: "tower", title: "Do not sneeze", detail: "Stack 15 in Snack Tower", reward: 60),
        .init(id: "rekindle", title: "Never gave up", detail: "Rekindle a dimmed Glim", reward: 30),
    ] + collecting + arcade + Dream.stickers + photographing + tasting + doodling
}

struct JournalEntry: Codable, Identifiable { var id = UUID(); var date: Date; var text: String }
struct Ancestor: Codable, Identifiable { var id = UUID(); var name: String; var form: Form; var coat: Coat; var hat: Hat?; var days: Int; var worn: [Hat]? = nil
    var outfit: [Hat] { worn ?? hat.map { [$0] } ?? [] } }

// MARK: Saved state

struct Save: Codable {
    var name = "Glim"
    var form = Form.egg
    var coat = Coat.dusk
    var trait = Trait.cheeky
    /// Moods, drifting traits and what he remembers about you. See Personality.swift.
    var heart = Heart()
    /// Everyone he's met and everything he's found, and his room decor. See Collection.swift.
    var book = Book()
    /// What he's dreamt lately. See Dreams.swift.
    var dreams = DreamDiary()
    /// Polaroids he took of things worth remembering. See Photos.swift.
    var photos = Album()
    /// Doodles he drew and left on the desktop. See Doodles.swift.
    var doodles = Sketchbook()
    /// The snacks he likes, the one he can't stand, and what he's cooked with you. See Tastes.swift.
    var tastes = Tastes()
    var favourite = Food.moonberry
    var knowsFavourite = false
    var generation = 1
    var born = Date()
    var lastTick = Date()
    var growth = 0.0
    var warmth = 0.0

    var food = 70.0, joy = 70.0, energy = 85.0, clean = 100.0, health = 100.0, bond = 5.0
    var asleep = false, sick = false, dim = false
    var rekindle = 0.0
    var messes: [Double] = []
    var digest = 0.0

    // How they were raised, which decides the adult form.
    var careSum = 0.0, careTime = 0.0
    var playPoints = 0.0, focusPoints = 0.0

    var coins = 80
    var pantry: [String: Int] = ["moonberry": 5, "toast": 3, "riceball": 2]
    var medicine = 2
    var hats: [Hat] = []
    /// Everything he has on, at most one per slot.
    var worn: [Hat] = []
    /// From when he could only wear one thing. Read once, then moved into `worn`.
    var hat: Hat?
    var rooms: [Room] = [.attic]
    var room = Room.attic
    var shells: [Shell] = [.moss]
    var shell = Shell.moss

    var meals = 0, pets = 0, baths = 0, focusMinutes = 0
    var best: [String: Int] = [:]
    var unlocked: [String: Date] = [:]
    var journal: [JournalEntry] = []
    var album: [Ancestor] = []
    var lastVisit = "", streak = 0

    /// Percent of thrown balls that are bombs.
    var bombChance = 1
    var sound = true, roams = true, chatter = true, climbs = true, customLook = false
    var life = Life()

    /// Reads a save from any earlier version: whatever it lacks takes today's defaults.
    static func read(_ data: Data) -> Save? {
        guard let old = try? JSONSerialization.jsonObject(with: data) as? [String: Any], old["form"] != nil, let blank = try? JSONEncoder().encode(Save()),
              var full = try? JSONSerialization.jsonObject(with: blank) as? [String: Any] else { return nil }
        var life = full["life"] as? [String: Any] ?? [:]
        life.merge(old["life"] as? [String: Any] ?? [:]) { $1 }
        full.merge(old) { $1 }; full["life"] = life
        guard let data = try? JSONSerialization.data(withJSONObject: full) else { return nil }
        guard var s = try? JSONDecoder().decode(Save.self, from: data) else { return nil }
        if let h = s.hat { if s.worn.isEmpty { s.worn = [h] }; s.hat = nil }
        return s
    }
}

enum PetEvent {
    case ate(Food, loved: Bool), refused, petted, washed, healed, hatched, evolved(Form), woke, slept, rekindled, unlocked(Achievement), nibbled(String), played
    case trick(Trick, nailed: Bool), departed(Place), returned(Find?), wishReady(Wish), knock(Visitor)
}

// MARK: Simulation

@MainActor final class PetStore: ObservableObject {
    /// Changing this redraws the lantern, except while time is ticking by, which only does when there's something new to see.
    var s: Save { willSet { if !ticking { objectWillChange.send() } } didSet { dirty = true } }
    private var ticking = false, news = false, quietTicks = 0
    /// What the lantern shows that time can change, as finely as it shows it.
    private var look: [Int] {
        let o = [s.food, s.joy, s.energy, s.clean, s.health, s.warmth, s.rekindle, s.bond].map { Int($0) }
        return o + [s.coins, s.messes.count, s.unlocked.count, s.asleep ? 1 : 0, s.sick ? 1 : 0, s.dim ? 1 : 0, s.life.visitor == nil ? 0 : 1, away ? 1 : 0]
    }
    @Published var custom: PixelCanvas?
    @Published var focusEnd: Date?
    @Published var focusLength = 0
    var listeners: [(PetEvent) -> Void] = []
    var now: () -> Date = Date.init
    private var dirty = false
    let folder: URL
    private var file: URL { folder.appendingPathComponent("glim.json") }
    /// The last few days' saves, one a day, in case today's goes wrong.
    private var copies: URL { folder.appendingPathComponent("backups") }
    private static let keep = 7
    /// How reading the save went, when it didn't go well. `restored` came from a backup of that day, `lost` had to start over,
    /// and `stuck` couldn't even be set aside, so nothing is written over it until Glim is opened again.
    enum Trouble: Equatable { case restored(String), lost, stuck }
    private(set) var trouble: Trouble?
    private var backedUp = ""
    var customFile: URL { folder.appendingPathComponent("custom-look.png") }

    init(folder: URL? = nil) {
        let base = folder ?? ProcessInfo.processInfo.environment["GLIM_HOME"].map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Glim")
        self.folder = base
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        let path = base.appendingPathComponent("glim.json")
        if FileManager.default.fileExists(atPath: path.path) {
            if let data = try? Data(contentsOf: path), let loaded = Save.read(data) { s = loaded; keepCopy() } else {
                // Never overwrite a save we could not read.
                let aside = base.appendingPathComponent("glim-unreadable-\(Int(Date().timeIntervalSince1970)).json")
                let safe = (try? FileManager.default.copyItem(at: path, to: aside)) != nil
                if let (day, kept) = PetStore.newestCopy(base.appendingPathComponent("backups")) { s = kept; trouble = .restored(day); note("Woke up from a copy of \(day).") }
                else { s = PetStore.freshEgg(); trouble = .lost; note("A new egg arrived.") }
                if !safe { trouble = .stuck }
                backedUp = PetStore.stamp(now()) // what's on disk isn't worth a copy
            }
        } else { s = PetStore.freshEgg(); note("A warm, speckled egg turned up on the windowsill.") }
        if s.customLook { custom = CustomLook.load(customFile) }
    }

    static func freshEgg() -> Save {
        var n = Save()
        n.coat = Double.random(in: 0...1) < 0.06 ? .aurora : [.dusk, .fern, .petal, .tide, .soot].randomElement()!
        n.trait = Trait.allCases.randomElement()!
        n.favourite = Food.basics.randomElement()!
        return n
    }

    func save() {
        guard dirty, trouble != .stuck else { return }
        keepCopy()
        do { try JSONEncoder().encode(s).write(to: file, options: .atomic); dirty = false } catch { NSLog("Glim: couldn't save: \(error)") }
    }

    /// Once a day, before the save is written over: copies it as it stands, byte for byte, and lets go of the oldest.
    private func keepCopy() {
        let today = PetStore.stamp(now()), fm = FileManager.default, to = copies.appendingPathComponent("glim-\(today).json")
        guard backedUp != today, fm.fileExists(atPath: file.path) else { return }
        backedUp = today
        guard !fm.fileExists(atPath: to.path) else { return }
        do { try fm.createDirectory(at: copies, withIntermediateDirectories: true); try fm.copyItem(at: file, to: to) } catch { NSLog("Glim: couldn't back up the save: \(error)"); return }
        for old in PetStore.copyNames(copies).dropFirst(PetStore.keep) { try? fm.removeItem(at: copies.appendingPathComponent(old)) }
    }
    /// Newest first.
    private static func copyNames(_ dir: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []).filter { $0.hasPrefix("glim-") && $0.hasSuffix(".json") }.sorted(by: >)
    }
    private static func newestCopy(_ dir: URL) -> (String, Save)? {
        for n in copyNames(dir) { if let d = try? Data(contentsOf: dir.appendingPathComponent(n)), let s = Save.read(d) { return (String(n.dropFirst(5).dropLast(5)), s) } }
        return nil
    }

    func emit(_ e: PetEvent) { news = true; felt(e); collected(e); snapped(e); listeners.forEach { $0(e) } }

    func note(_ text: String) {
        news = true
        Diary.add(text)
        s.journal.insert(JournalEntry(date: now(), text: text), at: 0)
        if s.journal.count > 120 { s.journal.removeLast(s.journal.count - 120) }
    }

    func unlock(_ id: String) {
        guard s.unlocked[id] == nil, let a = Achievement.all.first(where: { $0.id == id }) else { return }
        s.unlocked[id] = now(); s.coins += a.reward
        note("Earned \u{201C}\(a.title)\u{201D}.")
        emit(.unlocked(a))
    }

    var mood: Mood {
        if s.dim { return .dim }
        if s.asleep { return .asleep }
        if s.sick { return .sick }
        if s.food < 28 { return .hungry }
        if s.energy < 20 { return .tired }
        if s.clean < 28 || s.messes.count >= 2 { return .grubby }
        if s.joy < 30 { return s.bond > 40 ? .lonely : .bored }
        return min(s.food, s.joy, s.energy, s.clean) > 62 ? .radiant : .content
    }

    /// Share of the way to the next stage, nil for adults.
    var stageProgress: Double? {
        switch s.form {
        case .egg: s.warmth / 100
        case .spark: s.growth / 60
        case .wick: (s.growth - 60) / 600
        case .flicker: (s.growth - 660) / 1800
        default: nil
        }
    }
    var ageDays: Int { max(0, Int(now().timeIntervalSince(s.born) / 86400)) }

    /// Advances the world to now. Long gaps are gentler than time spent together.
    func tick() {
        let before = look; ticking = true; news = false
        defer {
            ticking = false; quietTicks += 1
            if news || look != before || quietTicks >= 5 { quietTicks = 0; objectWillChange.send() } // every few seconds regardless, for the slow things
        }
        let t = now()
        let gap = t.timeIntervalSince(s.lastTick)
        guard gap > 0 else { s.lastTick = t; return }
        s.lastTick = t
        let away = gap > 300
        var left = min(gap, 86400 * 4)
        while left > 0 {
            let step = min(left, 300)
            advance(step / 3600, away: away)
            left -= step
        }
        live(min(gap, 86400 * 4) / 60); drift(min(gap, 86400 * 4) / 60)
        if !self.away { grow() }
    }

    private func advance(_ h: Double, away: Bool) {
        if s.form == .egg { s.warmth = min(100, s.warmth + h * 3600 / 60 * 100); return }
        guard !s.dim else { return }
        if self.away {
            // Travelling light: a little hungrier and sleepier, never in trouble.
            s.food = max(min(s.food, 25), s.food - 3 * h); s.energy = max(min(s.energy, 25), s.energy - 3 * h); s.growth += h * 60
            s.careSum += (s.food + s.joy + s.energy + s.clean) / 4 * h; s.careTime += h
            return
        }
        let rate = away ? 0.5 : 1, floor = away ? 12.0 : 0
        func drop(_ v: inout Double, _ perHour: Double) {
            let n = v - perHour * h * rate
            v = min(100, v > floor ? max(floor, n) : v)
        }
        let sleepy = s.asleep
        drop(&s.food, sleepy ? 4 : s.nature == .gluttonous ? 11 : 9)
        drop(&s.joy, sleepy ? 1.5 : 7)
        drop(&s.clean, (sleepy ? 2 : 5) + Double(s.messes.count) * 3)
        if sleepy { s.energy = min(100, s.energy + 300 * h) /* empty to full in 20 minutes */ } else { drop(&s.energy, 6) }

        if !sleepy, s.digest > 0 {
            s.digest -= h * 30
            if s.digest <= 0 { if s.messes.count < 4 { s.messes.append(Double.random(in: 0.1...0.9)) } }
        }
        let low = min(s.food, s.clean, s.joy)
        if s.sick { drop(&s.health, 5) } else if low < 10 { drop(&s.health, 6) } else { s.health = min(100, s.health + 5 * h) }
        if !s.sick, s.messes.count >= 3 || s.clean < 12, Double.random(in: 0...1) < 0.25 * h { s.sick = true; note("\(s.name) caught a sniffle.") }
        if s.health <= 0 { s.dim = true; s.asleep = false; s.rekindle = 0; note("\(s.name)\u{2019}s light went dim.") }

        s.growth += h * 60
        s.careSum += (s.food + s.joy + s.energy + s.clean) / 4 * h; s.careTime += h
        if s.asleep, s.energy >= 99, (7..<22).contains(Calendar.current.component(.hour, from: now())) { wake() }
        if !s.asleep, s.energy < 8 { sleep() }
    }

    var care: Double { s.careTime > 0 ? s.careSum / s.careTime : 70 }

    private func grow() {
        switch s.form {
        case .egg where s.warmth >= 100:
            s.form = .spark; s.born = now(); s.growth = 0
            note("\(s.name) hatched! A \(s.coat.title.lowercased()) coat and a very loud squeak.")
            emit(.hatched); unlock("hatch")
        case .spark where s.growth >= 60: evolve(.wick)
        case .wick where s.growth >= 660: evolve(.flicker); unlock("grow")
        case .flicker where s.growth >= 2460:
            let f = adultForm()
            evolve(f); unlock("adult"); if f == .nova { unlock("nova") }
        default: break
        }
    }

    func adultForm() -> Form {
        if care >= 88, s.bond >= 60, s.playPoints >= 30, s.focusPoints >= 50 { return .nova }
        if care < 45 { return .gloam }
        if s.focusPoints >= 75, s.focusPoints >= s.playPoints { return .moonmoth }
        if s.playPoints >= 60 { return .ember }
        return .beacon
    }

    private func evolve(_ f: Form) {
        s.form = f; s.joy = min(100, s.joy + 20)
        note("\(s.name) grew into a \(f.title)! \(f.blurb)")
        emit(.evolved(f))
    }

    // MARK: Care

    func feed(_ f: Food) {
        guard s.form != .egg, !s.dim, !away, (s.pantry[f.rawValue] ?? 0) > 0 else { return }
        if s.asleep { wake() }
        if s.food > 94 { emit(.refused); return }
        s.pantry[f.rawValue]! -= 1
        let loved = f == s.favourite, e = f.effect, o = opinion(f)
        s.food = min(100, s.food + e.0); s.joy = max(0, min(100, s.joy + e.1 + (loved ? 15 : 0) + o.joy))
        s.energy = max(0, min(100, s.energy + e.2)); s.health = max(1, min(100, s.health + e.3))
        s.bond = min(100, s.bond + (loved ? 2 : 0.7)); s.growth += 4; s.meals += 1
        s.digest = max(s.digest, 0) + 20
        emit(.ate(f, loved: loved)); bump("meal")
        unlock("snack1"); if s.meals >= 50 { unlock("snack50") }
        if loved, !s.knowsFavourite { s.knowsFavourite = true; note("\(s.name)\u{2019}s favourite food is \(f.title.lowercased()).") ; unlock("fave") }
        tasted(f, o)
    }

    func pet() {
        guard !away else { return }
        if s.form == .egg { s.warmth = min(100, s.warmth + 5); emit(.petted); grow(); return }
        if s.dim {
            s.rekindle += 7; emit(.petted)
            if s.rekindle >= 100 {
                s.dim = false; s.sick = false; s.health = 45; s.food = max(s.food, 45); s.joy = 55; s.clean = max(50, s.clean); s.energy = 60
                note("\(s.name)\u{2019}s light came back."); emit(.rekindled); unlock("rekindle")
            }
            return
        }
        s.joy = min(100, s.joy + 1.2); s.bond = min(100, s.bond + 0.15); s.pets += 1
        emit(.petted); bump("pet"); if s.pets >= 100 { unlock("pet100") }
    }

    func wash() {
        guard s.form != .egg, !s.dim, !away else { return }
        if s.asleep { wake() }
        s.clean = 100; s.messes = []; s.baths += 1; s.growth += 3; s.joy = min(100, s.joy + 3)
        emit(.washed); bump("bath"); if s.baths >= 10 { unlock("bath") }
    }

    func heal() {
        guard s.sick, s.medicine > 0, !s.dim, !away else { return }
        s.medicine -= 1; s.sick = false; s.health = min(100, s.health + 30); s.bond = min(100, s.bond + 2); emit(.healed)
    }

    func sleep() { guard s.form != .egg, !s.asleep, !s.dim, !away else { return }; s.asleep = true; emit(.slept) }
    func wake() { guard s.asleep else { return }; s.asleep = false; emit(.woke) }

    func finished(_ g: GameKind, score: Int) -> Int {
        let pay: Int = switch g { case .crumbRain: score; case .echoLanterns: score * 5; case .rolyHill: score / 2; case .starFishing: score * 2 / 3; case .snackTower: score * 2; default: g.arcadePay(score) }
        s.coins += pay
        guard s.form != .egg, !s.dim else { return pay }
        s.joy = min(100, s.joy + 14); s.energy = max(0, s.energy - 5); s.food = max(0, s.food - 2)
        bump("game"); s.playPoints += 6; s.growth += 8; s.bond = min(100, s.bond + 1)
        if score > (s.best[g.rawValue] ?? 0) { s.best[g.rawValue] = score; if score > 0 { note("New best in \(g.title): \(score).") } }
        if g == .crumbRain, score >= 30 { unlock("rain") }
        if g == .echoLanterns, score >= 8 { unlock("echo") }
        if g == .rolyHill, score >= 60 { unlock("hill") }
        if g == .starFishing, score >= 40 { unlock("fish") }
        if g == .snackTower, score >= 15 { unlock("tower") }
        arcadeDone(g, score: score)
        emit(.played); return pay
    }

    func nibble(_ ext: String) {
        guard s.form != .egg, !s.dim, !away else { return }
        if s.asleep { wake() }
        s.joy = min(100, s.joy + 4); s.food = min(100, s.food + 2); emit(.nibbled(ext)); unlock("nibble")
    }

    // MARK: Shop

    func buy(_ price: Int) -> Bool { guard s.coins >= price else { return false }; s.coins -= price; return true }
    func buyFood(_ f: Food) -> Bool { guard buy(f.price) else { return false }; s.pantry[f.rawValue, default: 0] += 1; return true }
    func buyMedicine() -> Bool { guard buy(25) else { return false }; s.medicine += 1; return true }
    func pick(_ h: Hat) -> Bool {
        if s.hats.contains(h) { if s.worn.contains(h) { s.worn.removeAll { $0 == h } } else { wear(h) }; return true }
        guard buy(h.price) else { return false }
        s.hats.append(h); wear(h); if s.hats.count >= 5 { unlock("hats") }; return true
    }
    /// Puts it on, taking off whatever was already in that place.
    private func wear(_ h: Hat) { s.worn.removeAll { $0.slot == h.slot }; s.worn.append(h) }
    /// What's already in the place this would go, if it's something else.
    func clash(_ h: Hat) -> Hat? { s.worn.first { $0.slot == h.slot && $0 != h } }
    func undress() { s.worn = [] }
    func pick(_ r: Room) -> Bool {
        if !s.rooms.contains(r) { guard buy(r.price) else { return false }; s.rooms.append(r) }
        s.room = r; return true
    }
    func pick(_ c: Shell) -> Bool {
        if !s.shells.contains(c) { guard buy(c.price) else { return false }; s.shells.append(c) }
        s.shell = c; return true
    }

    // MARK: Focus, visits, generations

    func startFocus(_ minutes: Int) { guard !away else { return }; wake(); focusLength = minutes; focusEnd = now().addingTimeInterval(Double(minutes) * 60) }
    func stopFocus() { focusEnd = nil }
    /// True once, at the moment a session finishes.
    func checkFocus() -> Bool {
        guard let end = focusEnd, now() >= end else { return false }
        focusEnd = nil
        s.coins += focusLength; s.focusMinutes += focusLength; s.focusPoints += Double(focusLength); s.growth += Double(focusLength) * 0.5
        s.joy = min(100, s.joy + 8); s.bond = min(100, s.bond + 2)
        note("Focused together for \(focusLength) minutes.")
        unlock("focus1"); bump("focus"); if s.focusMinutes >= 600 { unlock("focus600") }
        return true
    }

    /// Coins for the first visit of the day, or nil if already claimed.
    func dailyGift() -> Int? {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        let today = f.string(from: now()), tomorrow = f.string(from: Calendar.current.date(byAdding: .day, value: 1, to: now())!)
        // A day ahead is a flight west or a nudged clock: already claimed. Further off, the clock was wrong back then.
        guard s.lastVisit != today, s.lastVisit != tomorrow else { return nil }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: now())!
        s.streak = s.lastVisit == f.string(from: yesterday) ? s.streak + 1 : 1
        s.lastVisit = today
        let gift = 20 + min(s.streak, 10) * 5
        s.coins += gift; if s.streak >= 7 { unlock("streak7") }
        return gift
    }

    /// A grown Glim sets off travelling and leaves an egg behind. Belongings stay.
    func newGeneration() {
        guard s.form.isAdult, !away else { return }
        s.album.insert(Ancestor(name: s.name, form: s.form, coat: s.coat, hat: s.worn.first, days: ageDays, worn: s.worn), at: 0)
        let old = s
        var n = PetStore.freshEgg()
        n.generation = old.generation + 1; n.coins = old.coins; n.pantry = old.pantry; n.medicine = old.medicine
        n.hats = old.hats; n.rooms = old.rooms; n.room = old.room; n.shells = old.shells; n.shell = old.shell
        n.meals = old.meals; n.pets = old.pets; n.baths = old.baths; n.focusMinutes = old.focusMinutes
        n.best = old.best; n.unlocked = old.unlocked; n.journal = old.journal; n.album = old.album; n.book = old.book; n.photos = old.photos
        n.lastVisit = old.lastVisit; n.streak = old.streak
        n.sound = old.sound; n.roams = old.roams; n.chatter = old.chatter; n.climbs = old.climbs; n.customLook = old.customLook
        n.life = old.life; n.life.skill = [:]; n.life.visitor = nil
        n.lastTick = now()
        s = n
        note("\(old.name) set off to light up somewhere new, and left an egg for you.")
    }

    func setCustomLook(from url: URL) -> Bool {
        guard let art = CustomLook.load(url), let img = art.image(), CustomLook.write(img, to: customFile) else { return false }
        custom = art; s.customLook = true; return true
    }
    func clearCustomLook() { custom = nil; s.customLook = false }
}

/// Turns a picture the user picks into something the pixel engine can draw.
enum CustomLook {
    static func load(_ url: URL) -> PixelCanvas? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil), let img = CGImageSourceCreateImageAtIndex(src, 0, nil) else { return nil }
        let k = min(1, 46 / Double(max(img.width, img.height)))
        let w = max(1, Int(Double(img.width) * k)), h = max(1, Int(Double(img.height) * k))
        let c = PixelCanvas(w, h)
        var raw = [UInt8](repeating: 0, count: w * h * 4)
        let ok = raw.withUnsafeMutableBytes { buf -> Bool in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.interpolationQuality = k < 1 ? .medium : .none
            ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h)); return true
        }
        guard ok else { return nil }
        for i in 0..<(w * h) {
            let a = UInt32(raw[i * 4 + 3]); guard a > 100 else { continue }
            func ch(_ o: Int) -> UInt32 { min(255, UInt32(raw[i * 4 + o]) * 255 / a) }
            c.px[i] = 0xFF00_0000 | ch(0) << 16 | ch(1) << 8 | ch(2)
        }
        return c
    }
    static func write(_ img: CGImage, to url: URL) -> Bool {
        guard let d = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else { return false }
        CGImageDestinationAddImage(d, img, nil); return CGImageDestinationFinalize(d)
    }
}
