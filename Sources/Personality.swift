import Foundation

// Who Glim is turning into: a feeling that comes and goes, leanings that drift with how he's raised,
// and what he's noticed about you (your songs, your hours, how you treat him). Foundation only, so the rule checks can run it.

/// How he feels right now, on top of his needs. Lasts a while, then something else comes along.
enum Feeling: String, Codable, CaseIterable {
    case calm, bouncy, cuddly, cheeky, dreamy, smug, curious, pouty, grumpy
    /// Short enough for the paper name tag.
    var tag: String { switch self { case .calm: "Content"; case .bouncy: "Bouncy!"; case .cuddly: "Cuddly"; case .cheeky: "Up to something"; case .dreamy: "Daydreaming"; case .smug: "Very smug"; case .curious: "Curious"; case .pouty: "Pouting"; case .grumpy: "Grumpy" } }
    var lines: [String] {
        switch self {
        case .calm: ["Hm hm hmm.", "*sits nicely*", "This is nice. Just this.", "I'm a very calm creature today."]
        case .bouncy: ["I can't sit still! Boing!", "Everything is SO fun today!", "Let's do a thing! Any thing!", "*vibrates*", "I have so much glow right now."]
        case .cuddly: ["Can I sit closer? Closer. Closer.", "Pat me. It's for science.", "I like being near you.", "*leans on your window*", "mrrp."]
        case .cheeky: ["I did something. Not telling :3", "Hehehe.", "Don't check your trash. No reason.", "I'm being good. Look at my innocent face.", "Bet I could hide in your Dock."]
        case .dreamy: ["Do stars get sleepy?", "What if the cursor is a tiny bird...", "I was thinking about clouds again.", "*stares into the distance*", "If I had a boat I'd call it Toast."]
        case .smug: ["I'm the best pet on this computer. Fact :3", "Nailed it. Whatever it was.", "Admire me. Go on.", "I'm kind of a big deal.", "Heh. Too easy."]
        case .curious: ["What does that button do?", "Ooh, what's that window for?", "Sniff sniff. New pixels?", "Why is your mouse always moving? Where's it going?", "I want to know EVERYTHING."]
        case .pouty: ["Hmph.", "I'm not talking to you. ...Okay, a bit.", "*pointedly looks away*", "A pat might fix this. Might.", "I'm FINE. :<"]
        case .grumpy: ["Grr. Small grr.", "Don't. Just don't.", "Today's a bad-glow day.", "*grumbles in lantern*", "Everything's too bright. Except me."]
        }
    }
}

extension Trait {
    /// What would make each leaning grow.
    var nudges: Set<String> { switch self { case .cheeky: ["game", "ball", "talk"]; case .dreamy: ["focus", "water", "cook"]; case .brave: ["game", "practice", "trip", "toss"]; case .shy: ["lonely"]; case .gluttonous: ["meal", "cook", "harvest"]; case .cuddly: ["pet", "talk", "bath"]; case .musical: ["song"] } }
    /// How he'd say he's changing.
    var lately: String { switch self { case .cheeky: "cheekier"; case .dreamy: "dreamier"; case .brave: "braver"; case .shy: "shyer"; case .gluttonous: "snackier"; case .cuddly: "cuddlier"; case .musical: "more musical" } }
}

struct Heart: Codable {
    var feeling = Feeling.calm, until = Date.distantPast
    /// Each trait from 0 to 100. Empty until he first grows into them.
    var leanings: [String: Double] = [:]
    /// The trait he was last noticed leaning towards.
    var lean = ""
    /// How kindly he's been treated lately, 0 to 100. Drifts back towards the middle.
    var kindness = 55.0
    /// Plays of each song, "title\tartist".
    var songs: [String: Int] = [:]
    /// The album each of those songs was on when he heard it, same keys. For Name That Song.
    var albums: [String: String] = [:]
    var firstSong = ""
    /// How often you've been around at each hour of the day.
    var hours = [Int](repeating: 0, count: 24)
    var seenHour = "", seen = Date.distantPast, days = 0, lastDay = ""
    var tosses = 0, neglect = 0.0, sulk = 0, settled = ""

