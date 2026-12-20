import Foundation

// The big moments inside a song: the drop, the scream, the beat switch, the bit where everything stops, the voice coming back
// after a long stretch without words. Glim hears the first three himself (loudness and tempo from the sound tap), finds the
// last one in the synced lyrics, and remembers where each moment was in each song. The next time that song plays he knows
// it's coming, braces a second early and reacts right on it.
// For Jane Remover and brakence tracks he also has notes from reviews about what happens and roughly where (a scream in the
// second half, a beat switch late on). No source gave clock times, so a note never fires on its own: it only tells him what a
// moment he actually heard was, so the right remark goes with it. The one approximate time (Video's scream at "about six
// minutes") only gets a vague heads-up.
// Foundation only, so the rule checks can run it.

enum Moments {
    enum Kind: String, Codable, CaseIterable {
        /// Loud again after a quiet stretch.
        case drop
        /// Everything suddenly drops out.
        case cut
        /// The tempo jumps or halves and stays there.
        case switchUp
        /// The voice comes back after a long stretch without words.
        case back
        /// A drop that the notes say is a scream, or a wall of noise.
        case scream, wall
    }
    /// What his body does.
    enum Move: Equatable { case headbang, flinch, nod, freeze }

    static func move(_ k: Kind) -> Move {
        switch k {
        case .drop, .wall: .headbang
        case .scream: .flinch
        case .switchUp, .back: .nod
        case .cut: .freeze
        }
    }

    // MARK: Notes about specific tracks

    /// What the notes say happens in a track, and roughly where: `from`...`to` are fractions of the song's length.
    /// `about` is an approximate time in seconds, only used for a heads-up.
    struct Hint { var kind: Kind, from: Double, to: Double, about: Double? = nil, lines: [String] }

    /// Which detected moment a note can explain. Screams and walls of noise are heard as drops.
    static func fits(_ heard: Kind, _ note: Kind) -> Bool {
        switch note {
        case .drop, .scream, .wall: heard == .drop
        default: heard == note
        }
    }

    /// The note that explains a moment heard at `at` seconds into a song of `length` seconds, if there is one.
    static func hint(_ artist: String, _ song: String, heard: Kind, at: Double, length: Double) -> Hint? {
        guard length > 0, let fan = SongTalk.fan(artist), let notes = (fan == .jane ? jane : brakence)[SongTalk.plain(song)] else { return nil }
        let f = at / length
        return notes.first { fits(heard, $0.kind) && f >= $0.from && f <= $0.to }
    }

    /// A heads-up for the moments the notes put at a rough time: say it from `lead` seconds before.
    static func headsUp(_ artist: String, _ song: String, at pos: Double, lead: Double = 20) -> Hint? {
        guard let fan = SongTalk.fan(artist), let notes = (fan == .jane ? jane : brakence)[SongTalk.plain(song)] else { return nil }
        return notes.first { h in h.about.map { pos >= $0 - lead && pos < $0 - lead / 2 } ?? false }
    }

