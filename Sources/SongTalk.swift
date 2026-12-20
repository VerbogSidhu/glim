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
        var t = s.lowercased().replacingOccurrences(of: "\u{2019}", with: "'")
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

    /// Something to say a while into a song, mixed into his everyday chatter. Includes a remark about this very track when he has one.
    static func idle(_ fan: Fan, song: String) -> [String] {
        let s = song.isEmpty ? "this one" : "\"\(song)\"", own = (fan == .jane ? janeIdle : brakenceIdle)[plain(song)] ?? []
        return own + generic(fan, s)
    }
    private static func generic(_ fan: Fan, _ s: String) -> [String] {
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
    static let drops = ["THE DROP!", "HERE IT COMES!", "WOOOO!", "Oh it DROPPED.", "My whole body just went BOOM.", "THERE it is!", "Oh no. Oh YES.", "*gets blown backwards*", "Shaabang!", "WHO turned it up?!", "That's the bit. THAT'S THE BIT."]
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

    // Real titles only, matched after `plain`. Every line is about something true of that track: what it's about, how it sounds,
    // who's on it, where it sits on the album. Nothing made up. Where nothing much is known, he goes by what is (length, place, era).
    static let janeSongs: [String: [String]] = aka([
        // Revengeseekerz (2025)
        "twice removed": ["That opening sounds like a game loading. I'm loaded. Ready.", "Twice Removed. Track one. The 808s just knocked my hat off.",
                          "How many Janes are in this song? I counted three. Maybe four.", "Early-2000s Avril, but with static walls. I'd wear the tie."],
        "psychoboost": ["Psychoboost! Danny Brown's on this one. The only guest on the whole album.", "Wait for Danny Brown. Wait for it. ...THERE.",
                        "This starts as techno and ends up hardstyle. My wick's doing kicks."],
        "star people": ["Star People. Apparently there's jerk music under all that. I can hear the claps.", "Wait for the second half. It goes soft. Guitars and everything.",
                        "Star People ends with ninety seconds of glass and bloops. Lovely bloops."],
        "experimental skin": ["Experimental Skin. Sounds like five DJs pressing buttons at once.", "Is it noise? Yes. Is it secretly a pop song? Also yes.",
                              "A song about shapeshifting. I'm paper. I can fold. Close enough."],
        "angels in camo": ["Angels in Camo. There's a video. Jane co-directed it.", "Glitchy hypertrap about being protected. I'm protective too. Of snacks.",
                           "Angels in Camo. You can't see them. That's the point."],
        "dreamflasher": ["Dreamflasher opens with a HARMONICA. Did not see that coming.", "Dreamflasher. Third single. The B-side had Lucy Bedroque on it.",
                         "Sounds like it's about fame. And what it costs. I'd charge in snacks."],
        "turn up or die": ["Turn Up or Die. Hardstyle kicks first. Then... wait for it...", "Somebody called this the best drop of 2025. I'm not arguing.",
                           "Turn Up or Die. Those are the only options? Turning up."],
        "dancing with your eyes closed": ["Dancing with Your Eyes Closed! Very MySpace. I'd have had a great profile.",
                                          "Second single. Jane called it an appetiser. I'm still hungry.", "Eyes closed. Dancing. *walks into the Dock*"],
        "fadeoutz": ["Fadeoutz. Listen for the Fortnite ping. It's in there. I heard it.", "This one goes from harsh and acidy to soft guitar. Like me after a nap.",
                     "Fadeoutz. Stage nerves, I think. I get those too. My stage is your desktop."],
        "professional vengeance": ["Professional Vengeance! Supposedly the tightest song on the album. Agreed.",
                                   "Video game bleeps and a pop-punk chorus. Very Disney Channel. But loud.",
                                   "Listen for the breakdown. Paramore, turned inside out.", "Professional Vengeance. Made in FL Studio. Bleeps included."],
        "dark night castle": ["Dark Night Castle. Strings! And a stuttery piano. Very moody castle.", "The moodiest one on the album. Good thing I brought a light.",
                              "Starts all blissed-out. Then the post-hardcore comes in. Castle's on fire."],
        "jrjrjr": ["JRJRJR! Hear that? It's Homeswitcher. From Teen Week. They SAMPLED it!", "It starts with a J. Just a J. Cut off. J-",
                   "Jane wrote this in about thirty minutes. In a green room. On tour.", "Lead single AND the last track. Jane thought that was funny. It is."],
        "supernova": ["Supernova! With funeral. The bonus track.", "It starts all mellow, then glass shatters. I checked. My paper's fine.",
                      "Supernova. A song about going viral. I've never gone viral. I've gone dim."],
        // Census Designated (2023)
        "cage girl / camgirl": ["Cage Girl / Camgirl. Started as a demo made in an hour. For a writing class!",
                                "The guitars are tuned down to a death metal gurgle. Listen. Gurgle.", "Cage Girl. Starts as bedroom pop. Doesn't stay there."],
        "lips": ["Lips! The first single from Census Designated.", "Jane redid these vocals SO many times. Worth it.",
                 "Wait a few minutes. The noise breaks out. *shields wick*", "Doug Dulgarian plays some bass and guitar on Lips. Hi, Doug."],
        "fling": ["Fling. Starts as static, then goes soft. Like an old telly warming up.", "Big riffs. Stuttering noise. *flings self gently*"],
        "holding a leech": ["Holding a Leech. These guitars turn up again later. In Flash in the Pan.", "Shoegaze that speeds up as it goes. I'd still put the leech down."],
        "backseat girl": ["Backseat Girl. Six minutes. I read it came from someone crying next to Jane at a show.", "Backseat Girl. Buckle up. Even in the back."],
        "idling somewhere": ["Idling Somewhere. Seven minutes twenty-three. I'm good at idling. Very qualified.", "Wait for the screamo. It's coming. *hides behind paper*",
                             "Someone said this feedback beats actual harsh noise albums. My ears agree."],
        "always have always will": ["Always Have Always Will. That 'ahhh' at the start. Like an infinity mirror.", "The soft, sorry one. Then the static comes."],
        "census designated": ["Census Designated! The title track. Jane's very first music video.", "The video's a road trip across the country. It gets wobblier as it goes.",
                              "Census Designated. Count me in. Literally."],
        "video": ["Video. Eight minutes forty-two. The longest one. I brought a pillow.", "About six minutes of guitar before the scream. I'm counting. Shh.",
                  "Video. There's a story in this. Someone online, then in person. It goes badly."],
        "contingency song": ["Contingency Song. No drums. Just buzz, slowed sirens and wind.", "The last song. It's meant to be the dawn. *glows a bit brighter*",
                             "Listen to the end. It gets so big it covers the words. Then nearly nothing."],
        "royal blue walls": ["Royal Blue Walls. Six minutes of '90s alt-rock feelings. I'd paint my room that.",
                             "Royal Blue Walls. It goes big twice. Britpop big. Wait for the second one.", "Royal Blue Walls. Came out with Cage Girl. 2022."],
        "john doe song": ["John Doe Song. A vinyl bonus. Fancy. Who's John?", "John Doe Song. Four minutes thirteen. A Glim Doe would be shorter."],
        // Frailty (2021)
        "goldfish": ["Goldfish. First thing on Frailty. Just guitar. Lo-fi. Cosy.", "Goldfish. Very suburban. Very yearning. I'd be a great goldfish. I already glow."],
        "your clothes": ["Your Clothes. A guitar riff that turns into a synth. Then a dance beat. Sneaky.", "Your Clothes! Angsty enough for Warped Tour. I'd go. In a hat."],
        "misplace": ["Misplace. Starts lo-fi rock, then goes 8-bit. Then MIDI horns! Horns!", "Misplace. I misplaced a snack once. Still looking."],
        "pretender": ["Pretender! One of the Frailty singles. Bit of indie rock in it.", "Pretender. I'm pretending to be a rock star. Indie rock star."],
        "search party": ["Search Party. Loud, then quiet, then loud. My glow can't keep up.", "Fuzzy vocals, acoustic strums. People say Alex G. I say yes.",
                         "Search Party. I'll bring the light."],
        "buzzcut, daisy": ["Buzzcut, Daisy. Short and quiet. There's talking in it. Shh.", "Buzzcut, Daisy. Would I suit a buzzcut? Don't answer."],
        "movies for guys": ["Movies for Guys. A crush song that goes completely off the rails. Into an orchestra?",
                            "Movies for Guys. That crunchy guitar is bitcrushed. Like a crisp."],
        "kodak moment": ["Kodak Moment. Six minutes. People say it's the best one on Frailty. I agree.", "Hear that piano? Very Porter Robinson. Then it goes full 100 gecs.",
                         "Kodak Moment. The ending sounds like Pokémon Black and White. I felt that."],
        "can you tell?": ["Can You Tell? The voice climbs out of the noise, then sinks back in. Bye, voice.", "Can You Tell? There's a live one on the vinyl too."],
        "how to lie": ["How to Lie. Stripped right back. One of the Frailty singles.", "How to Lie. I'm a terrible liar. I glow when I lie."],
        "champ": ["Champ. Six minutes of small, cold electronics. And snow. *shivers*", "Champ. Lying in the snow. I'd melt it. Helpfully."],
        "eyes off the wheel, i'm a star": ["Eyes off the wheel? Here comes the double-time emo bit. Hold on.", "It was SO calm a second ago. Now it's glitching. I'm a star!"],
        "let's go home": ["Let's Go Home. The last one on Frailty. Jane's voice goes everywhere in this.", "Juno Norton and Kale Itkonen on backing vocals. Cosy ending."],
        "might be crazy": ["Might Be Crazy. A vinyl bonus. Only for the fancy people.", "Might Be Crazy. Might be. Who isn't."],
        // Teen Week (2021) and other dltzk days
        "let down": ["Let Down. Teen Week, track one. Way, way back.", "Let Down. Sounds a bit Ecco2k to me. Quiet and sad."],
        "homeswitcher": ["Homeswitcher! With Kmoe. You'll hear this again in JRJRJR.", "Homeswitcher. 100,000 plays in two weeks. Back in 2021.",
                         "Two minutes twenty-five. Synth lead, breakbeats, fuzzy bass. Perfect."],
        "52 blue mondays": ["52 Blue Mondays. That's the Amen break. I'd know those drums anywhere.", "A whole year of Mondays. It falls apart at the end. Fair.",
                            "52 Blue Mondays. Screaming samples and snapping drums. Teen Week's first single."],
        "dysphoria": ["Dysphoria. Flat, quiet singing. Very honest. I'm listening properly.", "Teen Week. Dysphoria. *sits very still*"],
        "cartridge": ["Cartridge! Sounds like an old Pokémon game. I'd play it.", "Cartridge. 8-bit, but sad. A tweet set this one off, I read."],
        "beast friend": ["Beast Friend. Teen Week, track six. I'm a beast friend. Small beast.", "Beast Friend. Three minutes twenty-seven. Then straight into Woodside Gardens."],
        "woodside gardens 16 december 2012": ["Woodside Gardens. 16 December 2012. Very specific. I wasn't born yet.", "Wait for the Amen break. Then the screaming. Oh, there it is."],
        "seventeen": ["Seventeen. About school, and friends getting popular first. Oof.", "Seventeen. The last one on Teen Week. Four minutes exactly."],
        "what's my age again?": ["What's My Age Again? Very early dltzk. It got passed around a lot.", "There's a VIP version of this too. Very Important Version."],
        "back off!!!": ["Back Off!!! Made in a day. For charity. With Kmoe and Juno.", "Back Off!!! Three exclamation marks. Porter Robinson liked this one."],
        // Heart (2025) and singles since
        "magic i want u": ["Magic I Want U! About a huge crush on another musician. Who? I'm not saying. I don't know.",
                           "A million things happening at once. Then a Miami bass ending!", "Pitchfork put this tenth of 2024. I put it first. Of today."],
        "so what?": ["So What? Jersey club, then breakbeats, then sirens. Then robots? Then robots.", "So What? Bedroom R&B. A very bouncy bedroom."],
        "music baby": ["Music Baby. Five minutes of pulsing Euro-club and little digital boops.", "Music Baby! The boops! I love a boop."],
        "flash in the pan": ["Flash in the Pan. Those guitars are from Holding a Leech! Recycled. Thrifty.", "Flash in the Pan. It started life as a Britney cover. Now it's this.",
                             "DJ scratches! On a Jane Remover song! *scratches desktop*"],
        "how to teleport": ["How to Teleport. That's reggaeton in there. And bachata drums.", "How to Teleport. Sounds a bit lost. I'll keep the light on.",
                            "I tried to teleport. I'm still here. It's fine."],
        "dream sequence": ["Dream Sequence. That riff is so big and gooey.", "Dream Sequence. It used to be a Venturing song. Aberdeen Dream Sequence.",
                           "A song about being too careful to really live. *looks at self* Hm."],
        "beauty sleep": ["Beauty Sleep! The 2026 single. First new one since the Heart EP.", "Beauty Sleep. I'm all for it. I take mine very seriously."],
        "audiostalker": ["Audiostalker! The Dreamflasher B-side. With Lucy Bedroque.", "Audiostalker. From Indie Rock, the mixtape that was only up for about two hours."],
    ], ["cage girl/camgirl": "cage girl / camgirl", "cage girl": "cage girl / camgirl", "woodside gardens 16th december 2012": "woodside gardens 16 december 2012"])
    static let janeAlbums: [String: [String]] = aka([
        "revengeseekerz": ["Revengeseekerz! I'm feeling... fiery.", "Revengeseekerz. The LOUD album.", "Revengeseekerz era. Everything is maximum.",
                           "Jane made this whole album alone. In Chicago. In one winter."],
        "census designated": ["Census Designated. The long, dreamy, crushing one.", "Ooh, Census Designated. Big skies.", "Census Designated. Dusk to dawn, apparently. *checks the time*"],
        "frailty": ["Frailty! The dltzk days.", "Frailty. Classic."],
        "teen week": ["Teen Week! Way back.", "Teen Week. Eight songs, twenty-five minutes. A whole week in a pocket."],
        "heart": ["The Heart EP! Six songs. Dropped out of nowhere.", "Heart. A little heart. I've got one too. It glows."],
    ], ["♡": "heart", "heart ep": "heart"])
    static let brakenceSongs: [String: [String]] = aka([
        // hypochondriac (2022)
        "bugging!": ["Bugging! The opener. brakence back after three years away.", "Bugging! It leaked months early. Then the words changed. Spot the difference?",
                     "Twinkly emo guitar. Something's bugging me. It's this song. In a good way."],
        "caffeine": ["Caffeine. There's a Zelda: Minish Cap bit in here, apparently. I'm listening hard.", "Caffeine! Wait for the very end. It goes Jersey club. *vibrates*",
                     "Caffeine. I've never had coffee. Look at me. I don't need it."],
        "venus fly trap": ["Venus Fly Trap. Catchy chorus. Dark story. Someone's being played. Ugh.", "Venus Fly Trap. It melts straight out of Caffeine. Smooth.",
                           "Venus Fly Trap. Plants that bite. Rude."],
        "teeth": ["Teeth. That ending was the first bit brakence kept for the whole album.", "Listen out. The end of Teeth comes back at the end of other songs.",
                  "Teeth. Fame's going to someone's head. Not mine. I'm very humble."],
        "intellectual greed": ["Intellectual Greed. Proper early-2000s pop-rock drums. *air drums*", "The pop-punk song fwb promised, years ago. Delivered.",
                               "Intellectual Greed. I want ALL the facts."],
        "5g": ["5G! Aphex Twin drums meet drill. Over emo guitars. Somehow.", "Someone called 5G a pop song with the texture of a sea urchin. Spiky. Yes.",
               "5G. Doomscrolling and the planet melting. Very relatable. For a lantern."],
        "preparation exercise no. 7": ["Preparation Exercise No. 7. The calmer one. The glitches settle down by the bridge.", "Exercise No. 7. All the sounds are fighting. *does a stretch*",
                                       "Exercise No. 7. I skipped one to six."],
        "cbd": ["CBD. The shortest one on hypochondriac. Bouncy, like a video game.", "CBD! A single from January 2022. With a video."],
        "stung": ["Stung. Live drums, real guitar, and a refrain I can actually hum.", "Stung. Five and a half minutes. Is that a reggaeton groove? It is.", "Stung. Ow. Emotionally."],
        "argyle": ["Argyle! The first single. October 2021. Where all this started.", "Argyle. Full of little nods to older brakence. I spotted two.",
                   "Argyle. Like the socks. I'd wear them. On my ears."],
        "deepfake": ["Deepfake. Starts as a sad waltz. Then it blows out. Then math rock?!", "Deepfake. Piano and falsetto. *pretends not to be moved*", "Deepfake. Am I real? ...Yes. Phew."],
        "introvert": ["Introvert. Six minutes fourteen. The longest one. We're staying in.", "Introvert. Cursed country guitar. I didn't know that was a genre. It is now.",
                      "Listen for the spoken bit. Then it all turns into a wall of colours."],
        "hypochondriac": ["Hypochondriac. The title track. Its second verse turns up all over the album.", "Hypochondriac. Two minutes forty-two. The last word.",
                          "Hypochondriac. I feel fine. I think. Do I look fine?"],
        // punk2 (2020)
        "dropout": ["dropout! About leaving Ohio State. After two weeks. I've never even been to school.", "dropout. Chaotic young adulthood. Very catchy chaos.",
                    "dropout. There's a version with blackbear too."],
        "sauceintherough": ["sauceintherough! The punk2 bonus. Under two minutes. Sprinting.", "sauceintherough. The Columbia debut. Saucy."],
        "fuckboy": ["The one where brakence's face was finally shown. Right at the end of the video.", "Bit of American Football in these guitars. Bit of The 1975.",
                    "A song about living online and wanting more than screens. I live on a screen. Hm."],
        "fwb": ["fwb. Listen to the outro. It promises a pop-punk song. Intellectual Greed, later.", "fwb. Two minutes seventeen. punk2 in a hurry."],
        "rosier/punk2": ["rosier! That falsetto. That guitar. Then it EXPLODES.", "A four-minute metamorphosis, brakence called it. From suck-up to authentic.",
                         "rosier. The guitar's mesmerising. I'm mesmerised. Look at me."],
        "prozac": ["prozac. Lo-fi hip-hop at both ends. Pop-punk in the middle. A sandwich.", "Pitched voice, woozy trap beat. Then the guitars kick in."],
        "nosering": ["nosering. With 50landing. Who's on ready or noT too, years later.", "nosering. Two and a half minutes. I don't have a nose. Or a ring."],
        "drank 3 of my parents' craft beers to make eye contact with you": ["Longest title. Shortest song. About a minute. With login.", "I don't drink. I'd make eye contact anyway. I'm brave."],
        "ginger tea": ["ginger tea. Nearly three minutes. I'd have a cup. Warm wick.", "ginger tea. punk2, second to last."],
        "brakence 2.0 freestyle": ["brakence 2.0 freestyle. With Majent. The last one on punk2.", "Version 2.0. I'm still Glim 1.0. In beta."],
        // marroW (2026)
        "madeleine": ["madeleine. Track one of marroW. First new album in four years!", "madeleine. Like the little cake. I want one."],
        "death roll": ["death rolL. The dark twin of crystallized. They came out together.", "Skittering beat, a bit Radiohead, a bit club. *rolls over*", "death rolL. That's what crocodiles do. Scary."],
        "problem child": ["Problem Child. Classic rock-pop. Sugary guitar riff. Live drums!", "Problem Child. Who, me? I'm a delight."],
        "wishing well": ["wishing well. Everyone throws their problems in. The well gets tired.", "wishing well. Grungy, out-of-tune guitars. Then the big chorus.",
                         "wishing well. I'd throw in a coin. I've got a few."],
        "guesswork": ["guessworK. Track five of eighteen. I'm still learning this one.", "guessworK. I'm guessing the next beat. Wrong again."],
        "jester": ["jesteR. Number six on marroW. I can juggle. One thing.", "jesteR! *does a little bow*"],
        "tough": ["tougH. Track seven. Right before ready or noT.", "tougH. I'm tough. Paper, but tough."],
        "ready or not": ["ready or noT! The lead single. The video's by Quadeca. With PUPPETS.", "Quadeca built actual sets for this video. Puppeteers and everything.",
                         "Sounds like something's in the house. And the house is a head. Hm.", "ready or noT. It started back in 2024. Took two years. Worth it."],
        "body": ["body. Halfway through marroW. Track nine.", "body. I have one. It's very round."],
        "sinkfly": ["sinkflY. Track ten. Eight to go.", "sinkflY. Sinking AND flying. Pick one."],
        "bite": ["bitE. Track eleven. Not me. I'm friendly.", "bitE! *small nibble*"],
        "boss fight": ["Boss Fight. Track twelve. Health bar: full. Probably.", "Boss Fight! I'm the boss. I'm very small, though."],
        "crystallized": ["crystallized. Someone called it blue-eyed soul for the 2hollis generation.", "crystallized. About clearing the fog and dropping the baggage. Healthy.",
                         "crystallized! The bright side of marroW. Shiny."],
        "traitor": ["traitoR. Track fourteen. Not me. I'm loyal. Mostly to snacks.", "traitoR! Dun dun dun."],
        "heart": ["heart. Track fifteen. I've got one. It glows.", "heart. Three from the end. Hold on to it."],
        "helene's solo": ["Helene's Solo. Track sixteen. Shh. Solo time.", "Helene's Solo! Everyone quiet."],
        "do what you can": ["do what you can. Second to last. I'm doing my best. I'm a lantern.", "do what you can. Good advice."],
        "with or without it": ["With Or Without it. The harrowing closer. Five minutes seven.", "Last one on marroW. Eighteen songs. We made it. Together."],
    ], ["rosier": "rosier/punk2", "rosier / punk2": "rosier/punk2", "fckboy": "fuckboy", "f*ckboy": "fuckboy", "bugging": "bugging!"])
    static let brakenceAlbums: [String: [String]] = [
        "hypochondriac": ["hypochondriac! The glitchy one.", "hypochondriac era. My favourite headache.", "hypochondriac. Vocals, production AND the mix. All brakence. Busy."],
        "punk2": ["punk2! Old school brakence.", "punk2. The early days.", "punk2. 2020. About twenty-five minutes. Over before my snack is."],
        "marrow": ["marroW! The new one!", "marroW. Still getting to know this one. Love it already.", "marroW. Eighteen songs. An hour and eight minutes. I cleared my schedule.",
                   "marroW. First brakence album in four years. Worth the wait."],
    ]

    /// Little remarks about a particular track, a while into it, mixed in with `idle`.
    static let janeIdle: [String: [String]] = [
        "psychoboost": ["Danny Brown came back. Twice. I counted."],
        "star people": ["That sounded like broken glass. Was it me? It wasn't me."],
        "experimental skin": ["I'm following one sound in this. There are about six. I picked the bloopy one."],
        "turn up or die": ["Here comes the dubstep bit. *braces paper*"],
        "fadeoutz": ["Was that the Fortnite ping? It was. I'm sure it was.", "That's the soft guitar bit. Shh."],
        "professional vengeance": ["Every bleep in this is a little video game. I'm collecting them.", "That breakdown. Paramore, inside out. I'll keep saying it."],
        "jrjrjr": ["That loop underneath? Homeswitcher. 2021. I'd know it anywhere.", "JRJRJR came out on New Year's Day. To wake everyone up. I was awake."],
        "lips": ["Is it the noise bit yet? ...Not yet. ...NOW."],
        "video": ["Still strumming. Still waiting for the scream. I've been very patient."],
        "contingency song": ["No drums at all. I checked. Just wind and sirens."],
        "kodak moment": ["The synths are taking over. Porter Robinson to 100 gecs in one song."],
        "52 blue mondays": ["Amen break. Amen."],
        "magic i want u": ["Here's the Miami bass bit. *wiggles*"],
        "flash in the pan": ["Those guitars! I KNEW I'd heard them. Holding a Leech."],
    ]
    static let brakenceIdle: [String: [String]] = [
        "5g": ["That math-rock riff again. I'm finger-tapping. With my ears."],
        "caffeine": ["Here comes the Jersey club ending. *vibrates harder*"],
        "teeth": ["There's that ending. You'll hear it again. Later. Trust me."],
        "deepfake": ["Waltz, blow-out, math rock. I'm keeping score."],
        "introvert": ["Still going. Six minutes is a lot of introverting. I'm good at it."],
        "ready or not": ["I keep thinking about the puppets in that video."],
        "rosier/punk2": ["Wait for it. It explodes. ...There."],
        "crystallized": ["The voice is right up front in this. No fog. Nice."],
    ]

    /// Adds other spellings of a title to a pool, so "Rosier" and "rosier/punk2" both find it.
    private static func aka(_ d: [String: [String]], _ also: [String: String]) -> [String: [String]] {
        var d = d; for (k, v) in also { d[k] = d[v] }; return d
    }
}