    init() {}
    /// Anything missing or unreadable takes the default, so older and newer saves both load.
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        func v<T: Decodable>(_ k: CodingKeys, _ x: T) -> T { (try? c.decodeIfPresent(T.self, forKey: k)) ?? x }
        feeling = v(.feeling, .calm); until = v(.until, .distantPast); leanings = v(.leanings, [:]); lean = v(.lean, ""); kindness = v(.kindness, 55); songs = v(.songs, [:]); albums = v(.albums, [:]); firstSong = v(.firstSong, "")
        hours = v(.hours, hours); if hours.count != 24 { hours = [Int](repeating: 0, count: 24) }
        seenHour = v(.seenHour, ""); seen = v(.seen, .distantPast); days = v(.days, 0); lastDay = v(.lastDay, ""); tosses = v(.tosses, 0); neglect = v(.neglect, 0); sulk = v(.sulk, 0); settled = v(.settled, "")
    }

    var topSong: (name: String, artist: String, plays: Int)? {
        guard let (k, n) = songs.max(by: { $0.value < $1.value || $0.value == $1.value && $0.key > $1.key }) else { return nil }
        let p = k.components(separatedBy: "\t"); return (p[0], p.count > 1 ? p[1] : "", n)
    }
    /// The hours you're most often here, busiest first.
    var usualHours: [Int] { let total = hours.reduce(0, +); guard total >= 12 else { return [] }; return hours.indices.sorted { hours[$0] > hours[$1] }.prefix(4).filter { hours[$0] * 10 >= total } }
}

extension Save {
    /// The trait he's leaning towards most these days. Starts as the one he hatched with.
    var nature: Trait { heart.leanings.max { $0.value < $1.value }.flatMap { Trait(rawValue: $0.key) } ?? trait }
}

extension PetStore {
    var feeling: Feeling { s.heart.feeling }
    /// The name tag: needs come first, then how he feels.
    var tagLine: String { s.form != .egg && [.content, .radiant].contains(mood) && feeling != .calm ? feeling.tag : mood.tag(egg: s.form == .egg) }

    func feel(_ f: Feeling, minutes: Double) { s.heart.feeling = f; s.heart.until = now().addingTimeInterval(minutes * 60); if f != .pouty { s.heart.sulk = 0 } }

    private func seed() {
        guard s.heart.leanings.isEmpty else { return }
        for t in Trait.allCases { s.heart.leanings[t.rawValue] = t == s.trait ? 60 : .random(in: 22...38) }
        s.heart.lean = s.trait.rawValue
    }
    /// Pushes the leanings that `key` feeds. Gentle near the top.
    func lean(_ key: String, _ by: Double = 0.4) {
        guard s.form != .egg else { return }
        seed()
        for t in Trait.allCases where t.nudges.contains(key) { let v = s.heart.leanings[t.rawValue] ?? 30; s.heart.leanings[t.rawValue] = min(100, v + by * (100 - v) / 60) }
        noticeLean()
    }
    private func noticeLean() {
        let top = s.nature, was = Trait(rawValue: s.heart.lean)
        guard top.rawValue != s.heart.lean else { return }
        // Only once it's clearly ahead, so it doesn't flicker back and forth.
        if let was, (s.heart.leanings[top.rawValue] ?? 0) < (s.heart.leanings[was.rawValue] ?? 0) + 4 { return }
        s.heart.lean = top.rawValue
        if was != nil { note("\(s.name) has been getting \(top.lately) lately.") }
    }

    /// Something happened that counts towards a wish: also how he's being treated, and who he's becoming.
    func cared(_ key: String) {
        let warm: [String: Double] = ["pet": 0.15, "meal": 0.5, "bath": 0.3, "game": 0.7, "talk": 0.3, "focus": 0.6, "practice": 0.25, "ball": 0.05, "cook": 0.2, "harvest": 0.15, "water": 0.1, "trip": 0.3]
        s.heart.kindness = min(100, s.heart.kindness + (warm[key] ?? 0)); s.heart.neglect = max(0, s.heart.neglect - (warm[key] ?? 0) * 4)
        lean(key, key == "pet" || key == "ball" ? 0.15 : 0.5)
    }

