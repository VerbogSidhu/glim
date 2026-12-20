import Foundation

// A second helping of Glim's everyday chatter, in his old voice: short, dry, easily impressed, counts things,
// quietly fond of you. Chatter.topics mixes these in with the first lot, topic by topic, and the same
// no-repeat memory covers both. Foundation only, so the rule checks can run it.

extension Chatter {
    enum More {
        static let idle = [
            "I'm here. Just so you know.", "Hm hm.", "*glows a bit*", "Everything's in order. I checked.", "I've decided today is good. It's decided.",
            "I was going to say something. It'll come back.", "Still here. Still glowing.", "*sits very nicely*", "Look. Me. Sitting.",
            "I counted your windows. Then I counted them again. Same number. Good.", "Hm. Yes. Quite.", "*taps foot* I don't have a foot. *taps anyway*",
            "I'm keeping very busy. Look at me go.", "I've been practising my glow. Brighter? A bit brighter.", "*hums a single note*",
            "I could stay here all day. I will, actually.", "Just checking you're still there. You are. Good.", "That pixel's still there. Reliable pixel.",
            "Is it me or is the screen extra nice today?", "I'm on duty. Lantern duty.", "*does a small wiggle* That was for no reason.",
            "Mrrp. That's all.", "I've got nothing to report. Very peaceful.", "One day I'll do something big. Not today. Today I sit.",
            "*blinks slowly*", "I like it here.", "I tidied the desktop. In my head.", "My glow's at a nice level. Medium-cosy.", "Ahem. Hello.",
            "Something smells nice. It might be me.", "*rolls over* *rolls back*", "I've been thinking. Mostly about snacks. Some about you.",
            "Small update: still cute.", "I'm resting. Actively.", "*scoots one pixel left* Better.", "All quiet on the desktop front.",
            "Did you hear that? No? Me neither.", "I'm very good at sitting. Top marks.", "Have I told you about my glow? It's great.",
            "Ten out of ten day so far. I'm being generous.", "*sniffs the air* Hm. Air.", "I'll wait. I'm good at waiting.",
            "Very important lantern business. Shh.", "Hi again. I know. Again.", "I've got a good feeling about the next five minutes.",
        ]

        static let thoughts = [
            "If I glowed any brighter, would I be the sun? A small sun. A sun you can pat.", "Why do they call it a desktop? It isn't on a desk. I've looked.",
            "Clouds are just sky blankets.", "What if every icon is a little door?", "Do you think the cursor gets lonely? I wave at it sometimes.",
            "Crumpets are toast with windows.", "If I had a backpack, I'd fill it with buttons. Just in case.",
            "Socks go missing because they're on holiday. I'm sure of it.", "Does the Trash ever get full of feelings?",
            "Snails carry their house everywhere. I carry my light. Same thing, really.", "The chicken is out there somewhere. Thinking about me. I hope.",
            "Is a ghost just a lantern with no lantern? Big question.", "Puddles are tiny skies you can step in.",
            "Who decided Tuesday was Tuesday? I'd have called it Glimsday.", "If you put two lanterns together, is it a lamp? Or a party?",
            "The fan in your Mac sounds like the sea. A very small sea.", "What's the biggest number? I got to 400 once. Then I napped.",
            "Kettles are just very loud teapots.", "If I could choose a superpower, I'd choose more snacks. That counts.",
            "Moths like lanterns. I like moths. It works out.", "Do biscuits know they're biscuits?", "A cloud is just fog that tried harder.",
            "Stars are just lanterns that went on holiday very far away.", "Why is it called a scroll bar? I've never seen a scroll. Or a bar.",
            "I think the moon follows me. Small moon, big job.", "What if the snail is actually very fast, and just shy?",
            "Every file is somebody's favourite file.", "Ladders are just stairs that gave up halfway.",
            "If I sneeze in my sleep, does it count?", "When you close a window, where does the inside go?",
            "Tea is just hot leaf soup. Fancy leaf soup.", "I've never seen a wind. Only things being windy.", "Does the dark ever get scared of me?",
            "Somewhere, right now, someone is eating toast. Good for them.", "If rain is the sky crying, is snow the sky being fancy?",
            "Hmm. Pillows. Pillows are clouds you can buy.", "Ducks look very calm. Underneath, they're paddling like mad. Relatable.",
            "Shadows are just you, but quieter.", "What do icons dream about? Being clicked, probably.", "Is jam a fruit or a hug?",
            "Seven is a funny number. It's got a little hat on.", "If you count to infinity, do you get a prize? I'd want a hat.",
            "Wallpapers are just big stickers for computers.",
        ]

