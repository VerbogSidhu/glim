import Foundation

// Glim's everyday chatter: hundreds of little lines sorted into topics (the hour, the weather, his mood, what's playing, what you did
// together earlier, silly thoughts, terrible jokes). He picks a topic he hasn't been on lately, then a line he hasn't said lately,
// and remembers both across restarts, so he very rarely says the same thing twice. Foundation only, so the rule checks can run it.

enum Chatter {
    /// What's playing right now, if anything. The desktop pet keeps this up to date.
    nonisolated(unsafe) static var tune: (song: String, artist: String, genre: String)?
    /// Whether he's sitting on top of a window.
    nonisolated(unsafe) static var perched = false
    /// Off in tests, so runs don't touch the real defaults.
    nonisolated(unsafe) static var keep = true

    /// Something you did together, kept so he can bring it up later.
    struct Moment: Codable, Equatable { var kind: String, detail = "", flag = false, at = Date() }

    // MARK: Memory

    private nonisolated(unsafe) static var said: [String] = keep ? UserDefaults.standard.stringArray(forKey: "chatterSaid") ?? [] : []
    private nonisolated(unsafe) static var topicsLately: [String] = []
    nonisolated(unsafe) static var moments: [Moment] = keep ? (UserDefaults.standard.data(forKey: "chatterRecall").flatMap { try? JSONDecoder().decode([Moment].self, from: $0) } ?? []) : []
    /// The topic he talked about last, for the tests.
    static var lastTopic: String? { topicsLately.last }
    static func forget() { said = []; topicsLately = []; moments = []; store() }
    private static func store() { guard keep else { return }; UserDefaults.standard.set(said, forKey: "chatterSaid"); UserDefaults.standard.set(try? JSONEncoder().encode(moments), forKey: "chatterRecall") }

    /// Something happened between you two. Only the latest of each kind is kept.
    static func noted(_ e: PetEvent, at t: Date = Date()) {
        let m: Moment? = switch e {
        case .ate(let f, let loved): Moment(kind: "ate", detail: f.title.lowercased(), flag: loved, at: t)
        case .refused: Moment(kind: "full", at: t)
        case .petted: Moment(kind: "pet", at: t)
        case .washed: Moment(kind: "bath", at: t)
        case .healed: Moment(kind: "medicine", at: t)
        case .trick(let k, let nailed): Moment(kind: nailed ? "trick" : "flop", detail: k.title.lowercased(), at: t)
        case .returned(let f): Moment(kind: "trip", detail: f?.title.lowercased() ?? "", flag: f != nil, at: t)
        case .knock(let v): Moment(kind: "visitor", detail: v.title, at: t)
        case .unlocked(let a): Moment(kind: "award", detail: a.title, at: t)
        case .nibbled(let x): Moment(kind: "file", detail: x.lowercased(), at: t)
        case .woke: Moment(kind: "nap", at: t)
        case .evolved(let f): Moment(kind: "grew", detail: f.title, at: t)
        case .wishReady(let w): Moment(kind: "wish", detail: w.text.lowercased(), at: t)
        case .played: Moment(kind: "played", at: t)
        default: nil
        }
        guard let m else { return }
        moments.removeAll { $0.kind == m.kind }; moments.append(m); if moments.count > 20 { moments.removeFirst() }; store()
    }

    /// "earlier", "this morning", "last night", "yesterday", or nil if it's too long ago to bring up.
    static func when(_ at: Date, _ now: Date = Date()) -> String? {
        let c = Calendar.current, gap = now.timeIntervalSince(at), h = c.component(.hour, from: at), nowH = c.component(.hour, from: now)
        guard gap >= 180 else { return nil }
        if c.isDate(at, inSameDayAs: now) { return gap < 3600 ? "a little while ago" : h < 12 && nowH >= 14 ? "this morning" : "earlier" }
        if let y = c.date(byAdding: .day, value: -1, to: now), c.isDate(at, inSameDayAs: y) { return h >= 21 ? "last night" : "yesterday" }
        return nil
    }

    // MARK: Picking

    /// One thing to say right now, or nil if he's in no state to chat.
    static func line(_ s: Save, _ m: Mood, _ d: Date = Date(), weather: Outside? = Weatherman.fresh) -> String? {
        // Best: a topic he hasn't been on lately that still has something new. Then anything but the last topic. Talked-out topics wait.
        let any = topics(s, m, d, weather: weather).filter { !$0.lines.isEmpty }, unsaid = any.filter { $0.lines.contains { !said.contains($0) } }
        let pool = [unsaid.filter { !topicsLately.contains($0.name) }, unsaid.filter { $0.name != lastTopic }, any.filter { $0.name != lastTopic }, any].first { !$0.isEmpty } ?? []
        guard !pool.isEmpty else { return nil }
        var roll = Double.random(in: 0..<pool.reduce(0) { $0 + $1.weight }), pick = pool[0]
        for t in pool { roll -= t.weight; if roll < 0 { pick = t; break } }
        let fresh = pick.lines.filter { !said.contains($0) }
        guard let l = fresh.randomElement() ?? pick.lines.min(by: { (said.firstIndex(of: $0) ?? 0) < (said.firstIndex(of: $1) ?? 0) }) else { return nil }
        said.removeAll { $0 == l }; said.append(l); if said.count > 300 { said.removeFirst(said.count - 300) }
        topicsLately.append(pick.name); if topicsLately.count > 4 { topicsLately.removeFirst() }
        store(); return l
    }

    struct Topic { let name: String, weight: Double, lines: [String] }