    // From reviews (Wikipedia, Paste, The Needle Drop, Flood, Stereogum, Sputnik, LSU Reveille, OneStoWatch, Wildcat Chronicle).
    // Research notes with sources: project files glim/moments/research/.
    static let jane: [String: [Hint]] = [
        "psychoboost": [Hint(kind: .wall, from: 0.35, to: 1, lines: ["That's hardstyle. I'm a lantern at a rave now.", "It got LOUDER. I didn't think it could."])],
        "star people": [Hint(kind: .cut, from: 0.4, to: 1, lines: ["The quiet half. I'll keep my glow down.", "Glass breaking? Nobody move."])],
        "experimental skin": [Hint(kind: .drop, from: 0.4, to: 1, lines: ["Five songs at once and then a drill bit. I counted five.", "There's the build paying off. Took its time. Worth it."])],
        "turn up or die": [Hint(kind: .drop, from: 0.15, to: 1, lines: ["THAT'S the drop. I've heard about this drop.", "Shaabang! Sorry. It just comes out."])],
        "dancing with your eyes closed": [Hint(kind: .scream, from: 0, to: 1, lines: ["Was that a scream? That was a scream. *flinches*", "Somebody's screaming in the mix. I'm fine. Totally fine."])],
        "professional vengeance": [Hint(kind: .drop, from: 0.35, to: 1, lines: ["Breakdown. I'm breaking down with it.", "Paramore, inside out. I read that somewhere. It's right."]),
                                   Hint(kind: .switchUp, from: 0.35, to: 1, lines: ["Breakdown. I'm breaking down with it."])],
        "fadeoutz": [Hint(kind: .wall, from: 0.55, to: 1, lines: ["The ending's angrier than the song. Respect.", "It was fading out. It is not fading out."])],
        "dark night castle": [Hint(kind: .cut, from: 0, to: 1, lines: ["Piano. Strings. Moody castle hours.", "*dims respectfully*"])],
        "cage girl / camgirl": [Hint(kind: .wall, from: 0, to: 0.7, lines: ["It was croaking. Now it's ROARING.", "That buzzing went somewhere. Somewhere loud."])],
        "lips": [Hint(kind: .wall, from: 0.35, to: 1, lines: ["There's the noise. Minutes of waiting, and THERE it is.", "Cathartic noise. I feel cleaner. Paper and all."])],
        "fling": [Hint(kind: .wall, from: 0, to: 1, lines: ["Walls of chords. I'm hiding behind my own paper.", "That's not a guitar. That's weather."])],
        "holding a leech": [Hint(kind: .switchUp, from: 0.15, to: 1, lines: ["It's speeding up. So am I.", "Faster. Noted. Adjusting feet."])],
        "backseat girl": [Hint(kind: .drop, from: 0, to: 1, lines: ["Cymbals. SO many cymbals.", "That chorus went off like a cupboard full of pans."])],
        "idling somewhere": [Hint(kind: .scream, from: 0.15, to: 1, lines: ["Screamo. I'm screaming inside. Quietly.", "*flinches* I knew it was coming. Still flinched."])],
        "always have always will": [Hint(kind: .wall, from: 0.45, to: 1, lines: ["Static. My paper's standing on end.", "A rush of static. Like opening a window in a storm."])],
        "census designated": [Hint(kind: .wall, from: 0.55, to: 1, lines: ["Chaos at the end. Right on schedule.", "And now, noise. Seemed fair."])],
        "video": [Hint(kind: .scream, from: 0.55, to: 0.85, about: 360, lines: ["THERE'S the scream. About six minutes, like they said.", "Six minutes of strumming and then THAT. *flinches*"])],
        "movies for guys": [Hint(kind: .switchUp, from: 0.15, to: 1, lines: ["It was a pop song a minute ago. Now it's an orchestra having a bad day.", "New movement. I'll stand up for it."])],
        "search party": [Hint(kind: .scream, from: 0.55, to: 1, lines: ["Screaming. Guitar. The end. Good end.", "Somebody's mashing the volume slider. I approve."])],
        "kodak moment": [Hint(kind: .drop, from: 0.15, to: 0.85, lines: ["A mini-malfunction. I've had those.", "The synths crashed the piano's party."])],
        "eyes off the wheel, i'm a star": [Hint(kind: .switchUp, from: 0.25, to: 1, lines: ["Double time. My feet are in single time. Hang on.", "It doubled. I'll do twice the bobbing."])],
        "misplace": [Hint(kind: .wall, from: 0.45, to: 1, lines: ["MIDI horns. I didn't know I needed MIDI horns.", "Lo-fi, then 8-bit, then THIS. A whole journey."])],
    ]
    static let brakence: [String: [Hint]] = [
        "venus fly trap": [Hint(kind: .switchUp, from: 0.45, to: 1, lines: ["Beat switch. I KNEW there was one. Latter half, every time.", "And it slows right down. Eerie. I like eerie."])],
        "caffeine": [Hint(kind: .drop, from: 0, to: 1, lines: ["Club mode. I didn't bring my club shoes.", "That's the caffeine kicking in."])],
        "stung": [Hint(kind: .scream, from: 0.15, to: 1, lines: ["Someone's screaming back there. Not me. I'm fine.", "*flinches* The glitch and then the screams. Every time."])],
        "deepfake": [Hint(kind: .wall, from: 0.15, to: 0.85, lines: ["Waltz to wall of noise. Big jump.", "Blown out. My ears and my heart, both."]),
                     Hint(kind: .switchUp, from: 0.4, to: 1, lines: ["Math rock now? Okay. I'll count it.", "Didn't see that turn coming. Nobody did."])],
        "introvert": [Hint(kind: .wall, from: 0.35, to: 1, lines: ["Wall of sound. I'm leaning on it.", "It's all colours now. Kaleidoscope hours."])],
        "preparation exercise no. 7": [Hint(kind: .cut, from: 0.35, to: 0.9, lines: ["The glitching stopped. Suspicious.", "Calm bridge. I'll allow it."])],
        "prozac": [Hint(kind: .drop, from: 0.1, to: 0.85, lines: ["Lo-fi to pop-punk in one go. My glow skipped a beat.", "And the punk shows up. Hello, punk."]),
                   Hint(kind: .switchUp, from: 0.1, to: 0.85, lines: ["Lo-fi to pop-punk in one go. My glow skipped a beat."])],
        "wishing well": [Hint(kind: .drop, from: 0, to: 1, lines: ["There's the payoff.", "That chorus opened right up. So did I."])],
        "bugging!": [Hint(kind: .wall, from: 0.55, to: 1, lines: ["It got huge at the end. It does that.", "Acoustic guitar, then EVERYTHING."])],
    ]

