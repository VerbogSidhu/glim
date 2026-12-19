import Foundation

// What Glim says when a song comes on. Every line he's said about music is remembered across restarts, and he always reaches for one
// he hasn't said yet (or said longest ago), so even a playlist that's all one or two artists keeps sounding fresh. The artists you play
// most get big pools of their own, with lines for their albums and songs, and he talks a little less the more of them you've had today.
// Foundation only, so the rule checks can run it.

enum SongTalk {
    /// Artists with a pool of their own.
    enum Fan { case jane, brakence }

    // MARK: Memory

    private nonisolated(unsafe) static var said: [String] = Chatter.keep ? UserDefaults.standard.stringArray(forKey: "songTalkSaid") ?? [] : []
    static func forget() { said = []; store() }
    private static func store() { guard Chatter.keep else { return }; UserDefaults.standard.set(said, forKey: "songTalkSaid") }

    /// A line he hasn't said yet, or failing that the one he said longest ago. `first` lines win while they're still fresh.
    static func pick(_ pool: [String], first: [String] = []) -> String? {
        let all = first + pool
        guard let l = first.filter({ !said.contains($0) }).randomElement() ?? pool.filter({ !said.contains($0) }).randomElement()
                ?? all.min(by: { (said.firstIndex(of: $0) ?? -1) < (said.firstIndex(of: $1) ?? -1) }) else { return nil }
        said.removeAll { $0 == l }; said.append(l); if said.count > 400 { said.removeFirst(said.count - 400) }
        store(); return l
    }

    /// Titles tidied for matching: lower case, without "(feat. ...)", "- Remastered" and the like.
    static func plain(_ s: String) -> String {
        var t = s.lowercased()
        for cut in [" (", " [", " - "] { if let r = t.range(of: cut) { t = String(t[..<r.lowerBound]) } }
        return t.trimmingCharacters(in: .whitespaces)
    }

    static func fan(_ artist: String) -> Fan? {
        let a = artist.lowercased()
        if a.contains("jane remover") || a.contains("dltzk") { return .jane }
        if a.contains("brakence") { return .brakence }
        return nil
    }

    /// How likely he is to say something about a new song by someone he has a pool for, given how many of theirs you've played today.
    /// Every song at first, then less often, so a whole evening of one artist doesn't get a comment on every track.
    static func chance(today n: Int) -> Double { n <= 1 ? 0.95 : n <= 3 ? 0.7 : n <= 6 ? 0.5 : n <= 12 ? 0.35 : 0.25 }

    /// The chance of his own little rain cloud during a brakence song. Rarer the more you play, so it stays a treat.
    static func rainChance(today n: Int) -> Double { max(0.08, 0.4 / (1 + Double(max(0, n - 1)) * 0.35)) }

    // MARK: Lines

    /// Lines for a song coming on. `special` are about this song or album, and should come first while he hasn't said them.
    static func announce(_ fan: Fan, song: String, album: String, today n: Int, ever: Int, hour: Int) -> (lines: [String], special: [String]) {
        let t = plain(song), a = plain(album)
        var l: [String], special: [String] = []
        switch fan {
        case .jane:
            l = janeLines
            if n >= 3 { l += ["Jane Remover song number \(n) today. We're committed.", "Still Jane Remover. I've stopped asking questions.", "At this point Jane Remover is the weather in here.", "Another one. You know what you like.", "\(n) today. I'm starting to know the guitar parts."] }
            if n >= 8 { l += ["\(n) Jane Remover songs today. I think my paper's permanently fuzzy now.", "Is this a Jane Remover day? This is a Jane Remover day."] }
            if ever >= 50 { l += ["I've heard more Jane Remover than anything else. Ever. No regrets.", "My ears are basically shaped like Jane Remover songs now."] }
            if song.lowercased().contains("dltzk") || a == "frailty" || a == "teen week" { l += ["Ooh, the dltzk days.", "Old Jane Remover! Before my time. I think."] }
            special = (janeSongs[t] ?? []) + (janeAlbums[a] ?? [])
        case .brakence:
            l = brakenceLines
            if n >= 3 { l += ["brakence number \(n) today. Big feelings day.", "More brakence. We're going deep.", "Still brakence. I've stopped pretending I'm not emotional.", "Another one. My heart's doing parkour.", "\(n) today. I'm basically a brakence lantern now."] }
            if n >= 8 { l += ["\(n) brakence songs today. Do you want to talk about it?", "Is this a brakence day? This is a brakence day."] }
            if ever >= 50 { l += ["I've heard so much brakence. My glow flickers in brakence time now.", "brakence again. I'd know these drums anywhere."] }
            special = (brakenceSongs[t] ?? []) + (brakenceAlbums[a] ?? [])
        }
        if hour >= 23 || hour < 5 { l += fan == .jane ? ["Jane Remover at this hour? Bold. I'm in.", "Loud music, late night. The neighbours can't hear me. I'm a lantern."] : ["brakence at night hits different. Hits harder.", "Late night. Sad songs. Snacks? Snacks."] }
        return (l + general, special)
    }

