import Foundation

/// Names, pay, achievements and ticket art for the arcade games in Arcade.swift and NameThatSong.swift. Foundation only, so the rule tests can see it.

extension GameKind {
    static let arcade: [GameKind] = [.boopPatrol, .mrrpMelody, .sockDrawer, .wigglePounce, .wheresSqueak, .nameThatSong]
    var arcadeTitle: String {
        switch self { case .boopPatrol: "Boop Patrol"; case .mrrpMelody: "Mrrp Melody"; case .sockDrawer: "Sock Drawer"; case .wigglePounce: "Wiggle Pounce"; case .wheresSqueak: "Where's Squeak?"; case .nameThatSong: "Name That Song"; default: "" }
    }
    var arcadeHow: String {
        switch self {
        case .boopPatrol: "Boop the dust bunnies as they pop up. Click them or press 1 to 4. Don't wake the napping snail!"
        case .mrrpMelody: "Press space or click when a note reaches the ring. Glim sings along."
        case .sockDrawer: "Find the matching socks. Click two, or use the arrow keys and space."
        case .wigglePounce: "Hold to wiggle, let go to pounce. Land right on the moth."
        case .wheresSqueak: "Watch the cup with Squeak under it, then pick it. Click a cup or press 1 to 3."
        case .nameThatSong: "Glim gives clues about a song he's heard you play. Pick it: click or press 1 to 3. Space for the next clue."
        default: ""
        }
    }
    /// Coins for a finished run, roughly in line with the first five games.
    func arcadePay(_ score: Int) -> Int {
        switch self { case .boopPatrol: score / 2; case .mrrpMelody: score / 6; case .sockDrawer: score * 2; case .wigglePounce: score * 3; case .wheresSqueak: score * 4; case .nameThatSong: score * 2; default: 0 }
    }
    /// The score that earns this game's sticker-book achievement.
    var arcadeGoal: (id: String, score: Int)? {
        switch self { case .boopPatrol: ("boop", 60); case .mrrpMelody: ("melody", 150); case .sockDrawer: ("socks", 25); case .wigglePounce: ("pounce", 12); case .wheresSqueak: ("squeak", 10); case .nameThatSong: ("namesong", 18); default: nil }
    }
}

extension Achievement {
    static let arcade: [Achievement] = [
        .init(id: "boop", title: "Professional booper", detail: "Score 60 in Boop Patrol", reward: 60),
        .init(id: "melody", title: "Purrfect pitch", detail: "Score 150 in Mrrp Melody", reward: 60),
        .init(id: "socks", title: "Not a single odd sock", detail: "Score 25 in Sock Drawer", reward: 60),
        .init(id: "pounce", title: "Wiggle wiggle POUNCE", detail: "Catch 12 moths in Wiggle Pounce", reward: 60),
        .init(id: "squeak", title: "Eyes on Squeak", detail: "Reach round 10 in Where's Squeak?", reward: 60),
        .init(id: "namesong", title: "Knew it from the clues", detail: "Score 18 in Name That Song", reward: 60),
        .init(id: "arcade", title: "Arcade regular", detail: "Score in every game", reward: 150),
    ]
}

extension PetStore {
    /// Achievements for the new games, checked after the best score is saved.
    func arcadeDone(_ g: GameKind, score: Int) {
        if let goal = g.arcadeGoal, score >= goal.score { unlock(goal.id) }
        if GameKind.allCases.allSatisfy({ (s.best[$0.rawValue] ?? 0) > 0 }) { unlock("arcade") }
    }
}

/// A toe-bean paw, for boops and pounces. Pads are pink, the rest is his own coat.
func pawPrint(_ c: PixelCanvas, _ x: Double, _ y: Double, _ coat: Coat, size r: Double = 6) {
    c.ellipse(x, y, r + 1, r, coat.outline); c.ellipse(x, y, r, r - 1, coat.ramp.mid); c.ellipse(x, y + 1, r * 0.45, r * 0.4, 0xF2A3B8)
    for k in [-1.0, 0, 1] { c.ellipse(x + k * r * 0.55, y - r * 0.55 - (k == 0 ? 1 : 0), r * 0.22, r * 0.22, 0xF2A3B8) }
}

// MARK: Tickets