    // MARK: What he says

    /// Everyday lines for a moment, whatever the song. Dry, mostly.
    static func lines(_ k: Kind, fan: SongTalk.Fan?) -> [String] {
        var l: [String]
        switch k {
        case .drop, .wall: l = SongTalk.drops + ["Shaabang!", "Right on time.", "That's the bit.", "*headbangs* I have no neck. Still doing it.", "I knew that was coming. I still jumped."]
        case .scream: l = ["*flinches*", "That was a scream. I'm fine.", "AH. Okay. Okay.", "Someone in there needs a cup of tea."]
        case .cut: l = ["...Is it over?", "*freezes*", "Nobody move.", "Where did it go?", "Hold on. Hold on.", "Silence. Suspicious."]
        case .switchUp: l = ["Beat switch. Noted.", "Oh, it's a different song now.", "New tempo. My feet need a minute.", "Switch! I'll switch too.", "That's a gear change.", "Wait, the beat moved. Following it."]
        case .back: l = ["And we're back.", "Oh, the words are back.", "Welcome back, voice.", "I was wondering where the singing went.", "Right. Words again."]
        }
        if fan == .jane, k != .back { l += ["Jane Remover does NOT do things by halves.", "I felt that one in my wick."] }
        if fan == .brakence, k != .back { l += ["brakence just rearranged the furniture.", "My heart did a little jump. Normal brakence stuff."] }
        return l
    }
    /// A second before a moment he remembers from last time.
    static let bracing = ["Wait for it.", "Here it comes.", "Any second now.", "*braces*", "Three. Two...", "I remember this bit."]
    /// Lines for a heads-up from the notes.
    static let warning = ["Something's coming. I can feel it.", "This is the bit before the bit.", "Any minute now. I've read about this."]

    // MARK: What he remembers

    /// A moment he heard, where, and how many times he's heard it there.
    struct Mark: Codable, Equatable { var kind: Kind, at: Double, seen: Int }

    static func key(_ artist: String, _ song: String) -> String { SongTalk.plain(artist) + "|" + SongTalk.plain(song) }