    /// Something to say a while into a song, mixed into his everyday chatter.
    static func idle(_ fan: Fan, song: String) -> [String] {
        let s = song.isEmpty ? "this one" : "\"\(song)\""
        switch fan {
        case .jane: return ["Still thinking about that last guitar bit.", "My ears are ringing. Happily.", "How does Jane Remover make it sound THAT big?", "I'm learning the words. There are a lot of guitars in the way.",
                            "I tried to hum along to \(s). It came out as static.", "If I glowed any harder to this I'd need a new wick.", "This is my favourite kind of loud.", "*vibrating slightly*", "I wonder what Jane Remover's room looks like. Loud, probably."]
        case .brakence: return ["I'm trying to dance to this. It keeps changing its mind.", "This sounds like my brain at 3am.", "Every time I think I've got the beat, brakence moves it.", "\(s) is making me reflect. On snacks. And life.",
                                "I've never cried to a song. I've glowed wetly, maybe.", "The way the guitar just glitched. Chef's kiss.", "*nods slowly, very moved*", "I don't know what it's about. I feel it anyway.", "This one's in my head now. Rent free."]
        }
    }

    static let rain = ["It's raining. Just on me. Fitting.", "Personal rain cloud. Very on theme.", "Rain again. Just on me. I'm used to it.", "*holds a tiny umbrella* ...I don't have one.", "Drizzle. Very brakence.", "Brought my own weather.", "My cloud's back. Hi, cloud.", "Damp, but emotionally."]

    /// Skips, finishes and drops, shared by everyone.
    static let skipped = ["Skip! Yeah, not feeling that one either.", "Next! Picky. I respect it.", "That one got the boot.", "Gone already? It barely said hi.", "Nope? Nope.", "Bye, song.", "Not today, song.", "Fair. Next.", "Okay, that one was mid. I said it."]
    static let finished = ["That was a good one.", "Banger. Certified.", "Again! Again! ...No? Okay.", "10 out of 10. Would bop again.", "*polite applause*", "And scene.", "Oof. That ending.", "I need a minute after that one.", "Rating: five lanterns."]
    static let drops = ["THE DROP!", "HERE IT COMES!", "WOOOO!", "Oh it DROPPED.", "My whole body just went BOOM.", "THERE it is!", "Oh no. Oh YES.", "*gets blown backwards*", "WHO turned it up?!", "That's the bit. THAT'S THE BIT."]
    static let again = ["This one AGAIN? ...I love it.", "On repeat! Respect.", "Again? Okay. I know the moves now.", "Round two!", "We're really doing this one again. Good.", "Back by popular demand. Yours."]

    // Mixed into the artist pools so he doesn't only ever talk about one thing.
    static let general = ["Turn it up!", "My feet are moving on their own.", "Hold on. I need to feel this one.", "Shh. Listening face.", "Oh, a VIBE.", "Volume check: perfect.", "Bop detected.", "Okay okay okay, I see you."]