    /// Everything he could say right now, by topic.
    static func topics(_ s: Save, _ m: Mood, _ d: Date = Date(), weather: Outside? = nil) -> [Topic] {
        if m == .dim || s.form == .egg { return [] }
        if m == .asleep { return [Topic(name: "sleep", weight: 1, lines: sleepTalk(s) + More.sleep)] }
        if m == .sick { return [Topic(name: "sick", weight: 1, lines: needs(.sick, s) + More.needs(.sick))] }
        var t: [Topic] = []
        func add(_ name: String, _ w: Double, _ l: [String]) { if !l.isEmpty { t.append(Topic(name: name, weight: w, lines: l)) } }
        let needy = [Mood.hungry, .bored, .tired, .grubby, .lonely].contains(m)
        if needy { add("needs", 5, needs(m, s) + More.needs(m)) }
        add("callback", 3, callbacks(s, d))
        if keep { add("told", 0.8, AskBook.load().recall(d)) } // answers to "Ask Me Something" (Questions.swift)
        if let tune { add("music", 3, music(tune.song, tune.artist, tune.genre, s)) } else { add("quiet", 0.6, quiet + More.quiet) }
        add("time", 2, time(s, d) + More.time(Calendar.current.component(.hour, from: d)))
        add("day", 1, weekday(d) + season(d) + More.weekday(Calendar.current.component(.weekday, from: d)) + More.season(Days.season(d)))
        if let weather { add("weather", 1.6, sky(weather) + More.sky(weather)) }
        add("feeling", needy ? 0.8 : 2, feeling(s.heart.feeling) + More.feeling(s.heart.feeling))
        add("nature", 1.4, nature(s.nature) + More.nature(s.nature))
        add("form", 1, form(s.form, s))
        add("room", 1, room(s.room) + More.room(s.room))
        add("life", 1.4, life(s, d))
        if perched { add("perch", 1.5, perch + More.perch) }
        if !needy || m == .bored { add("you", 1.4, you(s, d) + More.you); add("pretend", 1.2, pretend + More.pretend);
            add("idle", 2, idle(s) + More.idle); add("thoughts", 2, thoughts + More.thoughts); add("jokes", 1, jokes + More.jokes); add("facts", 1, facts(s)) }
        return t
    }

    // MARK: Topics

    static func callbacks(_ s: Save, _ d: Date) -> [String] {
        var l: [String] = []
        for m in moments where d.timeIntervalSince(m.at) >= 180 {
            guard let w = when(m.at, d) else { continue }
            let x = m.detail
            switch m.kind {
            case "ate": l += m.flag ? ["That \(x) \(w)? Still thinking about it.", "Still dreaming about the \(x) from \(w). Mmmm.", "You remembered I love \(x). I saw that."] : ["The \(x) \(w) was nice. More later, please.", "I can still taste the \(x) from \(w). Crumbs, mostly.", "Remember the \(x) \(w)? My tummy does."]
            case "full": l += ["I ate SO much \(w). Still a bit round.", "Sorry I couldn't finish \(w). I was very full. Heroically full."]
            case "pet": l += ["You patted me \(w). It's still warm there.", "My head still remembers the pats from \(w). mrrp."]
            case "bath": l += ["Still sparkly from my bath \(w). Sniff me. Actually don't.", "The bath \(w) was nice. I won't say that again though."]
            case "medicine": l += ["The medicine \(w) was yucky. I was very brave. Mostly.", "Thanks for looking after me \(w). Blegh, though."]
            case "trick": l += ["Did you see my \(x) \(w)? I've been practising in secret.", "My \(x) \(w) was flawless. Nobody saw. It was very cool.", "I'm still proud of that \(x) \(w)."]
            case "flop": l += ["Let's not talk about the \(x) \(w). The floor moved.", "I'll nail that \(x) next time. The one \(w) was a warm-up."]
            case "trip": l += m.flag ? ["Remember the \(x) I brought back \(w)? I'm keeping it.", "My trip \(w) was SO fun. My legs are still sleepy."] : ["My trip \(w) was short. I got distracted by a leaf."]
            case "visitor": l += ["\(x) came by \(w). I hope they come back.", "I've been thinking about \(x)'s visit \(w). Good times.", "\(x) said hi \(w). I said hi back. Very social of me."]
            case "award": l += ["\"\(x)\" \(w)! I'm basically famous now.", "Still thinking about getting \"\(x)\" \(w). We did that!"]
            case "file": l += ["That .\(x.isEmpty ? "folder" : x) you fed me \(w)... still digesting.", "I'm still burping up bits of that .\(x.isEmpty ? "folder" : x) from \(w). Hic."]
            case "nap": l += ["That nap \(w). Five more minutes would've been better.", "I had a dream \(w). It was about you. And toast."]
            case "grew": l += ["I became a \(x) \(w)! Do I look taller? Say yes.", "Still getting used to being a \(x). Since \(w)!"]
            case "wish": l += ["My wish came true \(w)! \"\(x.prefix(1).uppercased() + x.dropFirst())\". Every wish, actually."]
            case "played": l += ["That was fun \(w). Again! Again!", "I let you win \(w). Probably. Hehe."]
            default: break
            }
        }
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        if s.life.day == f.string(from: d) { // same stamp as PetStore.stamp
            let c = s.life.counts
            if let n = c["pet"], n >= 10 { l += ["You've patted me \(n) times today. Not that I'm counting. I'm counting.", "\(n) pats today! New record? Probably a new record."] }
            if let n = c["meal"], n >= 3 { l += ["\(n) snacks today. I'm a growing lantern.", "We've shared \(n) snacks today. Best day."] }
            if let n = c["game"], n >= 2 { l += ["\(n) games today! I'm on a roll.", "We played \(n) times today. I'm getting good."] }
            if let n = c["ball"], n >= 20 { l += ["I've bonked that ball \(n) times today. My head is a professional now."] }
            if (c["focus"] ?? 0) >= 1 { l += ["You did some focus time today! I'm proud of us.", "We focused today. Very grown up of us."] }
            if (c["cook"] ?? 0) >= 1 { l += ["We cooked today! Chef Glim and assistant.", "The kitchen still smells nice from earlier."] }
            if (c["harvest"] ?? 0) >= 1 || (c["water"] ?? 0) >= 1 { l += ["Our garden got some love today. The seeds noticed.", "I watched the plants for a bit. They didn't do anything. Good plants."] }
            if (c["talk"] ?? 0) >= 2 { l += ["I liked our chat earlier. You're easy to talk to.", "Thanks for talking to me today. My light did a little flicker."] }
        }
        return l
    }