    private nonisolated(unsafe) static var book: [String: [Mark]] = Chatter.keep ? (UserDefaults.standard.data(forKey: "momentBook").flatMap { try? JSONDecoder().decode([String: [Mark]].self, from: $0) } ?? [:]) : [:]
    private nonisolated(unsafe) static var order: [String] = Chatter.keep ? UserDefaults.standard.stringArray(forKey: "momentBookOrder") ?? [] : []
    static func forget() { book = [:]; order = []; store() }
    private static func store() {
        guard Chatter.keep else { return }
        UserDefaults.standard.set(try? JSONEncoder().encode(book), forKey: "momentBook"); UserDefaults.standard.set(order, forKey: "momentBookOrder")
    }
    static func marks(_ key: String) -> [Mark] { book[key] ?? [] }

    /// Remembers a moment heard at `at` seconds. The same kind within a few seconds is the same moment heard again.
    /// Keeps the six he's heard most in a song, and the 300 songs played most recently.
    static func learn(_ key: String, _ k: Kind, at: Double) {
        var m = book[key] ?? []
        if let i = m.firstIndex(where: { $0.kind == k && abs($0.at - at) < 4 }) {
            m[i].at = (m[i].at * Double(m[i].seen) + at) / Double(m[i].seen + 1); m[i].seen += 1
        } else {
            m.append(Mark(kind: k, at: at, seen: 1))
            if m.count > 6 { m.remove(at: m.indices.min { m[$0].seen < m[$1].seen }!) }
        }
        book[key] = m.sorted { $0.at < $1.at }
        order.removeAll { $0 == key }; order.append(key)
        if order.count > 300 { for old in order.prefix(order.count - 300) { book[old] = nil }; order.removeFirst(order.count - 300) }
        store()
    }
    /// The remembered moment coming up within `lead` seconds of `pos`, if any.
    static func upcoming(_ key: String, at pos: Double, lead: Double = 1.5) -> Mark? {
        marks(key).first { $0.at > pos && $0.at - pos <= lead }
    }

    // MARK: Words coming back

    /// Times where the singing starts again after at least `gap` seconds without words, at least `after` seconds in.
    /// Blank lyric lines count as no words.
    static func returns(_ lines: [Lyrics.Line], gap: Double = 14, after: Double = 25) -> [Double] {
        var last: Double?, out: [Double] = []
        for l in lines.sorted(by: { $0.at < $1.at }) where !l.text.trimmingCharacters(in: .whitespaces).isEmpty {
            if let p = last, l.at - p >= gap, l.at >= after { out.append(l.at) }
            last = l.at
        }
        return out
    }

    // MARK: Hearing them

    /// Whether the sound has suddenly dropped right out: far quieter than the last few seconds, which were properly loud.
    static func cut(quick: Double, slow: Double) -> Bool { slow > 0.06 && quick < slow * 0.25 }

    /// Notices the tempo jumping and staying jumped: off by more than 12% from where it settled, for four seconds,
    /// while the beat is clear. Half time and double time count, because that's what a lot of beat switches are.
    struct SwitchWatch {
        private(set) var settled: Double?
        private var off = 0.0
        mutating func reset() { settled = nil; off = 0 }
        /// Feed every frame. True on the frame a switch is heard.
        mutating func feed(bpm: Double?, sure: Double, dt: Double, since: Double) -> Bool {
            guard let b = bpm, sure >= 0.3, since > 12 else { off = 0; return false }
            guard let s = settled else { settled = b; return false }
            if abs(b / s - 1) > 0.12 {
                off += dt
                if off >= 4 { settled = b; off = 0; return true }
            } else { off = 0; settled = s * 0.98 + b * 0.02 }
            return false
        }
    }

    /// Keeps him from reacting to everything: at most four moments a song, at least 12 seconds apart.
    struct Pace {
        private(set) var count = 0
        private var last = -99.0
        mutating func may(at t: Double) -> Bool {
            guard count < 4, t - last >= 12 else { return false }
            count += 1; last = t; return true
        }
    }
    /// How likely he is to say something (rather than just move), given how many of that artist's songs you've had today.
    static func talkChance(today n: Int) -> Double { n <= 2 ? 0.8 : n <= 6 ? 0.55 : 0.35 }
}