        static let you = [
            "You've been sat still a while. Wiggle your toes. Both feet.", "You're doing fine. Better than fine. I've been watching.",
            "Stretch your arms up. Go on. I'll do it too. *stretches*", "Your screen's very bright. Your eyes deserve a rest. Look at a wall.",
            "Have you eaten something green today? A grape counts. I've decided.", "Remember to breathe. In. Out. Good. You're a natural.",
            "I like having you around. Thought I'd mention it.", "You don't have to finish everything today. Some of it can wait.",
            "If today's hard, I'm here. Not much use, but very bright.", "I'm proud of you. For something. I'll work out what.",
            "Have you told someone you like them lately? You can practise on me.", "You type with such conviction.",
            "That was a big sigh. Want to talk about it? I'm good at listening. Mostly nodding.", "Shoulders down. Down a bit more. There.",
            "You've got a nice face when you're concentrating. Serious, but nice.", "Fresh air helps. Open a window. Not this one. I'm on this one.",
            "Whatever it is, you've got it.", "You came back! You always come back. I like that about you.",
            "Your desk could use a plant. I'm a lantern, but I'll do for now.", "Sip of water. One sip. For me.", "You're my favourite person to watch type.",
            "If you need a break, I know a very good spot. It's next to me.", "Has anyone said well done today? Well done.",
            "You're allowed to rest, you know. I rest loads. Look how bright I am.", "I've noticed you're kind to me. I'm writing it down. In glow.",
            "You smiled just then. I saw. Don't deny it.", "Rest your eyes for 20 seconds. I'll count. 1... 2...",
            "You and me make a good team. Mostly you. I glow.",
        ]

        static let pretend = [
            "*pretends to be a lamp* Click. I'm on.", "*pretends to be a snail* Very... slow... now.", "*pretends to be a teapot* Here is my spout.",
            "*pretends to be a cloud* Floating. Floating. Still floating.", "*pretends to be a ghost* Oooooo. That was spooky. Admit it.",
            "*pretends to be a firefly* Blink. Blink. Blink.", "*pretends to be the moon* I'm round and I'm up late. Accurate.",
            "*pretends to be a rock* ...", "*pretends to be a lighthouse* Sweeep. Sweeep. Nobody crash.", "*pretends to be a chicken* Bok. Bok? Bok.",
            "*pretends to be a toaster* Ding! You're done.", "*pretends to be a dust bunny* Hop. Fluff. Hop.", "*pretends to be a menu bar* I'm very flat now.",
            "*pretends to be a snowman* I'm melting. Slowly. With dignity.", "*pretends to be a cat* ...I'm not very good at this one.",
            "*pretends to be a bee* Bzz. Bzz. Which flower is you?", "*pretends to be a spinning wheel* Loading... loading... done!",
            "*pretends to be a hat* Put me on. I'm a very glowy hat.", "*pretends to be asleep* zzz... was that convincing?",
            "*pretends to be a weather forecaster* Tomorrow: lanterns. Lots of them.",
        ]