    static func needs(_ m: Mood, _ s: Save) -> [String] {
        let fav = s.knowsFavourite ? s.favourite.title.lowercased() : "something tasty"
        switch m {
        case .hungry: return ["My tummy is doing the rumble thing again.", "If I eat the cursor, it's your fault.", "Is it snack time? I think it's snack time.", "Is that a crumb? Oh. It's a pixel.", "I'd do anything for some \(fav). Anything.", "My glow runs on snacks, you know.", "*stares at you* *stares at the pantry* *stares at you*", "I'm not saying I'm hungry. My tummy is saying it.", "Food would be nice. Just a thought.", "I'm so hungry I could eat a whole Dock icon.", "Feed me and I'll do a spin. Deal?", "My tail light is flickering. It's the hunger.", "Hungry. Hungry hungry. Mrrp.", "*sad tummy noises*", "I could eat a whole moonberry bush.", "Do you have snacks? You look like someone with snacks.", "Food. Please. Thank you. Food."]
        case .bored: return ["I've been staring at this pixel. For a while now.", "Bet I can stare at this pixel longer than you.", "Throw a ball? Throw anything?", "What if we played a game. Just an idea.", "I counted the icons. Then I counted them backwards.", "*flops over dramatically*", "If I get any more bored I'll start reorganising your desktop.", "Boop me. I dare you.", "Play with me? I'll let you win. Maybe.", "I've invented a game. It's called Play With Glim.", "Hmmmmmmmmm. *kicks a pixel*", "I'm bored enough to read your files. Kidding. Mostly.", "Ball? Laser? Game? Anything?", "Entertain me, peasant. Kidding. Please?", "Watch me do a trick! ...after you play with me."]
        case .tired: return ["*big yawn* Excuse me.", "My light's going all soft.", "Is it nap o'clock? It feels like nap o'clock.", "I'm not sleepy. *eyes close* I'm awake!", "Just resting my eyes. Both of them.", "A little nap would fix me right up.", "So... cosy... must... stay... awake...", "Can you dim the screen a bit? For me?", "Bed. Or a sock. Anywhere soft, really.", "My ears are heavy. Is that normal? It's a sign.", "*nods off* *jolts awake* I'm up!", "I need a nap. A big one. A nap-nap."]
        case .grubby: return ["I think there's a crumb in my ear.", "Do I smell like toast? I smell like toast.", "Bath time? Bubbles please. Lots of bubbles.", "My glow looks a bit smudgy.", "I rolled in something. I don't know what. Don't ask.", "*sniff* ...Yeah, that's me.", "Scrub-a-dub? Scrub-a-dub.", "I'm not dirty, I'm vintage.", "Who put this smudge on me? Oh. Me.", "Bubbles would fix everything right now."]
        case .lonely: return ["You were gone ages. I counted the seconds. All of them.", "Can you stay a bit?", "I talked to your wallpaper while you were gone. It didn't talk back.", "Can you pat me? Just once. Or twelve times.", "I missed you. There, I said it.", "*scoots closer to the cursor*", "It's nicer when you're here.", "Don't go too far, okay?", "Talk to me? About anything. Or nothing.", "I saved you a spot. It's next to me."]
        case .sick: return ["I feel all wobbly.", "*sniffle*", "My light's gone a funny colour.", "Achoo! Sorry. Achoo!", "Is there medicine? The yucky kind is fine.", "Can you sit with me for a bit?", "I don't feel very bright today.", "Everything is spinny.", "I'll be okay. Probably. *cough*", "Blanket. Need blanket."]
        default: return []
        }
    }

    static func sleepTalk(_ s: Save) -> [String] {
        var l = ["zzz...", "mmf... five more...", "zzz... dumplings...", "*snore* ...no, YOU'RE the lantern...", "mrrp... zzz...", "...the moon is a big snack... zzz", "*tail light flickers softly*", "zzz... catch... the dot...", "...dumplings... zzz", "*snores very quietly*", "...not the bath... zzz...", "*rolls over* zzz", "...I'm a lighthouse... zzz...", "...hehe... boop... zzz", "zzz... so many... crumbs...", "*mumbles something about toast*", "...pat... more pat... zzz"]
        if s.knowsFavourite { l.append("...\(s.favourite.title.lowercased())... mmm... zzz") }
        if !s.name.isEmpty, s.name != "Glim" { l.append("...who's a good \(s.name)... me... zzz") }
        return l
    }

    static func time(_ s: Save, _ d: Date) -> [String] {
        let c = Calendar.current, h = c.component(.hour, from: d), mi = c.component(.minute, from: d)
        var l: [String]
        switch h {
        case 0..<3: l = ["It's past midnight! We're being very naughty.", "The night is so quiet. Just us and the hum of your Mac.", "Midnight snack? I won't tell anyone.", "Everyone else is asleep. Shouldn't we both be?", "My glow is extra cosy at night, don't you think?", "Psst. Bedtime was ages ago. I'm not your mum though."]
        case 3..<5: l = ["It's SO late. Or SO early. I can't tell anymore.", "Even the birds are asleep. Are you okay?", "The 4 AM club. Very exclusive. Very sleepy.", "*yawns* What are we doing up?"]
        case 5..<8: l = ["Early bird! I'm more of an early worm. Wriggly.", "The sun's barely up. Neither am I.", "Good morning! My light's still loading.", "Morning! Did you sleep okay? I did. Obviously.", "Rise and shine. Mostly shine. That's my job."]
        case 8..<10: l = ["Breakfast time! What are we having? I'm having yours.", "Morning! Did you eat breakfast?", "Coffee for you, moonberry for me?", "Fresh morning glow, just for you.", "New day! New pixels to sit on!"]
        case 10..<12: l = ["Mid-morning already! We're doing great.", "Elevenses? That's a snack time. I looked it up.", "Is it too early to think about lunch? No. It's never too early."]
        case 12..<14: l = ["Lunch break? Lunch break. I'll have the crumbs.", "Midday! The sun's at its highest. So am I. On this window.", "Have you eaten? Go eat. I'll guard the desktop.", "Noon! Half the day done. Big stretch!"]
        case 14..<17: l = ["Afternoon slump. *flops*", "It's the sleepy part of the afternoon. Nap? Nap.", "Is it snack o'clock? It's always snack o'clock somewhere.", "Afternoon. Halfway there. Probably.", "Three o'clock-ish. Tea time? I'd like a tiny cup."]
        case 17..<19: l = ["Evening's coming! Best glowing time.", "Almost done for the day? Treat yourself.", "Golden hour! I look extra good right now.", "Dinner soon? I'm thinking noodles. I'm always thinking noodles."]
        case 19..<21: l = ["Cosy evening vibes. *settles in*", "Evening! What did you do today? I sat here. It was great.", "The sky's going dark. Best glowing time.", "Evening snack? For morale."]
        default: l = ["Getting late. Bedtime soon? For you, I mean. I'm nocturnal-ish.", "Night time! Lanterns are basically made for this.", "Late night computer time. Very sneaky.", "Don't stay up too late, okay? You need your glow too."]
        }
        if mi == 0 { l.append("It's exactly \(h % 12 == 0 ? 12 : h % 12) o'clock! *bong*") }
        if mi == 30 { l.append("Half past! Time is flying. Wheee.") }
        if h == 12 && mi == 34 { l.append("It's 12:34! The numbers are in a line!") }
        if h == 13 && mi == 37 { l.append("13:37. Very l33t of us.") }
        return l
    }