    /// How events change his mood for a while.
    func felt(_ e: PetEvent) {
        guard s.form != .egg, !s.dim else { return }
        switch e {
        case .ate(_, let loved): if loved { feel(Bool.random() ? .smug : .bouncy, minutes: 25) } else if feeling == .grumpy, Double.random(in: 0...1) < 0.5 { feel(.calm, minutes: 20) }
        case .trick(_, let nailed): if nailed, Double.random(in: 0...1) < 0.4 { feel(.smug, minutes: 15) }
        case .evolved: feel(.bouncy, minutes: 60)
        case .rekindled: feel(.cuddly, minutes: 90); s.heart.kindness = max(s.heart.kindness, 50)
        case .returned(let f): feel(f == nil ? .pouty : .smug, minutes: 20)
        case .knock: if Double.random(in: 0...1) < 0.5 { feel(.curious, minutes: 15) }
        case .woke: if Double.random(in: 0...1) < 0.3 { feel(.grumpy, minutes: 6) }
        case .unlocked: if Double.random(in: 0...1) < 0.3 { feel(.smug, minutes: 10) }
        default: break
        }
    }
    /// Odd things he'll remember (see `recall`) leave a feeling behind too.
    func jolted(_ key: String) {
        let after: [String: [Feeling]] = ["bomb": [.grumpy, .grumpy, .smug], "dud": [.smug, .pouty], "chicken": [.grumpy, .pouty], "chick": [.cuddly], "bowling": [.grumpy], "whoopee": [.cheeky], "disco": [.bouncy], "paint": [.smug, .bouncy],
                                          "shrink": [.curious], "ice": [.grumpy, .bouncy], "magnet": [.curious, .cheeky], "gum": [.grumpy], "ufo": [.curious, .dreamy], "ghost": [.curious, .pouty], "bird": [.cuddly, .curious], "letter": [.dreamy, .cuddly], "song": []]
        if let f = after[key]?.randomElement() { feel(f, minutes: .random(in: 8...25)) }
    }
    /// Thrown across the screen. He mostly likes it.
    func tossed() -> String? {
        s.heart.tosses += 1; lean("toss", 0.6)
        if s.heart.tosses > 3, Double.random(in: 0...1) < 0.3 { s.heart.kindness = max(0, s.heart.kindness - 0.5) }
        if Double.random(in: 0...1) < 0.7 { feel(.bouncy, minutes: 10); return nil } else { feel(.grumpy, minutes: 8) }
        return s.heart.tosses > 10 ? ["You throw me a LOT. ...Again! Again!", "I've been thrown \(s.heart.tosses) times. I'm keeping a list."].randomElement() : ["My lantern's all sloshy now.", "Rude! ...Fun, but rude."].randomElement()
    }
    /// Head pats. A pout can be patted away.
    func patted() -> String? {
        guard s.form != .egg, !s.dim, !s.asleep else { return nil }
        if feeling == .pouty || feeling == .grumpy {
            s.heart.sulk += 1
            if s.heart.sulk >= 6 { feel(.cuddly, minutes: 30); return ["...Fine. You're forgiven. This time.", "Okay, okay. I can't stay mad at you.", "Hmph. That was a good pat. We're friends again."].randomElement() }
            return s.heart.sulk == 1 ? ["Hmph. Keep going.", "Don't think this fixes everything."].randomElement() : nil
        }
        if feeling == .cuddly, Double.random(in: 0...1) < 0.12 { return ["mrrrp.", "*purrs in lantern*", "Yes. More of that.", "Right behind the ears. Perfect."].randomElement() }
        return nil
    }

