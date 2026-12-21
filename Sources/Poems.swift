import Foundation

/// Little haiku he writes about a song he's just heard start. Hand-written, three lines each, in his own dry voice: no
/// ":3", and nothing he couldn't have heard. Jane Remover and brakence get their own pools, and a few tracks get
/// poems of their own. Foundation only, so the rule checks can run it. Called from tests.swift and poem_tests.swift.
struct PoemBook: Codable, Equatable {
    struct Poem: Codable, Equatable { var song: String, artist: String, text: String, at: Double }
    var poems: [Poem] = []
    /// When he last wrote one out loud, so he doesn't go on about it.
    var lastAt = 0.0

    static let key = "poemBook", most = 40, gap = 25.0 * 60, chance = 0.15
    /// Tests set this to false so nothing lands in real preferences.
    nonisolated(unsafe) static var keep = true
    static func load(_ ud: UserDefaults = .standard) -> PoemBook { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(PoemBook.self, from: $0) } ?? PoemBook() }
    func save(_ ud: UserDefaults = .standard) { if Self.keep, let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }

    /// Now and then, as a new song starts: a poem about it, if the dice and the gap since the last one allow.
    /// `roll` is a chance from 0 to 1. Written down in the book when it's made.
    mutating func maybe(name: String, artist: String, now: Double = Date().timeIntervalSince1970, roll: () -> Double = { Double.random(in: 0..<1) }) -> Poem? {
        guard !name.isEmpty, now - lastAt >= Self.gap, roll() < Self.chance else { return nil }
        return write(name: name, artist: artist, now: now)
    }
    /// A poem about this song, written down. Asked for from the menu, so it skips the chance and the gap.
    @discardableResult mutating func write(name: String, artist: String, now: Double = Date().timeIntervalSince1970) -> Poem {
        let said = Set(poems.map(\.text))
        let text = Poems.choose(name: name, artist: artist, avoid: said)
        let p = Poem(song: name, artist: artist, text: text, at: now)
        poems.append(p); if poems.count > Self.most { poems.removeFirst(poems.count - Self.most) }
        lastAt = now
        return p
    }
}

enum Poems {
    /// A poem about this song: one of the track's own if we have one, else the artist's pool, else the general one.
    /// Poems he's already written for you are left out while there are others to choose from.
    static func choose(name: String, artist: String, avoid: Set<String> = []) -> String {
        let track = SongTalk.plain(name)
        // Whole words only, so "body" doesn't turn "Somebody's Sad Song" into a track of its own.
        let spaced = " " + track.replacingOccurrences(of: "[^a-z0-9' ]", with: " ", options: .regularExpression) + " "
        let own = tracks.first { !$0.key.isEmpty && spaced.contains(" " + $0.key + " ") }?.poems
        let fan = SongTalk.fan(artist)
        let pool: [String]
        if let own { pool = own }
        else if fan == .jane, Double.random(in: 0..<1) < 0.5 { pool = jane }
        else if fan == .brakence, Double.random(in: 0..<1) < 0.5 { pool = brakence }
        else { pool = generic }
        let fresh = pool.filter { !avoid.contains($0) }
        return (fresh.isEmpty ? pool : fresh).randomElement() ?? generic[0]
    }

    /// The first line, for lists in the menu.
    static func title(_ text: String) -> String { text.components(separatedBy: "\n").first ?? text }

    /// Every poem he can write, so the rule checks can look at all of them.
    static var everything: [String] { generic + jane + brakence + tracks.flatMap(\.poems) }

    static let generic: [String] = [
        "Your speakers hum low.\nThe bass comes up through my feet.\nI sway. That's that, then.",
        "Four minutes, one song.\nI counted the drum hits, then\nLost count. Still counting.",
        "The lantern flickers\nalong with the bassline.\nIs that a candle?",
        "Quiet between songs.\nI hold my breath for the next.\nBreathing again. Fine.",
        "Through the window, loud.\nA tune I already know.\nI'm dancing anyway.",
        "Ten coins on the desk.\nThirty seconds of the song.\nWorth it. Honestly.",
        "So what's this one, then?\nSeven seconds in and I\nAlready want more.",
        "My tail finds the beat.\nThen my ears, then all of me.\nTraitors, every part.",
        "Loud drop, I jumped high.\nNearly through the ceiling.\nWorth it, every time.",
        "Late night, low volume.\nEven the moon is listening.\nRude to interrupt.",
        "My paws on the desk\nkeep time. The desk keeps time too.\nEveryone's in time.",
        "Sunday, grey window.\nSong on, rain runs down the glass.\nFine. I'm staying, then.",
        "Turned down, then turned up.\nYou're testing me, aren't you?\nFine. Louder, then. Yes.",
        "Bopping. Just bopping.\nNobody asked for my views.\nStill, I have views. Strong.",
        "One more song, please.\nI'll sleep when this one's done.\nLantern, dim your glow.",
        "Headphones on? Yes, yes.\nI can hear every thread.\nMine. They are mine now.",
        "Windows open, cold.\nA song drifts out to the street.\nHello, street. Hello.",
        "Dust in the lamp light.\nThe song turns each speck to gold.\nGold. Pretty. Dust. Yes.",
        "The chicken is there\nin the corner, nodding. Yes.\nShe agrees with me.",
        "The snail heard it too.\nSlow, but he was moved, I think.\nSnail approved. Good.",
        "I'd sing if I could.\nI hum, and that's close enough.\nClose enough. Fine. Yes.",
        "Ankles tapping. Toes.\nA little bounce, lots of it.\nAh, that's the good bit.",
        "Two songs, back to back.\nI've lost track of how I feel,\nbut my feet still know.",
        "Gone for a moment.\nThe bass stops. I hear my heart.\nAh, there it is. Hi.",
        "Hard to pick a song.\nEvery one's my favourite\nuntil the next one.",
        "Blue light on the wall.\nA song, a cup, one warm paw.\nNothing else. Good, yes.",
        "Dance on the desk, ha.\nNo one saw, or so I think.\nThe mug knows. Mug knows.",
        "Count the beats with me:\none two three four, one two three, four.\nLost it. Count again.",
        "Autumn in my head.\nThe leaves are all for the song.\nCrunch-crunch, that's a beat.",
        "I hum the whole thing.\nEven the bits I don't know.\nThose are the best bits.",
    ]