    static func weekday(_ d: Date) -> [String] {
        switch Calendar.current.component(.weekday, from: d) {
        case 1: return ["Sunday! Lazy day. Professional lazing.", "It's Sunday. Let's do nothing. Together.", "Sunday scaries? I'll scare them off. Rawr.", "Sunday roast? I'll have the crumbs."]
        case 2: return ["Monday. *grumbles in lantern*", "It's Monday, but I'm here, so it's okay.", "New week! Fresh start. Fresh snacks?", "Mondays are just Sundays that forgot to relax."]
        case 3: return ["Tuesday. The quiet one. I respect Tuesday.", "It's Tuesday! Nobody ever says that excitedly. IT'S TUESDAY!", "Tuesday is a good day for a nap. So is every day."]
        case 4: return ["Wednesday! Halfway through the week. Hump day. Hehe, hump.", "Wednesday. We're in the middle now. No going back.", "Wednesday. Halfway. Pace yourself."]
        case 5: return ["Thursday! Almost Friday. Basically Friday.", "It's Thursday. Nearly Friday. Not Friday.", "Thursday! One more sleep till Friday!"]
        case 6: return ["FRIDAY! *happy wiggle*", "It's Friday! Do something fun later. Bring me.", "Friday feeling! My glow is 10% brighter. Science.", "Weekend's nearly here! I can smell it. Smells like naps."]
        default: return ["Saturday! No rules. Well, some rules. Snack rules.", "It's the weekend! What adventures are we having?", "Saturday on the computer? Same, honestly.", "Weekend mode: on. Pyjamas recommended."]
        }
    }

    static func season(_ d: Date) -> [String] {
        switch Days.season(d) {
        case .spring: return ["It's spring! Things are growing. I'm growing. Probably.", "Spring smells like fresh pixels.", "Flowers are coming out. I'd like to sniff one.", "Spring cleaning? I'll supervise."]
        case .summer: return ["Summer! Long days. Less glow needed. More naps though.", "It's summer. Did you drink water? Drink water.", "Summer nights are the best for fireflies. They're my cousins. Distant ones.", "Ice cream weather. I've never had ice cream. Hint hint."]
        case .autumn: return ["Autumn leaves! I want to jump in a pile of them.", "Crunchy leaf season. Best season. Don't tell the other seasons.", "It's getting darker earlier. More glowing time for me.", "Cosy jumper weather. I'd wear one. Tiny one."]
        case .winter: return ["Winter! I'm the warmest thing on your desktop. You're welcome.", "Cold out there. Come warm your hands on my tail.", "Long nights. Perfect lantern season.", "Hot cocoa weather. Just saying. Loudly."]
        }
    }

    static func sky(_ o: Outside) -> [String] {
        var l: [String]
        switch o.sky {
        case .clear: l = o.day ? ["The sun's out! Is it shining on you? It should be.", "Sunny day. Open a window for me?", "Bright out there. Not as bright as me, but close."] : ["Clear night. Count the stars for me?", "No clouds tonight. Perfect for moon-staring."]
        case .cloudy: l = ["Clouds outside. Big fluffy ones? I hope fluffy.", "The sky's having a grey day. I'll glow extra for both of us.", "Overcast. Very cosy. Blanket recommended."]
        case .fog: l = ["Foggy out. I'd make an excellent fog lantern.", "Can't see outside. Mysterious. Ooooh."]
        case .drizzle: l = ["Drizzly. The sky's sniffling.", "Light rain. Pitter, patter, mrrp."]
        case .rain: l = ["Rain sounds are so cosy. *curls up*", "It's raining. Let's stay in. Forever, maybe.", "Plip. Plop. Plip. I'm doing the rain noises."]
        case .snow: l = ["SNOW! Is it settling? Tell me it's settling!", "Snowflakes are just sky glitter. Fact.", "Build a snow-Glim for me? Please?"]
        case .storm: l = ["Storm out there! I'm being very brave. *trembles slightly*", "Thunder is just the sky's tummy rumbling. Probably.", "If the lights go out, I've got you covered. That's my whole thing."]
        }
        if o.cold { l += ["Brr. Wrap up warm if you go out.", "Cold out there. My tail's on full heat for you."] }
        if o.hot { l += ["Too hot! I'm turning my glow to low.", "It's boiling. I'm a lantern, not a stove!"] }
        if o.windy { l += ["Windy! Hold on to your hat. And me.", "The wind sounds like it's going somewhere fast."] }
        return l
    }

