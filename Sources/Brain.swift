import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

struct ChatLine: Identifiable { let id = UUID(); let mine: Bool; let text: String }

/// What Glim says. Chat uses the Mac's on-device model when there is one,
/// so conversations never leave the computer. Otherwise it picks from a script.
@MainActor final class Brain: ObservableObject {
    @Published var log: [ChatLine] = []
    @Published var thinking = false
    private var session: AnyObject?

    var smart: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26, *) { if case .available = SystemLanguageModel.default.availability { return true } }
        #endif
        return false
    }

    func send(_ text: String, _ store: PetStore) async {
        log.append(ChatLine(mine: true, text: text)); thinking = true
        defer { thinking = false }
        let s = store.s
        if s.form == .egg { log.append(ChatLine(mine: false, text: "(The egg wiggles. It is listening.)")); return }
        if s.dim { log.append(ChatLine(mine: false, text: "(A faint flicker. They need you to warm them up.)")); return }
        var reply: String?
        #if canImport(FoundationModels)
        if #available(macOS 26, *), smart {
            let chat = (session as? LanguageModelSession) ?? LanguageModelSession(instructions: """
            You are \(s.name), a small glowing lantern-tailed creature called a Glim who lives on the user's Mac. \
            \(Heart.describe(s)) You talk in short, plain, slightly deadpan sentences: easily impressed, a bit cheeky, quietly fond of the user, and always counting things ("I counted your icons. Twice."). You love snacks and your tail light. \
            Reply in one or two short sentences, under 25 words, in plain text with no emoji. Save a ":3" for rare smug moments only. You are a pet, not an assistant: \
            you can chat about anything, but stay in character. If the user seems truly upset, be kind and suggest talking to someone they trust.
            """)
            session = chat
            let state = "[You feel: \(store.mood.label.lowercased()), \(s.heart.feeling.rawValue). Hunger fullness \(Int(s.food))%, energy \(Int(s.energy))%.]"
            reply = try? await chat.respond(to: "\(state) \(text)").content
            if reply == nil { session = nil } // a full or refused transcript starts over next time
        }
        #endif
        log.append(ChatLine(mine: false, text: reply ?? Self.scripted(text, store)))
    }
    func forget() { log = []; session = nil }

    static func scripted(_ text: String, _ store: PetStore) -> String {
        let q = text.lowercased()
        func has(_ w: String...) -> Bool { w.contains { q.contains($0) } }
        let h = store.s.heart
        if has("how are you", "how do you feel", "you ok", "mood") { return store.feeling.lines.randomElement()! }
        if has("song", "music") { if let t = h.topSong, t.plays >= 3 { return "Our song is \"\(t.name)\". Obviously." }; return "Play me something! I'll remember it." }
        if has("like me", "love me", "mad at me", "sorry") { if store.feeling == .pouty || store.feeling == .grumpy { store.feel(.cuddly, minutes: 20); return "...Okay. I forgive you. This time." }; return h.kindness > 70 ? "Like you? You're my favourite person on this computer." : h.kindness < 35 ? "I do. You could visit more, though." : "Of course I do!" }
        if has("love", "cute", "good") { return ["My tail light just got brighter. Look!", "I love you too. Also snacks.", "I know.", "Hehe. Say it again."].randomElement()! }
        if has("hungry", "food", "eat", "snack") { return store.s.knowsFavourite ? "\(store.s.favourite.title). Always \(store.s.favourite.title.lowercased())." : "I have a favourite. You have to guess it." }
        if has("sad", "tired", "stress", "bad day") { return "Come sit by my light for a bit. We don't have to do anything." }
        if has("joke") { return fresh(Chatter.jokes + Chatter.More.jokes) ?? "Why did the lantern nap? It was a light sleeper." }
        if has("hi", "hello", "hey") { return store.feeling == .pouty ? "Oh. Hi. Hmph." : ["Hi hi hi! I was just thinking about you.", "Hi hi hi!", "Oh! Hello!"].randomElement()! }
        return idle(store.mood, store.s)
    }

    /// Lines about right now: the hour, the day, the season, and what he's wearing.
    static func context(_ s: Save, _ d: Date = Date()) -> [String] {
        let c = Calendar.current, h = c.component(.hour, from: d), wd = c.component(.weekday, from: d), month = c.component(.month, from: d), day = c.component(.day, from: d), w = Set(s.worn)
        var l: [String] = []
        if h < 5 || h >= 23 { l += ["It's so late. Why are we awake?", "Night owl hours. Hoo.", "The screen is the only light. Spooky."] }
        else if h < 10 { l += ["Morning! Did you eat breakfast?", "Too early. My light's still warming up."] }
        else if h >= 12, h < 14 { l += ["Is it lunch yet? It feels like lunch.", "Lunchtime? Lunchtime."] }
        else if h >= 17, h < 20 { l += ["Almost done for the day?", "Evening! Best glowing time."] }
        if wd == 6 { l.append("It's Friday! Do something fun later.") } else if wd == 2 { l.append("Monday again. We'll get through it.") } else if wd == 1 || wd == 7 { l.append("On the computer on a weekend? Same.") }
        if month == 12 { l += ["It's December! Cosy season.", "Is it snowing out there?"] }
        if month == 12, day >= 24, day <= 26 { l.append("Happy holidays! I got you... my company.") }
        if month == 1, day == 1 { l.append("Happy new year! Resolution: more naps.") }
        if month == 10, day == 31 { l.append("Boo! Happy spooky day!") }
        l += Days.lines(d, born: s.born) + (Weatherman.fresh.map(Weatherman.lines) ?? []) + s.tasteLines(d)
        if w.contains(.crown) { l += ["Bow before me. Kidding. Unless...?", "Heavy is the head that wears the crown. It's actually really light."] }
        if w.contains(.shades) { l += ["Too cool for this desktop.", "Can't see much. Look great, though."] }
        if w.contains(.scarf) { l.append("Cosy scarf, cosy me.") }
        if w.contains(.wizard) { l.append("I know one spell. It's this one: :3") }
        if w.contains(.headphones) { l.append("*bopping to music only I can hear*") }
        if w.contains(.halo) { l.append("I've been very good. Mostly.") }
        if w.contains(.antlers) { l.append(month == 12 ? "Reindeer on duty this month." : "I'm a reindeer now. Obviously.") }
        if w.contains(.topper) { l.append("Top hat. Very distinguished. *ahem*") }
        if w.contains(.toadstool) { l.append("Do I look like a mushroom? Good.") }
        if w.contains(.goggles) { l.append("Goggles on. Ready for anything.") }
        if w.contains(.nightcap) { l.append("Nightcap on. I'm not sleepy. *yawns*") }
        if w.contains(.chef) { l += ["Chef Glim is in the kitchen. Nothing is cooked yet.", "Today's special: crumbs."] }
        if w.contains(.beret) { l.append("I am an artiste now. Hon hon.") }
        if w.contains(.froggy) { l.append("Ribbit. That's frog for hello.") }
        if w.contains(.santa) { l.append(month == 12 ? "Ho ho ho! Have you been good? I can tell. You have." : "Santa hat in the off season. Bold, I know.") }
        if w.contains(.specs) { l.append("These make me look smart. Ask me a hard question. Not that hard.") }
        if w.contains(.mask) { l += ["Nobody will ever know it's me.", "I've come to steal... your snacks. Kidding. Unless...?"] }
        if w.contains(.cape) { l.append("*cape flutter* Did you see that? Do it again. *cape flutter*") }
        if w.count >= 3 { l += ["Do you like the outfit? I put it together myself.", "I'm wearing \(w.count) things. Fashion!"] }
        return l
    }
    static func idle(_ m: Mood, _ s: Save, musing: String? = nil) -> String {
        if let musing, [Mood.radiant, .content, .bored].contains(m), Double.random(in: 0...1) < 0.3 { return musing }
        if m == .asleep || Double.random(in: 0...1) < 0.6, let l = Chatter.line(s, m) { return l } // see Chatter.swift
        if [Mood.radiant, .content, .bored, .hungry].contains(m), Double.random(in: 0...1) < 0.3, let l = fresh(context(s)) { return l }
        if ![Mood.asleep, .dim, .sick].contains(m), Double.random(in: 0...1) < 0.5, let l = fresh(Heart.lines(s, m)) { return l }
        let lines: [String]
        switch m {
        case .radiant: lines = ["Everything is so good right now.", "Look how bright I am!", "I did a spin. You missed it.", "You're my favourite person on this computer.", "Look how bright I am!", "Best day. Probably. So far.", "*happy wiggle*", "If I had a tail I'd wag it. Wait. I do."]
        case .content: lines = ["What are we working on?", "Nice window. Can I sit on it?", "I counted your icons. Twice.", "Hm hm hmm.", "I'm helping.", "Your desktop is my desktop now. I've moved in.", "Just checking in. Hi.", "I'm being very quiet. Shh.", "Mlem.", "Do you ever just glow a bit? No? Just me?", "Typing sounds are my favourite sounds."]
        case .hungry: lines = ["My tummy made a noise.", "Is it snack time? I think it's snack time.", "I licked the menu bar. Not food."]
        case .bored: lines = ["Play with me?", "I've been staring at this pixel.", "Bet you can't catch me."]
        case .tired: lines = ["So... sleepy...", "Five more minutes.", "My light is getting heavy."]
        case .grubby: lines = ["I may have rolled in something.", "Bath? Bath. Please.", "Is that smell me?"]
        case .sick: lines = ["I don't feel so bright.", "Achoo.", "Is there medicine?"]
        case .lonely: lines = ["You were gone a while.", "Can you stay a bit?"]
        case .asleep: lines = ["zzz... dumplings...", "mmf."]
        case .dim: lines = ["..."]
        }
        if m == .content || m == .radiant, Double.random(in: 0...1) < 0.3 {
            let mine: [String] = switch s.nature {
            case .cuddly: ["Come here. I want to be closer to the cursor.", "Can I sit on your mouse? Gently."]
            case .musical: ["I've had the same song in my head for an hour.", "*taps foot to nothing*"]
            case .cheeky: ["I moved your cursor one pixel. Find it.", "I renamed a file. Kidding. Or am I?"]
            case .dreamy: ["Do you think clouds have favourites?", "What colour is a whisper?"]
            case .brave: ["I could jump off that window. Easily.", "Bring me a bigger window. I'll climb it."]
            case .shy: ["Oh! You looked at me.", "...I like it when you're here."]
            case .gluttonous: ["I had a thought. It was about noodles.", "What's the crunchiest thing you own?"]
            }
            if let l = fresh(mine) { return l }
        }
        return fresh(lines) ?? lines.randomElement()!
    }
    /// The last few things he's said, so he doesn't repeat himself.
    private static var said: [String] = []
    /// One of these he hasn't said lately, if there is one.
    static func fresh(_ pool: [String]) -> String? {
        guard let l = pool.filter({ !said.contains($0) }).randomElement() ?? pool.randomElement() else { return nil }
        said.append(l); if said.count > 24 { said.removeFirst() }; return l
    }

    static func sniff(_ ext: String) -> String {
        switch ext.lowercased() {
        case "pdf": "Tastes like paperwork."
        case "png", "jpg", "jpeg", "heic", "gif": "Ooh, colourful. Slightly crunchy."
        case "mp3", "wav", "m4a", "flac": "It hums when you chew."
        case "xls", "xlsx", "csv", "numbers": "So many tiny boxes."
        case "doc", "docx", "pages", "txt", "md": "Wordy. Good texture."
        case "swift", "js", "ts", "py", "c", "rs", "go", "html", "css": "Spicy. I found a semicolon."
        case "zip", "dmg": "Very dense. I'm full."
        case "mov", "mp4": "It wriggled!"
        case "": "A whole folder? For me?"
        default: "I've never smelled a .\(ext) before."
        }
    }
}