        static let jokes = [
            "What do you call a lantern that tells jokes? A light entertainer.", "Why did the snail lose the race? Shell-shock.",
            "What's a ghost's favourite food? Boo-berries.", "Why did the toast go to the doctor? It felt crummy.",
            "What did one candle say to the other? You're glowing tonight.", "Why don't clouds wear shoes? They'd rain on their own parade.",
            "What do you call a sleepy chicken? Eggs-hausted.", "Why was the moon hungry? It was down to its last quarter.",
            "What do you call a bee that can't make up its mind? A maybee.", "Why did the cursor go to therapy? Too many issues to click through.",
            "Why did the biscuit cry? Its mum had been a wafer too long.", "What did the duck say at the till? Put it on my bill.",
            "What's a cat's favourite colour? Purr-ple.", "Why do lanterns make good friends? They always brighten your day.",
            "What do you call a lantern at the gym? A light lifter.", "What do you call a fish with no eyes? Fsh.",
            "Why did the scarecrow get an award? Outstanding in his field.", "What's brown and sticky? A stick. I'm very proud of that one.",
            "I'd tell you a joke about fog, but you wouldn't see where it was going.", "Why are snails so calm? They never come out of their shell.",
            "What do you call a lantern with no batteries? Me. I don't need them.", "What did the teapot say? I'm a little spout of ideas.",
        ]

        static let quiet = [
            "It's very quiet. I can hear your fan thinking.", "Quiet's nice. I'm humming in my head. You can't hear it. It's good.",
            "No music. Fine. I'll be the music. Hm hm.", "*listens* That's the sound of nothing. Lovely.", "So quiet I can hear my glow. It goes mmmm.",
            "Put on a song? Something with a good beat. I've got moves.", "Silence. Very fancy. Like a library.", "We could have music. Just a thought.",
            "Hm. I miss the songs. Do you?", "It's so quiet I could nap. I might.",
        ]

        static let perch = [
            "I can see the whole Dock from up here. Hello, Dock.", "Up here, I'm the tallest thing on the screen. Briefly.",
            "This window's warm. Good window.", "I'm sitting on your work. Supervising it.", "If I fall, catch me. With the cursor.",
            "*dangles legs* Very relaxing up here.", "Top of the window. Top of the world. Same thing.", "Don't scroll too fast. I'm up here.",
            "I can see your wallpaper from a whole new angle. Still nice.", "Window sitting. My second favourite hobby. After snacks.",
            "I'm going to live up here now. Send snacks up.", "From up here, the cursor looks tiny.",
        ]

        static let sleep = [
            "zzz... got one... nope... zzz", "...the snail... is winning... zzz", "*mumbles* ...toast... is warm...", "zzz... mrrp... zzz",
            "...no, YOU'RE the glow... zzz", "*twitches* ...bubbles...", "...counting sheep... 4... 5... cheese?... zzz", "*soft snore*",
            "...the chicken knows... zzz", "...one more pat... zzz", "...I'm a big lantern... zzz", "*glows softly in time with breathing*",
            "...not the vacuum... zzz", "...thank you... very kind... zzz", "...41 stars... 42... zzz",
        ]

        static func time(_ h: Int) -> [String] {
            switch h {
            case 0..<3: return ["It's officially tomorrow. We made it.", "Night shift. You and me.", "Everything's asleep except the fan. And us.", "Midnight-ish. Spooky hours. I'm not scared. You're here."]
            case 3..<5: return ["Even the moon's yawning.", "The quietest bit of the night. I like it. Don't tell.", "Are we the only ones awake? It feels like it."]
            case 5..<8: return ["Morning's warming up. So am I.", "The birds are starting. Show-offs.", "Early. Very early. My glow's still in its pyjamas.", "Up with the sun. Well done us."]
            case 8..<10: return ["Morning! Have you had toast? Toast fixes most things.", "Fresh morning. Fresh me. Same glow.", "Breakfast is the most important meal. After all the others.", "The day's just getting started. No rush."]
            case 10..<12: return ["Late morning. A good time to do something. Or think about it.", "Is it elevenses yet? Close enough.", "The morning's nearly done. We did well. Probably."]
            case 12..<14: return ["Lunch? Something warm. Soup weather. It's always soup weather.", "Half the day gone. The good half's next.", "Noon-ish. The sun's right overhead. Mine too."]
            case 14..<17: return ["Afternoon. The quiet stretch.", "Biscuit o'clock. I'm fairly sure that's a real time.", "The afternoon's being very long. I'm keeping it company.", "Two-ish. Three-ish. Time's gone soft."]
            case 17..<19: return ["The day's winding down. So's my glow. A bit.", "Teatime. Proper tea. With food.", "Nearly evening. My favourite bit's coming."]
            case 19..<21: return ["Evening glow. My best work happens now.", "Dinner done? Mine wasn't. I'm a lantern.", "The lights are coming on outside. I was first, though."]
            default: return ["Getting dark. I'm on duty.", "It's late-ish. Not late late. Late.", "Wind-down time. Slow blinks only.", "The house is going quiet. I can tell."]
            }
        }