enum ArcadeArt {
    static func ticket(_ g: GameKind, _ c: PixelCanvas) {
        switch g {
        case .boopPatrol:
            SceneArt.sky(c, 0, 0, 44, 34, hour: 14, weather: .clear, t: 1); c.rect(0, 24, 44, 10, 0x5F9E5A)
            c.ellipse(22, 17, 7, 6, Ink.dark); c.ellipse(22, 17, 6, 5, 0x9C9FB6); c.ellipse(19, 10, 1.5, 3.5, 0x9C9FB6); c.ellipse(25, 10, 1.5, 3.5, 0x9C9FB6); c.set(20, 16, Ink.dark); c.set(24, 16, Ink.dark)
            c.poly([(12, 24), (32, 24), (29, 33), (15, 33)], 0xC0663F); c.rect(11, 22, 22, 3, 0xE08A5C); pawPrint(c, 35, 9, .dusk, size: 4)
        case .mrrpMelody:
            SceneArt.sky(c, 0, 0, 44, 34, hour: 20.8, weather: .clear, t: 1); for k in 0..<4 { c.rect(0, 8 + k * 6, 44, 1, 0xD8D2F5, 0.4) }
            for (x, y, col) in [(10.0, 20.0, RGB(0xFF7A6B)), (22, 14, 0xFFD257), (34, 8, 0x6FDDB8)] { c.ellipse(x, y, 4, 3.5, Ink.dark); c.ellipse(x, y, 3, 2.5, col); c.set(Int(x) - 2, Int(y) - 4, col); c.set(Int(x), Int(y) - 5, col); c.set(Int(x) + 2, Int(y) - 4, col) }
            c.rect(0, 29, 44, 5, 0x4A2E3A)
        case .sockDrawer:
            c.rect(0, 0, 44, 34, Ink.wood); c.rect(2, 2, 40, 30, 0x6B4A33)
            for (x, col) in [(8, RGB(0xFF7A6B)), (25, 0xFF7A6B)] { c.rect(x + 2, 6, 6, 13, Ink.dark); c.rect(x + 3, 7, 4, 12, col); c.ellipse(Double(x) + 7, 21, 6, 4, Ink.dark); c.ellipse(Double(x) + 7, 21, 5, 3, col); c.rect(x + 3, 7, 4, 2, 0xFFFFFF); c.rect(x + 3, 12, 4, 1, 0xFFFFFF) }
        case .wigglePounce:
            SceneArt.sky(c, 0, 0, 44, 34, hour: 18.6, weather: .clear, t: 1); c.rect(0, 27, 44, 7, 0x5F9E5A)
            c.line(6, 26, 20, 10, 0xFFFFFF, 0.5); c.line(20, 10, 30, 18, 0xFFFFFF, 0.5)
            for s in [-1.0, 1] { c.ellipse(32 + s * 4, 16, 3.5, 3, 0xF1E7FF) }; c.ellipse(32, 17, 2, 2.5, 0xFFF4E0); pawPrint(c, 9, 24, .dusk, size: 4)
        case .wheresSqueak:
            c.rect(0, 0, 44, 34, 0x2F3A5C); c.rect(0, 22, 44, 12, 0xA8754F)
            for (i, col) in [RGB(0xF2A3B8), 0x8FD3FF, 0xFFD257].enumerated() { let x = 8.0 + Double(i) * 14, b = i == 1 ? 18.0 : 28; c.poly([(x - 6, b), (x + 6, b), (x + 4, b - 10), (x - 4, b - 10)], col) }
            c.ellipse(22, 27, 4, 3, 0xB8BCD0); c.ellipse(19, 24, 1.8, 1.8, 0xF2A3B8); c.set(20, 27, Ink.dark)
        case .nameThatSong: // a record with a question mark on the label
            c.rect(0, 0, 44, 34, 0x2A2440); for i in 0..<4 { c.rect(i * 12, 0, 6, 34, 0x302A4A) }
            c.ellipse(22, 17, 14, 14, Ink.dark); c.ellipse(22, 17, 13, 13, 0x1B1726)
            for r in [10.5, 8.0] { c.ellipse(22, 17, r, r, 0x2E2840); c.ellipse(22, 17, r - 0.8, r - 0.8, 0x1B1726) }
            c.ellipse(22, 17, 5.5, 5.5, 0xC9A2E8); c.text("?", 20, 14, Ink.dark); c.line(12, 9, 16, 6, 0xFFFFFF, 0.35)
        default: break
        }
    }
}