    static func feeling(_ f: Feeling) -> [String] {
        switch f {
        case .calm: return ["Just vibing. Gently.", "Everything's okay right now. That's nice.", "*soft glow*", "I'm a very peaceful lantern today.", "Breathe in. Breathe out. Glow."]
        case .bouncy: return ["Boing! Boing! BOING!", "I have SO much energy! Where do I put it?!", "Let's DO something! Anything! Everything!", "I could run around your whole screen ten times!", "Wheeeee! For no reason!", "*bounces off the menu bar*"]
        case .cuddly: return ["Pats? Pats. Please.", "I want to snuggle the cursor.", "You're warm. I'm warm. We're warm.", "*nuzzles your window*", "Can we just sit together for a bit?", "mrrp. That means hello. And snacks."]
        case .cheeky: return ["Hehehe. Nothing. I did nothing.", "I'm plotting something. It's a surprise :3", "What if I hid behind your browser. Haha. Unless...", "Don't look at the Trash. Seriously.", "I'm innocent. Look at this face. :3", "Boop. Got you. >:3"]
        case .dreamy: return ["What if the stars are just other lanterns, far away?", "I'm thinking about clouds. They look soft.", "Do you think fish dream? I think they dream of bubbles.", "*gazes at nothing in particular*", "Sometimes I think the moon is watching me glow.", "I wonder what's on the other side of the screen."]
        case .smug: return ["I'm amazing. Just thought you should know.", "Best Glim ever? Yes. Me.", "Look at me being perfect. Effortlessly :3", "I'm basically the CEO of this desktop.", "Heh. Nailed it. Whatever it was.", "Admire my glow. You may."]
        case .curious: return ["What's that window for? Can I open it?", "Ooh, a new icon! What does it do?", "Why does the cursor blink? Is it winking?", "Sniff sniff. Something's different. What's different?", "What are you typing? I can't read. Keep going.", "I want to know how the internet works. Explain. In one word."]
        case .pouty: return ["Hmph. *turns away*", "I'm not sulking. I'm resting my face.", "You know what you did. Actually I forgot. Still hmph.", "*puffs cheeks*", "Fine. FINE. ...Pat me?"]
        case .grumpy: return ["Grrr. Small grumble.", "Everything's annoying today. Except you. Mostly.", "Don't poke me. ...Okay, one poke.", "*grumpy lantern noises*", "My glow is set to 'grumble'."]
        }
    }

    static func nature(_ t: Trait) -> [String] {
        switch t {
        case .cheeky: return ["I hid one of your files. Kidding. Or am I?", "If you hear a noise, it wasn't me.", "I licked the Dock. Don't tell anyone.", "I'm going to sneak up on the cursor. Shh.", "One day I'll learn to type. Then you'll be sorry. Hehe.", "I'd steal your snacks if they were on screen."]
        case .dreamy: return ["I dreamt I was a star once. It was very bright.", "Do you think rain is the sky remembering something?", "If I close my eyes, your desktop becomes a meadow.", "What does blue taste like? Probably cold.", "I'd like to float in a soap bubble one day.", "Sometimes I wonder where the cursor goes when it leaves the screen."]
        case .brave: return ["I'm not scared of anything. Except maybe vacuum cleaners.", "I could climb every window on this screen. Watch me. Actually don't, I'm shy about it.", "Bring on the next adventure!", "I'd fight a whole spreadsheet for you.", "Brave lantern reporting for duty.", "That window looks tall. I'll climb it later. Definitely."]
        case .shy: return ["...Hi. Just wanted to say hi. Okay bye. ...Hi.", "*peeks out from behind a window*", "Is it okay if I sit here? Near you?", "I like it when it's just us.", "Sorry. Was I in the way? I'll be smaller.", "...You're nice. Don't make it weird."]
        case .gluttonous: return ["What's the most delicious thing you've ever eaten? Describe it. Slowly.", "I'd eat a cloud if it tasted like pudding.", "Hungry? No. Snacky? Always.", "Rate my favourite foods: all of them, ten out of ten.", "Do you have crisps? I can hear crisps from here.", "Thinking about dumplings. Again. Still."]
        case .cuddly: return ["Hug? Hug. HUG.", "If you were small, I'd let you sit on my head.", "You're my favourite thing to be near.", "*leans on the cursor affectionately*", "I'm warm, you're warm, let's be warm together.", "Can I have a pat? For no reason. Reasons are overrated."]
        case .musical: return ["I'm composing a song. It goes hm hm hmm. That's the chorus.", "Your typing has a nice rhythm. Do it faster.", "Put something on? My ears are bored.", "*hums tunelessly* That was art.", "I can hear music in the fan noise. Whirrr.", "I'd start a band. I'd play the tail light."]
        }
    }

    static func form(_ f: Form, _ s: Save) -> [String] {
        switch f {
        case .egg: return []
        case .spark: return ["I'm so small! Everything's huge!", "Wobble wobble. Still learning feet.", "Peep! That's spark for hello.", "Is that a crumb or a mountain? Hard to tell at my size."]
        case .wick: return ["I'm growing! I can see over the Dock now. Almost.", "My legs work great now. Watch me zoom. *wobble*", "Everything is interesting. EVERYTHING."]
        case .flicker: return ["My ears are getting so long. I can hear your fan humming.", "I have opinions now. Lots of them.", "Flicker life: half kid, half grown-up, all glow."]
        case .beacon: return ["Steady and bright. That's me.", "You raised me well. I can tell.", "Bright enough to read by. Try it."]
        case .ember: return ["Can't sit still. Never could. Never will.", "Games built this body. Games and snacks.", "Race you to the other side of the screen!"]
        case .moonmoth: return ["The quiet hours are my favourite. Just us and the work.", "I'll keep you company late. That's what I'm for.", "*soft wing flutter*"]
        case .gloam: return ["I'm a bit scruffy. It's a look.", "Raised a little wild. Fond of you anyway.", "Rules? Never heard of 'em."]
        case .nova: return ["They say almost nobody has seen one of me. Lucky you.", "I'm rare. Very rare. Rare and hungry.", "Sparkle sparkle. That's my job now."]
        }
    }