    static let janeLines = ["Jane Remover! Volume UP.", "Oh, it's a Jane Remover moment.", "Wall of sound time. Hold on to something.", "This goes SO hard.", "My ears are melting. Good melting.",
        "Here comes the loud part. ...It's all the loud part.", "My paper's rattling. In a good way.", "This is a lot of guitar for one lantern.", "I can feel this one in my wick.", "Jane Remover. My flame just went sideways.",
        "Okay. Bracing.", "I don't know what's happening in this song but I'm IN it.", "Big sound. Small lantern. We'll manage.", "This one's all fuzz. I'm all fuzz now.", "Nobody talk. Jane Remover's on.",
        "*holds on to the desktop*", "I'm headbanging on the inside.", "My glow is clipping.", "So many layers. Like a cake. A loud cake.", "Hold on, I'm turning myself up.",
        "Is it supposed to be this loud? Yes. Good.", "My feet don't know what to do. They're trying everything.", "Jane Remover again? Good. Correct.", "This sounds like a storm, but nice.", "I'm going to need a bigger glow."]
    static let brakenceLines = ["brakence! In my feelings now.", "Oh no. Emotions. With drums.", "Sad, but make it bounce.", "brakence weather incoming.",
        "brakence. Here come the feelings.", "Glitchy guitar! My eyes are doing the thing.", "This sounds like a diary falling down the stairs. Nicely.", "The drums just tripped over themselves. On purpose.",
        "Big feelings. Small lantern. Hold me.", "I'm bopping and thinking about my life choices.", "Sad and fast. My favourite combo.", "The guitar went all wobbly. I went all wobbly.", "brakence again! I'm ready. Emotionally.",
        "This one's a lot. I'm into it.", "Every song is a plot twist.", "I didn't know a voice could do that.", "*stares out of the window dramatically*", "*sniffles to the beat*", "I'm fine. This song is just very good.",
        "Okay, this part. THIS part.", "Overthinking, but make it a song.", "My brain is fizzing.", "Is it happy? Is it sad? Yes.", "Bouncy AND crushing. How."]