    static let jane: [String] = [
        "Glitch on the first beat.\nThe whole room splits in two.\nI'm standing. Mostly.",
        "Shaabang! Hat, gone.\nI went down, then down again.\nCounting the drops now.",
        "Static, then a chime.\nThe glitch goes right through me.\nAgain. Please. Again.",
        "Quiet bit. Then BANG.\nThe whole desk shakes with the bass.\nMy lantern shakes too.",
        "Ghost sounds in my ears.\nI hear them a dozen times.\nStill can't find the ghost.",
        "Hopping on one foot.\nI'm a bit of a mess now.\nKind of a good mess.",
        "Gone, then back, bold move.\nThe beat wobbles, then it's back.\nLantern. I'm fine. Fine.",
        "Four in the morning.\nHold still, the drums are racing.\nRacing too, sort of.",
        "Sharp snare, soft pillow.\nI fall in, then out, then in.\nGood. I'll stay in there.",
        "Breaks in the middle.\nSomething wrong, and yet it's right.\nNot sure. Still nodding.",
    ]

    static let brakence: [String] = [
        "Soft guitar, then rain.\nThe window goes all misty.\nI draw a little heart.",
        "Quiet and a bit sad.\nI sit with it on purpose.\nDon't tell anyone.",
        "Somebody's sad song.\nI'm not sad, but I hum it.\nMaybe a bit, yes.",
        "Rain on the window.\nA long note, then nothing at all.\nI'm holding the lamp.",
        "Tiny, slow, and warm,\nlike a cup I'd have if I had\nhands. Lovely, though.",
        "Sit by my light, then.\nWe'll listen to the whole thing.\nYou're allowed a cry.",
        "Strings like a cold morning.\nI bundle up in my scarf.\nIt's a scarf sort of song.",
        "Slow chords on the desk.\nI sway like a candle flame.\nStill, I'm not crying.",
    ]

    /// Poems about particular tracks, keyed by part of the title (lower case, as SongTalk.plain makes them).
    static let tracks: [(key: String, poems: [String])] = [
        ("flash in the pan", ["A flash in the pan, he says.\nThree songs of sparks now, though.\nI'm not complaining."]),
        ("census designated", ["Counted by the census.\nSmall, specific, very loud.\nHello. I'm counted."]),
        ("venus fly trap", ["A venus fly trap, yes.\nSweet, a bit dangerous, very green.\nI keep my paws back."]),
        ("psychoboost", ["Psychoboost, it says.\nA boost for the brain, I hope.\nMy brain says thanks."]),
        ("turn up or die", ["Turn up, or die. Fair.\nI turned up. I did not die.\nLantern still bright. Good."]),
        ("fadeoutz", ["The song fades out. I wait\nfor the next one to start up.\nFade out, then, goodbye."]),
        ("kodak moment", ["A kodak moment, sure.\nI strike the pose for the camera.\nClick. Got the good one."]),
        ("revengeseekerz", ["Seeking, not revenge.\nJust seeking the next big drop.\nVery calm. Calm, I am."]),
        ("crystallized", ["Crystallised, I'd say.\nClear, cold, and a bit shiny.\nMy ears are glowing."]),
        ("contingency song", ["A song for just in case.\nIn case of what? Bopping.\nContingency: dance."]),
        ("hypochondriac", ["I checked my pulse twice.\nThen a third time, for the song.\nIt's fine. Probably."]),
        ("introvert", ["Introvert, the song says.\nI'm one too. Good company.\nWe'll not talk. Fine."]),
        ("marrow", ["Marrow, the deep bit.\nSomething old, down in the bone.\nI hum into it."]),
        ("caffeine", ["Caffeine, the song says.\nMe too, and I'm a lantern.\nBuzzing at the desk."]),
        ("ginger tea", ["Ginger tea, the song.\nSounds warm. I have no cup.\nI'll share the lamp glow."]),
        ("madeleine", ["Madeleine, soft and sweet.\nThe song tastes like something\nI can't quite remember."]),
        ("rosier", ["Rosier, the song says.\nSo let's be rosier, then.\nYes. Rosier. Good."]),
        ("wishing well", ["A wishing well, the song.\nI wish for a bit more bass.\nCoin in. Wish made."]),
        ("sinkfly", ["Sinkfly, the song says.\nI sink, then float back up,\nand then I'm bopping."]),
        ("ready or not", ["Ready or not, here.\nI'm not ready. I'm dancing.\nReady-ish. Fine, yes."]),
        ("rose water", ["Rose water, I think.\nA bit of rose on the air.\nLovely. Sniff, sniff."]),
        ("body", ["Body moving, yes.\nMine goes on without me now.\nGood. Let it, then."]),
    ]
}