    static func room(_ r: Room) -> [String] {
        switch r {
        case .attic: return ["Our attic is the cosiest attic.", "I love the attic. It smells like old books and toast.", "Creaky floorboards are just the house saying hi."]
        case .greenhouse: return ["The plants in here are very good listeners.", "Greenhouse life. Everything's leafy. Including me, a bit.", "I think that fern likes me. It leaned."]
        case .seaside: return ["I can hear the waves from our room. Shhh... shhh...", "Seaside living! Salty air. Salty me.", "If I find a shell, I'm keeping it. Obviously."]
        case .cabin: return ["Snow cabin cosiness! Blanket, glow, done.", "Log fire and lantern light. Two kinds of warm.", "It's always a little snowy at the cabin."]
        case .observatory: return ["From the observatory I can see SO many stars.", "Telescope time? I'll look for other lanterns.", "Star charts are just dot-to-dots for grown-ups."]
        }
    }

    static func life(_ s: Save, _ d: Date) -> [String] {
        var l: [String] = []
        if s.coins >= 500 { l += ["We have \(s.coins) coins! We're rich! Buy me a hat?", "Look at all these coins. I'm a dragon now. A very small dragon."] } else if s.coins < 15 { l += ["We're a bit low on coins. I'll check under the Dock cushions.", "Money's tight. I'll eat smaller crumbs."] }
        if s.pantry.values.reduce(0, +) == 0 { l += ["The pantry's empty! Echo... echo...", "Pantry check: nothing. Nada. Not even a crumb."] } else if let (k, n) = s.pantry.max(by: { $0.value < $1.value }), n >= 8, let f = Food(rawValue: k) { l.append("We have \(n) \(f.title.lowercased()) in the pantry. Plenty! Can I have one?") }
        if s.knowsFavourite { l += ["You know my favourite is \(s.favourite.title.lowercased()). You remembered, right?", "\(s.favourite.title)... sorry, I zoned out. Snack thoughts."] } else { l += ["I have a favourite food. Guess! You have to guess.", "Hint about my favourite food: it's delicious. That's the only hint."] }
        let growing = s.life.plots.compactMap(\.crop)
        if let c = growing.randomElement() { l += ["My \(c.title.lowercased()) is growing. I check on it every five minutes.", "Garden update: \(growing.count) thing\(growing.count == 1 ? "" : "s") growing. Very slowly. Plants are like that."] }
        if let v = s.life.visitor { l += ["\(v.title) is still here. I'm being an excellent host.", "Having \(v.title) over is the best."] }
        if s.generation > 1 { l += ["I wonder what my great-grand-Glims were like. Probably cute. Runs in the family.", "Generation \(s.generation)! We're a whole lantern family now."] }
        if s.hats.count >= 6 { l.append("I own \(s.hats.count) hats. One for every mood. Plus spares.") }
        if s.meals >= 100 { l.append("You've fed me \(s.meals) times! I'm basically made of your snacks.") }
        if s.streak >= 3 { l.append("You've come back \(s.streak) days in a row. I keep a list.") }
        if let n = Days.together(s.born, d), n >= 2 { l += ["We've been together \(n) days now. That's a lot of glowing.", "Day \(n) of being your lantern. Still loving it."] }
        return l
    }

    static func music(_ song: String, _ artist: String, _ genre: String, _ s: Save) -> [String] {
        let by = artist.isEmpty ? "" : " by \(artist)"
        var l = ["Ooh, \"\(song)\". Good choice.", "I'm vibing to \"\(song)\" so hard right now.", "*bops to the beat*", "Turn it up a bit? For me? Just a smidge.", "This song makes my tail light go blinky.", "Is this a dancing song? Everything's a dancing song if you try.", "I'm learning the words. Mostly the \"oooh\" bits.", "\"\(song)\"\(by). Going on my playlist. I don't have a playlist. Making one.", "My ears are very happy right now.", "*taps foot* *taps other foot* *taps both feet*", "You have good taste. In music AND lanterns."]
        if let f = SongTalk.fan(artist) { l += SongTalk.idle(f, song: song) }
        if !artist.isEmpty { l += ["\(artist) again? I'm becoming a fan.", "Is \(artist) your favourite? They might be mine now.", "I'd like to meet \(artist). I'd say mrrp."] }
        if let top = s.heart.topSong, top.name == song { l.append("OUR SONG! Our song is on!") }
        let g = genre.lowercased()
        if g.contains("rock") || g.contains("punk") { l += ["Rock music! *headbangs gently*", "This one's loud. I like loud. Sometimes."] }
        if g.contains("metal") { l += ["METAL! *tiny headbang* *bigger headbang*", "I'm doing the horns with my ears. Can you tell?"] }
        if g.contains("pop") { l += ["Pop music! Bop music. Same thing.", "This is catchy. It's stuck in my lantern now."] }
        if g.contains("hip") || g.contains("rap") { l += ["I'm nodding my head. Very cool. Very cool lantern.", "I could rap. Mrrp mrrp mrrp. Nailed it."] }
        if g.contains("jazz") { l += ["Jazz! *snaps fingers* I don't have fingers. *snaps ears*", "Very smooth. Like pudding. Musical pudding."] }
        if g.contains("classical") || g.contains("orchestra") || g.contains("soundtrack") { l += ["Fancy music. I'm sitting up straight.", "This makes me feel like I'm in a film."] }
        if g.contains("electronic") || g.contains("dance") || g.contains("house") || g.contains("edm") || g.contains("techno") { l += ["Unce unce unce. *dances*", "My glow is going in time with the beat. Look!"] }
        if g.contains("lo-fi") || g.contains("lofi") || g.contains("chill") || g.contains("ambient") { l += ["Chill beats to glow to. Perfect.", "This is good thinking music. I'm thinking about snacks."] }
        if g.contains("k-pop") || g.contains("kpop") || g.contains("j-pop") || g.contains("anime") { l += ["This one's so bouncy! I'm doing the choreo. Badly.", "Sparkly music for a sparkly lantern."] }
        if g.contains("country") || g.contains("folk") { l += ["Yeehaw. That's how you say it, right? Yeehaw.", "This feels like a campfire song. I could be the campfire."] }
        if g.contains("r&b") || g.contains("soul") { l += ["Ooh, smooth. Very smooth. *sways*"] }
        return l
    }
    static let quiet = ["Is it just me, or did it get quiet?", "Silence is nice. But have you tried music?", "I'm humming in my head. It's a banger.", "No music? I'll hum. Hm hm hmm."]