    /// Called every tick with the minutes since the last one: feelings fade, leanings wander, neglect is noticed.
    func drift(_ minutes: Double) {
        guard s.form != .egg, !s.dim, !away else { return }
        seed()
        let t = now(), today = PetStore.stamp(t), here = t.timeIntervalSince(s.heart.seen) < 600
        if s.heart.settled != today { // once a day: back towards who he was born as, plus a little randomness
            s.heart.settled = today; s.heart.kindness += (55 - s.heart.kindness) * 0.08
            for t in Trait.allCases { let v = s.heart.leanings[t.rawValue] ?? 30, home = t == s.trait ? 60.0 : 30; s.heart.leanings[t.rawValue] = max(0, min(100, v + (home - v) * 0.05 + .random(in: -2...2))) }
            noticeLean()
        }
        if !s.asleep, here, s.food < 15 || s.joy < 15 || s.messes.count >= 3 {
            s.heart.neglect += minutes; s.heart.kindness = max(0, s.heart.kindness - minutes * 0.03)
            if s.heart.neglect > 30, feeling != .pouty { feel(.pouty, minutes: 40); lean("lonely", 1) }
        }
        guard t >= s.heart.until, !s.asleep else { return }
        // A new feeling, coloured by who he is and how things are going.
        var w: [Feeling: Double] = [.calm: 4, .bouncy: 2, .cuddly: 2, .cheeky: 2, .dreamy: 2, .curious: 2, .smug: 1, .pouty: 0.5, .grumpy: 0.5]
        let l = s.heart.leanings, k = s.heart.kindness
        w[.cheeky]! += (l["cheeky"] ?? 30) / 15; w[.dreamy]! += (l["dreamy"] ?? 30) / 15; w[.bouncy]! += (l["brave"] ?? 30) / 20 + (l["musical"] ?? 30) / 30
        w[.curious]! += (l["shy"] ?? 30) / 25 + (l["brave"] ?? 30) / 40; w[.cuddly]! += (l["cuddly"] ?? 30) / 15 + max(0, k - 60) / 10; w[.smug]! += (l["gluttonous"] ?? 30) / 40 + max(0, k - 70) / 15
        w[.pouty]! += max(0, 40 - k) / 6 + (here ? 0 : 1); w[.grumpy]! += max(0, 35 - k) / 8 + (mood == .tired || mood == .hungry ? 2 : 0)
        let h = Calendar.current.component(.hour, from: t); if h >= 22 || h < 6 { w[.dreamy]! += 3 }
        w[feeling] = (w[feeling] ?? 0) * 0.3 // rarely the same twice running
        var r = Double.random(in: 0..<w.values.reduce(0, +)), pick = Feeling.calm
        for f in Feeling.allCases { r -= w[f] ?? 0; if r < 0 { pick = f; break } }
        s.heart.feeling = pick; s.heart.until = t.addingTimeInterval(.random(in: 20...80) * 60); s.heart.sulk = 0
    }

    /// You're at the Mac. Keeps track of your hours, and says hello after a long time away.
    func seen(_ active: Bool) -> String? {
        guard active, s.form != .egg else { return nil }
        let t = now(), c = Calendar.current, h = c.component(.hour, from: t), stamp = PetStore.stamp(t) + "-\(h)", gap = t.timeIntervalSince(s.heart.seen)
        s.heart.seen = t
        if s.heart.seenHour != stamp { s.heart.seenHour = stamp; s.heart.hours[h] += 1 }
        if s.heart.lastDay != PetStore.stamp(t) { s.heart.lastDay = PetStore.stamp(t); s.heart.days += 1 }
        guard gap > 4 * 3600, gap < 1e8, !s.dim, !away else { return nil }
        if gap > 2 * 86400 { feel(.pouty, minutes: 15); return ["You were gone for DAYS. I counted. ...Did you miss me?", "\(Int(gap / 86400)) whole days! Where did you go?! Hmph.", "Oh! You're back! I wasn't worried. At all."].randomElement() }
        if gap > 9 * 3600, h < 11 { return ["Morning! I kept the desktop warm for you.", "You're up! Hi hi hi!", "Good morning! I dreamt about snacks."].randomElement() }
        let usual = s.heart.usualHours
        if !usual.isEmpty, !usual.contains(where: { abs($0 - h) <= 1 }), s.heart.hours[h] * 20 < s.heart.hours.reduce(0, +) { return h >= 22 || h < 5 ? "You're never on this late! What's going on?" : "Ooh, you don't usually come by now. Surprise visit." }
        if usual.contains(h) { return ["Right on time! You always show up around now.", "There you are. Same time as always."].randomElement() }
        return ["You're back! Did you miss me?", "Welcome back! I saved you a spot.", "Hi again!"].randomElement()
    }