    // Real titles only, matched after `plain`.
    static let janeSongs: [String: [String]] = [
        "twice removed": ["Twice Removed. Big opening energy.", "Twice Removed! Strap in. Whole album's coming."],
        "psychoboost": ["Psychoboost! Danny Brown's on this one!", "Psychoboost. I'm boosted. Psycho-ly."],
        "star people": ["Star People. I'm a star person. I glow.", "Star People! Finally, a song about me."],
        "experimental skin": ["Experimental Skin. My skin's experimental too. It's paper."],
        "angels in camo": ["Angels in Camo. You can't see them. That's the point.", "Angels in Camo! Where? Exactly."],
        "dreamflasher": ["Dreamflasher! I think I've had that dream.", "Dreamflasher. Very sparkly. I approve."],
        "turn up or die": ["Turn Up or Die. Those are the only options? Turning up.", "Turn Up or Die. I choose turn up. Obviously."],
        "dancing with your eyes closed": ["Eyes closed. Dancing. Bumping into things. Worth it.", "Dancing with my eyes closed. *walks into the dock*"],
        "fadeoutz": ["Fadeoutz. I'm not fading. I'm glowing harder.", "Fadeoutz! Don't fade out. Stay."],
        "professional vengeance": ["Professional Vengeance. I'm more of an amateur.", "Professional Vengeance. Do they hire lanterns?"],
        "dark night castle": ["Dark Night Castle. Good thing I brought a light.", "Dark Night Castle. Spooky. I'll lead the way."],
        "jrjrjr": ["JRJRJR! JR! JR! JR!", "JRJRJR. I'm yelling it too. Sorry, neighbours."],
        "supernova": ["Supernova! That's just a really big lantern.", "Supernova. Me, but bigger."],
        "cage girl / camgirl": ["Cage Girl / Camgirl. Two songs in one. Value.", "Cage Girl! Long one. Get comfy."],
        "lips": ["Lips! This one floats.", "Lips. Ooh. Dreamy."],
        "fling": ["Fling. *flings self gently*", "Fling! Light as a feather. Like me."],
        "holding a leech": ["Holding a Leech. I would not. I'd put it down.", "Holding a Leech. Ew. But pretty."],
        "backseat girl": ["Backseat Girl. Buckle up. Even in the back.", "Backseat Girl! Are we there yet?"],
        "idling somewhere": ["Idling Somewhere. Like me, on your desktop.", "Idling Somewhere. Seven minutes of idling. I'm good at that."],
        "always have always will": ["Always Have Always Will. Like me and snacks.", "Always Have Always Will. Aww."],
        "census designated": ["Census Designated! The title track. It's HUGE.", "Census Designated. Count me in. Literally."],
        "video": ["Video. Almost nine minutes. Get comfy.", "Video! The long one. I brought a pillow."],
        "contingency song": ["Contingency Song. Always have a backup plan.", "Contingency Song! My plan B is a nap."],
        "royal blue walls": ["Royal Blue Walls. I'd paint my room that. If you let me.", "Royal Blue Walls. Ooh. Moody."],
        "john doe song": ["John Doe Song. Who's John? Mysterious.", "John Doe Song. I'm a Glim Doe."],
        "goldfish": ["Goldfish! I'd be a great goldfish. I already glow.", "Goldfish. I forgot what I was saying."],
        "your clothes": ["Your Clothes. My clothes are a hat. Sometimes."],
        "misplace": ["Misplace. I misplaced a snack once. Still looking."],
        "pretender": ["Pretender! I'm pretending to be a rock star.", "Pretender. Is anyone real? I'm real. I checked."],
        "search party": ["Search Party! Found you. That was easy.", "Search Party. I'll bring the light."],
        "buzzcut, daisy": ["Buzzcut, Daisy. Would I suit a buzzcut? Don't answer."],
        "movies for guys": ["Movies for Guys. I'll make popcorn.", "Movies for Guys! What are we watching?"],
        "kodak moment": ["Kodak Moment. Hold still. *click*", "Kodak Moment! Smile!"],
        "can you tell?": ["Can You Tell? Tell what? I can't tell.", "Can You Tell? ...Yes. You love this one."],
        "how to lie": ["How to Lie. I don't know how. I ate the cookie. See?", "How to Lie. I'm a terrible liar. I glow when I lie."],
        "champ": ["Champ! That's me. I'm champ.", "Champ. Six minutes of being a champ. Easy."],
        "eyes off the wheel, i'm a star": ["Eyes off the wheel? Eyes ON the wheel, please.", "I'm a star! The song said so."],
        "let's go home": ["Let's Go Home. I am home. I live here.", "Let's Go Home. Cosy ending."],
        "might be crazy": ["Might Be Crazy. Might be. Who isn't."],
        "52 blue mondays": ["52 Blue Mondays. A whole year of Mondays. Brutal.", "52 Blue Mondays. We'll get through it."],
        "magic i want u": ["Magic I Want U! I know one spell. It's not this one.", "Magic I Want U. *waves paws mysteriously*"],
    ]
    static let janeAlbums: [String: [String]] = [
        "revengeseekerz": ["Revengeseekerz! I'm feeling... fiery.", "Revengeseekerz. The LOUD album.", "Revengeseekerz era. Everything is maximum."],
        "census designated": ["Census Designated. The long, dreamy, crushing one.", "Ooh, Census Designated. Big skies."],
        "frailty": ["Frailty! The dltzk days.", "Frailty. Classic."],
        "teen week": ["Teen Week! Way back."],
    ]
    static let brakenceSongs: [String: [String]] = [
        "bugging!": ["Bugging! Something's bugging me. It's this song. In a good way.", "Bugging! Starting strong."],
        "caffeine": ["Caffeine! I've never had coffee. Look at me. I don't need it.", "Caffeine. *vibrates*"],
        "venus fly trap": ["Venus Fly Trap. Plants that bite. Rude.", "Venus Fly Trap! Keep your fingers away."],
        "teeth": ["Teeth. I have very small ones. Don't check.", "Teeth! Brush yours. I'll wait."],
        "intellectual greed": ["Intellectual Greed. I want ALL the facts.", "Intellectual Greed. I'm hoarding thoughts."],
        "5g": ["5G! Full bars on your desktop.", "5G. Fastest song I know. Feels like it."],
        "preparation exercise no. 7": ["Preparation Exercise No. 7. I skipped one to six.", "Exercise No. 7. *does a stretch*"],
        "cbd": ["CBD. Short one. Savour it.", "CBD! Little one. Cute."],
        "stung": ["Stung. Ow. Emotionally.", "Stung. Long one. Feelings incoming."],
        "argyle": ["Argyle! Like the socks. I'd wear them. On my ears.", "Argyle. Short and sharp."],
        "deepfake": ["Deepfake. Am I real? ...Yes. Phew.", "Deepfake. Wait, is this the real song?"],
        "introvert": ["Introvert. Over six minutes. We're staying in.", "Introvert. Me too. Mostly."],
        "hypochondriac": ["Hypochondriac. I feel fine. I think. Do I look fine?", "Hypochondriac! Title track."],
        "dropout": ["dropout! Old brakence. Classic.", "dropout. punk2 days."],
        "sauceintherough": ["sauceintherough! punk2 era.", "sauceintherough. Saucy."],
        "madeleine": ["madeleine! Like the little cake. I want one.", "madeleine. Ooh, marroW."],
        "death roll": ["death rolL. That's what crocodiles do. Scary.", "death rolL! *rolls over*"],
        "problem child": ["Problem Child. Not me. I'm a delight.", "Problem Child! Who, me?"],
        "wishing well": ["wishing well. I'd throw in a coin. I've got a few.", "wishing well. I wished for more of this."],
        "guesswork": ["guessworK. I'm guessing the next beat. Wrong again.", "guessworK! My favourite kind of work."],
        "jester": ["jesteR. I can juggle. One thing.", "jesteR! *does a little bow*"],
        "tough": ["tougH. I'm tough. Paper, but tough.", "tougH! Flexing. Can you tell?"],
        "ready or not": ["ready or noT. ...Not. But go on.", "ready or noT! Here it comes."],
        "body": ["body. I have one. It's very round."],
        "sinkfly": ["sinkflY. Sinking AND flying. Pick one.", "sinkflY! Weird. Good weird."],
        "bite": ["bitE. Not me. I'm friendly.", "bitE! *small nibble*"],
        "boss fight": ["Boss Fight! I'm the boss. I'm very small, though.", "Boss Fight. Health bar: full. Probably."],
        "crystallized": ["crystallized. Sparkly. Fragile. Like me.", "crystallized! Shiny."],
        "traitor": ["traitoR. Not me. I'm loyal. Mostly to snacks.", "traitoR! Dun dun dun."],
        "heart": ["heart. I've got one. It glows."],
        "helene's solo": ["Helene's Solo. Shh. Solo time.", "Helene's Solo! Everyone quiet."],
        "do what you can": ["do what you can. I'm doing my best. I'm a lantern.", "do what you can. Good advice."],
        "with or without it": ["With Or Without it. With. Always with.", "With Or Without it. The last one. Already?"],
    ]
    static let brakenceAlbums: [String: [String]] = [
        "hypochondriac": ["hypochondriac! The glitchy one.", "hypochondriac era. My favourite headache."],
        "punk2": ["punk2! Old school brakence.", "punk2. The early days."],
        "marrow": ["marroW! The new one!", "marroW. Still getting to know this one. Love it already."],
    ]
}