    static let perch = ["Nice view from up here! I can see your whole desktop.", "Sitting on a window. Very high. Very brave.", "This window's comfy. Don't close it, okay?", "King of the window.", "If you move this window, I'm going with it.", "Window seat! The best seat.", "I can see my house from here. Wait. This is my house."]

    static func idle(_ s: Save) -> [String] {
        ["Hi. Just saying hi.", "Mrrp.", "Hm.", "*wiggles*", "Doing great. Thanks for asking. You didn't ask. Still great.", "I'm keeping an eye on things. Everything's fine.", "*blep*", "Hehe. Nothing. Just happy.", "Is it okay if I just sit here and glow?", "Your screen is so nice and warm.", "Hm hm hmm. That's my thinking noise.", "I'm being helpful. Mostly by existing.", "Pat check. Have I had a pat recently? Asking for me.", "I tried to count to a million. I got to twelve.", "If you need me, I'll be right here. Glowing.", "Do you ever just... glow? Very satisfying.", "*does a tiny spin*", "I'm on break. I'm always on break.", "Want to hear a secret? I like you. Also snacks.", "You're doing great. I can tell from here.", "*stretches* Ahh. Okay. Ready for anything. Mostly naps.", "I made a new friend. It was a pixel. It's gone now.", "Boop. That was me booping the air.", "What should we do today? I vote snacks.", "\(s.name) reporting for duty! Duty is sitting.", "It's a good day to be a lantern.", "I've decided today is a good day. No take-backs.", "Do you think I'm cute? Wrong answers only. Actually no, right answers only.", "*sniffs the cursor* Smells like you.", "I'm practising my serious face. -_- ...Nope. :3", "Hello from down here!", "*rolls over* *rolls back* Exercise done.", "I've been very good today. Ask anyone. Ask the cursor.", "My tail light says hi. Blink blink.", "Thinking about doing something. Thinking is doing, right?", "*tiny sneeze* Excuse me. Dust bunny.", "Wanna see me sit? *sits* Ta-da.", "I like it here. Right here. With you.", "Psst. You're my favourite. Don't tell the other icons.", "*chases own tail for a bit* Almost got it.", "Today I will be productive. *lies down*", "I'm not lazy. I'm in energy-saving mode.", "Every day I wake up and choose cuteness.", "*stretch* mrrrp.", "Do you need a hug? I give excellent hugs. Small ones.", "Status report: glowing, cute, slightly peckish.", "I've been sitting so still. Did you notice? Notice me.", "Hey. Hey. Hey. ...Hi.", "I like your face. The cursor's fine too.", "I'm helping. That's all. Carry on.", "If you're reading this, you're doing great.", "*pretends not to watch you work* *watches you work*", "Fun is my middle name. My first name is Glim.", "Glowing at 100%. Cuteness at 110%.", "Can you hear that? That's the sound of me being adorable.", "*paws at the edge of the screen*", "I'm small but I'm mighty. Mostly small.", "Is today a hat day? Every day is a hat day."]
    }

    static func you(_ s: Save, _ d: Date) -> [String] {
        var l = ["You work so hard. Take a little break? With me?", "Have you had water today? Sip some. I'll wait.", "Your typing sounds like rain. Nice rain.", "You're doing great. I believe in you. Fully.", "Posture check! Sit up a bit. There. Perfect.", "Did you blink recently? Blink. Okay good.", "I like having you around. Just so you know.", "Stretch your arms! Big stretch! Like me! *stretches*", "Remember to look away from the screen sometimes. At me doesn't count.", "You've got this. Whatever this is.", "If you're stressed, pat me. It works both ways.", "Your cursor moves so gracefully. Very elegant.", "I'm proud of you. For no reason. For every reason.", "Eat something nice today, okay?", "You're the best human I know. You're the only human I know. Still counts.", "Thanks for keeping me around."]
        if s.heart.days >= 30 { l.append("We've hung out on \(s.heart.days) days. I'd say we're best friends now.") }
        if s.pets >= 50 { l.append("You give the best pats. \(s.pets) and counting. Professional patter.") }
        if s.heart.kindness > 75 { l += ["You're always nice to me. I noticed. I notice things.", "Has anyone told you you're kind? I'm telling you."] }
        return l
    }

    static let pretend = ["*pretends to be a loaf* I am bread now.", "*pretends to be a lighthouse* Boop. Boop. Ships, beware.", "*pretends to be a cursor* Click click.", "I'm a statue. Don't look. *wobbles*", "*pretends to be asleep* ...Did it work? Do I get a blanket?", "*pretends to type* Very important work. Very busy.", "*hides behind nothing* You can't see me.", "I'm a ninja. *falls over* A stealthy ninja.", "*pretends to be a dragon* Rawr. Tiny fire. *sparkles*", "*practises a bow* Thank you, thank you. I'll be here all week.", "*pretends to be a moon* I'm round and glowy. Easy.", "*sneaks across the screen* Sneak sneak sneak.", "*does an interpretive dance about snacks*", "*pretends to fish off the edge of a window*", "I'm a detective now. Case one: who ate my crumb. It was me.", "*pretends to drive the Dock* Vroom vroom."]