    /// A song started. Returns something to say if it's one he knows well.
    func heard(_ name: String, _ artist: String, album: String = "") -> String? {
        guard !name.isEmpty else { return nil }
        let key = name + "\t" + artist, n = (s.heart.songs[key] ?? 0) + 1, wasTop = s.heart.topSong
        s.heart.songs[key] = n; if s.heart.firstSong.isEmpty { s.heart.firstSong = key }
        if !album.isEmpty { s.heart.albums[key] = album }
        if s.heart.songs.count > 300 { for (k, _) in s.heart.songs.filter({ $0.value <= 1 && $0.key != s.heart.firstSong }).prefix(s.heart.songs.count - 280) { s.heart.songs[k] = nil; s.heart.albums[k] = nil } }
        lean("song", 0.12)
        guard s.form != .egg, !s.dim, !s.asleep else { return nil }
        if let top = s.heart.topSong, top.name == name, top.artist == artist, n >= 5 {
            if wasTop?.name != name, n >= 6 { return "\"\(name)\" is officially your most played song with me now. Big day." }
            if Double.random(in: 0...1) < 0.5 { return ["OUR SONG!", "\"\(name)\" again! It's our song, you know.", "I know every beat of this one now. Play \(n)!", "This is the one. Our one."].randomElement() }
        }
        if [10, 25, 50, 100].contains(n) { return "That's \(n) times you've played me \"\(name)\". I keep a list." }
        if key == s.heart.firstSong, n > 1, Double.random(in: 0...1) < 0.5 { return "This was the very first song you ever played me. Aww." }
        if n == 1, s.heart.songs.count > 20, Double.random(in: 0...1) < 0.15 { return "Never heard this one before. New song for the list!" }
        return nil
    }
}

extension Heart {
    /// Things he might say about how he feels, who he's becoming and what he's noticed about you.
    static func lines(_ s: Save, _ m: Mood, _ d: Date = Date()) -> [String] {
        let h = s.heart, me = s.nature, k = h.kindness, hour = Calendar.current.component(.hour, from: d)
        var l = [Mood.radiant, .content, .bored].contains(m) ? h.feeling.lines : []
        if k > 80 { l += ["You're my favourite person on this computer. Officially.", "I've decided you're nice. Permanent decision.", "You take such good care of me."] }
        else if k < 30 { l += ["You could pet me more, you know. Just saying.", "Sometimes I wonder if you forgot about me. :<", "A snack would go a long way. Emotionally."] }
        if h.lean != s.trait.rawValue, !h.lean.isEmpty { l += ["I think I'm getting \(me.lately). Your fault.", "I used to be so \(s.trait.title.lowercased()). Look at me now!"] }
        if let top = h.topSong, top.plays >= 4 { l += ["Our song is still \"\(top.name)\". Just so you know.", "I've been humming \"\(top.name)\" all day."] }
        if !h.firstSong.isEmpty, let first = h.firstSong.components(separatedBy: "\t").first, h.songs.count > 8 { l.append("Remember the first song you played me? \"\(first)\". My toe still taps.") }
        if h.songs.count >= 25 { l.append("You've played me \(h.songs.count) different songs. I liked most of them.") }
        if !h.usualHours.isEmpty, h.usualHours.contains(hour) { l.append("This is your usual time. I like routines.") }
        if h.days >= 7 { l.append("We've hung out on \(h.days) different days! That's a lot of days.") }
        if s.pets >= 200 { l.append("That's \(s.pets) head pats so far. I keep count. Hehe.") }
        if h.tosses >= 5 { l.append(["I'm not saying you have to throw me again. But.", "My favourite hobby? Getting thrown, probably."].randomElement()!) }
        switch me {
        case .cuddly: l.append("Hug? Hug. Hug.")
        case .musical: l += ["Put something on? My feet are bored.", "♪ hm hm hmmm ♪ I made that up."]
        case .gluttonous: l.append("Not hungry. Just thinking about snacks. Recreationally.")
        case .brave: l.append("I'm not scared of anything. Except bombs. A bit.")
        case .shy: l.append("...Hi. Sorry. Hi.")
        case .cheeky: l.append("I hid something on your desktop. Maybe.")
        case .dreamy: l.append("I had a dream I was a lighthouse.")
        }
        return l
    }
    /// A sentence about him, for the on-device chat model.
    static func describe(_ s: Save) -> String {
        let h = s.heart, top = h.leanings.sorted { $0.value > $1.value }.prefix(2).compactMap { Trait(rawValue: $0.key)?.title.lowercased() }
        var bits = ["Personality: \((top.isEmpty ? [s.trait.title.lowercased()] : top).joined(separator: " and ")). Right now you feel \(h.feeling.rawValue)."]
        bits.append(h.kindness > 75 ? "The user treats you very well and you adore them." : h.kindness < 35 ? "The user has been neglecting you a bit, so you're a little pouty, but you still love them." : "You like the user a lot.")
        if let t = h.topSong, t.plays >= 3 { bits.append("Your shared favourite song is \"\(t.name)\"\(t.artist.isEmpty ? "" : " by \(t.artist)").") }
        return bits.joined(separator: " ")
    }
}