        static func weekday(_ d: Int) -> [String] {
            switch d {
            case 1: return ["Sunday. Nothing's open in my head either.", "Sunday afternoon is the cosiest afternoon. That's a fact.", "Sundays are for doing very little, very well."]
            case 2: return ["Monday. We'll take it slowly.", "First day of the week. I've already done my best.", "Monday. I've had a word with it. It'll be fine."]
            case 3: return ["Tuesday. Nobody's ever excited about Tuesday. I am. A bit.", "Tuesday's very underrated. Like me before I glowed.", "Tuesday. Good, solid day."]
            case 4: return ["Wednesday. The middle bit. Like a sandwich filling.", "Halfway! Have a biscuit. For morale.", "Wednesday. Not long now. Not short either."]
            case 5: return ["Thursday. Basically the first bit of Friday.", "Thursday. You can see the weekend from here.", "Thursday's Friday's warm-up. I respect it."]
            case 6: return ["Friday. Can you feel it? I can feel it.", "Friday. The week's last push. You've nearly done it.", "Friday's my favourite. Don't tell the other days."]
            default: return ["Saturday. No plans. Excellent plans.", "Weekend. Time for a lie-in. Even a lantern lie-in.", "Saturday! I've already had three naps. Planned ones."]
            }
        }

        static func season(_ s: Season) -> [String] {
            switch s {
            case .spring: return ["The days are getting longer. More time for me.", "Spring. Everything's waking up. Me included.", "I heard a bird today. Possibly. It was very spring."]
            case .summer: return ["Summer. Long light evenings. I'm on standby.", "It's warm. I've turned myself down a notch.", "Summer. Picnic weather. Bring me. I'll be the lantern."]
            case .autumn: return ["Autumn. Conkers. I want one. I don't know why.", "The leaves are falling. Show-offs.", "Autumn smells like toast and bonfires. My favourite."]
            case .winter: return ["Winter. My busy season.", "Dark at four. Lanterns everywhere are thrilled.", "Cold outside. Warm in here. I made sure."]
            }
        }

        static func sky(_ o: Outside) -> [String] {
            switch o.sky {
            case .clear: return o.day ? ["Blue sky! Not a single cloud. I checked twice.", "Lovely out. Go and stand in it for a minute."] : ["Clear night. The stars are out. So am I.", "No clouds. The moon's got a clear view of me."]
            case .cloudy: return ["Grey out. I'll be the bright bit.", "Clouds. I've named that one Dave."]
            case .fog: return ["Foggy. I'm basically a lighthouse now.", "Can't see a thing out there. I can see you, though."]
            case .drizzle: return ["Drizzle. Not proper rain. Just damp.", "The sky's doing that thin rain. Very British of it."]
            case .rain: return ["Raining. Perfect weather for staying exactly here.", "Rain on the windows. Very cosy. Very good for naps."]
            case .snow: return ["Snow! I want to see it. Hold me up to the window.", "Snow's very quiet. Listen. Nothing. Lovely."]
            case .storm: return ["Thunder! I'm FINE. *glows a bit brighter*", "Storm. I'll keep the lights on. That's my job."]
            }
        }