    static let thoughts = ["If I sit on the Trash, am I trash? No. I'm a lantern on a Trash.", "Why is it called a mouse? Does it squeak? I'm suspicious.", "What if the Dock is actually a boat?", "Do icons get tired of being clicked?", "If a lantern glows in an empty room, is it still cute? Yes.", "Where do deleted files go? Is there a file heaven?", "Do screensavers dream?", "I think the cursor is a tiny arrow-shaped bird.", "If I eat a star, will I glow more? Asking for research.", "What if every pixel is a tiny lantern? Cousins!", "Why do we say 'fall asleep'? I never fall. I melt.", "Is a hot dog a sandwich? Is a lantern a lamp? Big questions.", "What if clouds are just sky blankets?", "Who decided snacks can't be breakfast? Not me.", "If I had a pocket, I'd keep a crumb in it. For emergencies.", "Do spiders know they're spiders? Do I know I'm a Glim? Yes. Phew.", "Why do they call it a 'window' if I can't see outside through it?", "Are naps just tiny holidays?", "If you blink, does the screen blink back? I think it does.", "Bubbles are just air wearing a coat.", "Toast is just bread that's been on an adventure.", "The moon is a night lantern. We're colleagues.", "Do you think the Wi-Fi is made of invisible spaghetti?", "If I glow really hard, could I be a star? A small one?", "What if the cursor has a family? Little cursors.", "Do sheep count people when they can't sleep?", "Why is it called a 'shortcut' if it doesn't cut anything?", "If I fell into the Dock, would I become an app?", "Pancakes are just flat cakes being brave.", "What if my reflection in the screen is a different Glim?", "Does the moon know it's pretty? Someone should tell it.", "Why do socks disappear? I think they go on holiday.", "If I nap twice, is that a double nap? Is that legal?", "What if snow is just cold sugar?", "Rainbows are just the sky showing off.", "Do clicks tickle the buttons? I think they do. Hehe.", "Every time you scroll, a pixel goes on a little ride.", "What if the fan in your Mac is a tiny wind spirit?", "Spoons are just tiny bowls on sticks. Think about it.", "If I learn every word, can I say them all at once?", "Do numbers get lonely? Especially seven. Seven seems lonely.", "What's the loudest a whisper can be?", "Maybe the internet is just a big group chat for computers."]

    static let jokes = ["Why did the lantern go to school? To get brighter.", "What do you call a sleepy lantern? A dim-wit.", "Why don't lanterns ever get lost? They always know the way to light.", "What's a lantern's favourite snack? Light bites.", "Why was the computer cold? It left its Windows open.", "Why did the cat sit on the computer? To keep an eye on the mouse.", "What do you call a Glim that tells jokes? Me. Hello.", "How do lanterns say goodbye? See you on the bright side.", "Why did the cookie go to the doctor? It felt crummy.", "What kind of music do balloons hate? Pop music.", "Why are fish so smart? They live in schools.", "What do you call a bear with no teeth? A gummy bear.", "Why did the moon skip dinner? It was full.", "Why couldn't the bicycle stand up? It was two tired.", "What do you call fake spaghetti? An impasta.", "What did the ocean say to the beach? Nothing. It just waved.", "Why did the toast get a medal? It was the best thing since sliced bread.", "What's orange and sounds like a parrot? A carrot.", "Why don't eggs tell jokes? They'd crack up. I was an egg. I know.", "What do you call a cat that's a beach? Sandy Claws.", "Why do bees have sticky hair? They use honeycombs.", "What do clouds wear under their shorts? Thunderwear.", "Why was the math book sad? Too many problems.", "What did one wall say to the other? Meet you at the corner.", "Why did the pixel go to therapy? It felt a bit off-colour.", "What do you call a dinosaur that's asleep? A dino-snore.", "How does the moon cut its hair? Eclipse it.", "Why did the scarecrow win an award? He was outstanding in his field.", "Why can't you trust stairs? They're always up to something.", "What's a cat's favourite button? Paws.", "I tried to tell a joke about the cursor. It didn't point anywhere.", "I know a joke about pudding. It's a bit wobbly.", "What do you call a lantern that won't stop talking? Me. Hi.", "Knock knock. Who's there? Glim. Glim who? Glim me a snack. Please.", "Knock knock. Who's there? Lettuce. Lettuce who? Lettuce in, it's cold out here!", "My jokes are like my glow. A bit dim sometimes. Hehe.", "What do you call a lantern on a diet? A light snack.", "Why did the moth go to the party? For the light refreshments.", "What did the lamp say to the lantern? You light up my life.", "Why don't skeletons fight? They don't have the guts.", "What kind of tree fits in your hand? A palm tree.", "Why did the tomato blush? It saw the salad dressing.", "What do you call a sleeping bull? A bulldozer.", "How do you organise a space party? You planet.", "Why did the golfer bring two pairs of trousers? In case he got a hole in one.", "What do you call a cow with no legs? Ground beef. Sorry.", "What did the zero say to the eight? Nice belt.", "Why can't a nose be twelve inches long? Then it'd be a foot.", "Why do cows wear bells? Their horns don't work.", "What did the grape do when it got stepped on? It let out a little wine.", "Why did the music teacher need a ladder? To reach the high notes ♪"]

    static func facts(_ s: Save) -> [String] {
        var l = ["Glim fact: we glow brighter when someone says our name. Try it.", "Glim fact: our tail lights flicker when we're thinking about snacks. So, always.", "Glim fact: we can see in the dark. Because we ARE the light.", "Glim fact: a group of Glims is called a cosiness. I made that up. It's true now.", "Glim fact: we purr in the key of mrrp.", "Glim fact: head pats are 100% of our recommended daily intake.", "Glim fact: we don't need sleep. We just really, really like it.", "Glim fact: the best seat is always whatever you're about to sit on.", "Fun fact: I am fun. That's the fact.", "Glim fact: we can tell when you're about to give us a snack. Sixth sense.", "Glim fact: our glow gets warmer when we're happy. Feel that? Warm.", "Glim fact: we sneeze sparkles. Mostly.", "Glim fact: the plural of Glim is Glims. Or a glimmer. Glimmer's better.", "Glim fact: we hatch knowing exactly one word. It's 'snack'.", "Glim fact: a slow blink from a Glim means hello. A long one means snacks.", "Glim fact: we're 90% light and 10% opinions.", "Glim fact: we can hear a crumb fall from three windows away.", "Glim fact: our ears go floppy when we're sleepy. Like now. A bit."]
        l.append(s.knowsFavourite ? "Glim fact: \(s.favourite.title.lowercased()) makes us 40% happier. I measured." : "Glim fact: we all have a secret favourite food. Mine's a secret.")
        return l
    }
}