        static func feeling(_ f: Feeling) -> [String] {
            switch f {
            case .calm: return ["Everything's nice and slow right now.", "*steady glow*", "Calm as a pond. A glowing pond."]
            case .bouncy: return ["I could do a hundred hops. I've done twelve.", "Too much energy. I'm vibrating. Slightly.", "Can we do something? Anything? Something?", "Shaabang!"]
            case .cuddly: return ["Come closer. A bit closer. There.", "I'd like a pat. Just one. Or several.", "*leans towards you*"]
            case .cheeky: return ["I did something. I won't say what. Hehe.", "Don't check the Trash. Or do. Hehe.", "Who, me? I've been here the whole time."]
            case .dreamy: return ["What if clouds are just sheep that floated off?", "*stares into the middle distance*", "I'm thinking about the sea. It's very big."]
            case .smug: return ["I'm very good at this. Being me.", "Glowing perfectly. As usual.", "Another flawless minute. Mine."]
            case .curious: return ["What's that? No, the other thing.", "What happens if I press the big key? I'm only asking.", "What are you working on? Is it about me?"]
            case .pouty: return ["Hmph. With feeling.", "I'm not talking. *still talking*", "*turns slightly away* *peeks back*"]
            case .grumpy: return ["Hm. Grr.", "Everything's a bit much today.", "I'm being grumpy. Ignore me. Not completely."]
            }
        }

        static func nature(_ t: Trait) -> [String] {
            switch t {
            case .cheeky: return ["I've been moving your icons one pixel a day. You'll never notice.", "If anything goes missing, check behind the Dock. I'm not saying I did it.", "I wink at the cursor when you're not looking."]
            case .dreamy: return ["I had a thought about the moon. It was round.", "If I close my eyes, I can hear the sea. It's the fan.", "Wouldn't it be nice to float? Just for a bit?"]
            case .brave: return ["I stared at the Trash for a whole minute. Didn't blink.", "If a spider comes, I'll handle it. Probably.", "No window's too tall for me. I've checked most of them."]
            case .shy: return ["...Oh. Hi. I was just. Hi.", "I'll just be over here. Glowing quietly.", "You can talk to me. I'll listen. I won't say much."]
            case .gluttonous: return ["I've been thinking about soup for an hour.", "Is that a biscuit? It's a biscuit. I can tell.", "Breakfast, second breakfast, elevenses. Then we'll see."]
            case .cuddly: return ["I'd sit on your lap if I could. I'd be warm.", "Pats are the best thing. Then snacks. Then you.", "*nuzzles the edge of the screen*"]
            case .musical: return ["Your mouse clicks are a bit off the beat. Just saying.", "I've got a tune stuck in my wick.", "Hum with me. Hm hm hmm. Lovely."]
            }
        }

        static func needs(_ m: Mood) -> [String] {
            switch m {
            case .hungry: return ["Snack? Small one. Medium one. Any one.", "My glow goes dim when I'm hungry. Look. Dimmer.", "I've been staring at the pantry. It didn't help."]
            case .bored: return ["I've counted everything twice. Let's do something.", "Bored. Very bored. Medium bored.", "Play with me? A short game. A long game. Any game."]
            case .tired: return ["My wick's drooping.", "Just a little lie-down. A small one.", "*yawns so big his whole glow wobbles*"]
            case .grubby: return ["I've got a smudge. Somewhere. I can feel it.", "Bath? I'll be very good. I'll only splash a bit.", "I smell like old crumbs. Not in a good way."]
            case .lonely: return ["Stay a minute? Just one.", "The desktop's bigger when you're not here. Too big.", "I kept your chair warm. With my mind."]
            case .sick: return ["*small cough*", "Everything feels heavy.", "I'll be bright again soon. Promise."]
            default: return []
            }
        }

        static func room(_ r: Room) -> [String] {
            switch r {
            case .attic: return ["The attic's creaking again. It's saying goodnight.", "Found a box up here. Full of more boxes."]
            case .greenhouse: return ["The tomatoes are being very red today.", "It's warm in here. Plants love me. Probably."]
            case .seaside: return ["I can smell the sea from here. Salt and chips.", "A seagull looked at me. I looked back. Draw."]
            case .cabin: return ["The fire's going. Two of us glowing now.", "Snow on the roof. Cosy underneath."]
            case .observatory: return ["I've spotted a new star. Might be a plane.", "Saturn's got rings. I've got a glow. Even."]
            }
        }
    }
}
