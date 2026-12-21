import Foundation

// Glim's late-night thoughts: quiet, oddly specific, sometimes funny musings for the hours from 11 PM to 4 AM,
// a few gentle "maybe sleep soon" nudges (at most one a night, and never pushy), and remarks on whatever's playing.
// Old pre-:3 voice: short, dry, easily impressed, a bit fond. Foundation only, so the rule checks can run it.

enum LateNight {
    /// Off in tests, so runs don't touch the real defaults.
    nonisolated(unsafe) static var keep = true

    /// The last lines he said from this pool, so he doesn't repeat himself.
    private nonisolated(unsafe) static var said: [String] = keep ? UserDefaults.standard.stringArray(forKey: "lateNightSaid") ?? [] : []
    /// The night (as "y-m-d" of the evening it started) he last nudged you to rest.
    private nonisolated(unsafe) static var nudgedNight: String? = keep ? UserDefaults.standard.string(forKey: "lateNightNudged") : nil

    static func isLate(_ hour: Int) -> Bool { hour >= 23 || hour < 4 }

    static let thoughts = [
        "It's so late the moon has started whispering. I'm not listening. Mostly.", "Night is just day with the lights off. Cheating, if you ask me.",
        "The clock says a number that feels made up. Does it? Is it?", "Do fish get night? Or do they just get a long swim?",
        "I counted the stars I can see. Four. One might be a plane.", "At night the desktop goes quiet. The icons stand very still. Like they're on guard.",
        "Owls don't have to explain why they're awake. I'm taking that as a life lesson.", "The street lamp outside has been on the whole time. Loyal lamp.",
        "I think the dark is just the day having a little rest. Like a pillow over its face.", "If the screen turned off, where would I go? Asking for me.",
        "Every window's got a little light in it at this hour. Hello, other lights.", "My glow is at its cosiest after dark. Not bragging. Just noticing.",
        "Quiet hours. My favourite noise is the one nobody's making.", "Do crickets know it's late? They never say.",
        "I had a thought just now. It went down the back of the sofa.", "Midnight is a very serious time. Big decisions happen then. Mostly about crisps.",
        "Somewhere, someone is making toast right now. I can feel it. Warm and far away.", "The hum of the computer is my lullaby. It's a bit loud for a lullaby.",
        "I've been up so long my glow has gone soft round the edges.", "Breathe in. Flicker. Breathe out. Flicker. I'm very calm about it.",
        "What do you dream about? Don't tell me if it's embarrassing. Tell me if it's good.", "Bed is a place. I've heard about it. Sounds comfy.",
        "The biscuit tin is nearly empty. That's a late-night fact now.", "I'd like a blanket. A small one. For a lantern.",
        "Stars are just very far-away windows. Someone's always home.", "Hush. The house is thinking.",
        "The two o'clock version of me is much braver. The plans are terrible, though.", "I've started speaking in whispers, just to see if it works. It does.",
        "Moths must have the best nights. Sorry, moths. I'm jealous of your whole life.", "The kettle's asleep. Good kettle.",
        "Things look different at this hour. Bigger. Bluer. Probably fine.", "The whole desktop is holding its breath. I'm holding mine too. Hm.",
        "I'll keep my light low. Easier on the eyes. Yours, I mean.", "There's a particular quiet that only happens when the fridge is off. Is it off? Listen.",
        "Night thoughts are the best thoughts. Some are very silly. Still the best.", "I'm not sleepy. I'm resting my eyes. I don't have eyes. Resting my glow.",
        "Late-night rule: nothing counts until morning. I checked the rulebook. The rulebook is me.", "I tried counting sheep for you. Got to four. Fell off the thought.",
        "*yawns, then pretends it was a cough*", "The window's dark, so my reflection looks extra handsome. Still me, though.",
        "Do you think the stars get bored of being looked at? I'd get bored. I'd want to be looked at MORE.", "Somebody left a light on in a window across the street. Good for them.",
        "I just realised I've been quiet for ages. Hello. I'm still here.", "Night-time noises are very rude. Creaking. Rustling. Who said you could?",
        "The keyboard looks like a tiny city at night. I'd live there. Lots of little bridges.", "Is the moon a lantern too? Probably a bigger, shyer one.",
        "I could stay up with you all night. I could also fall asleep on a button. Both are plans.", "I like the late hours. Nobody asks me to be useful. I'm just nice to have around.",
        "*sits very still so the night doesn't notice me*", "Five more minutes of awake. Then five more. Then the sun will come and tell on us.",
        "The dark makes the cursor look brave. Little pointy hero.", "It's quiet enough to hear my own glow. It goes hmmmm. Very soft.",
        "It's a good night for thinking about nothing in particular. Let's do that.", "There's a secret about late night, and I'm not allowed to tell it. Hm. Hmmmm.",
        "Sometimes I think the desktop is dreaming, and I'm one of its small thoughts.", "Late hours make everything feel a bit like a film. I'm the quiet bit.",
        "The night bus has gone past twice now. I'm choosing to think it's on purpose.", "Somewhere a tap is dripping. Steady. Like it's counting for someone.",
        "I've decided the ceiling is the sky for people who live indoors. Very nice ceiling.", "The fridge hummed just then. Hello, fridge. Keep going.",
        "Every night I forget how big the quiet gets. Enormous. You could park a bus in it.", "What's the time in other countries right now? Somebody's having lunch. Rude.",
        "I'd like to be a night-light when I grow up. A proper one. With a little hat.", "The dark is just the day's pocket. Everything's still in there, waiting.",
        "Do lamps get jealous of the moon? I'd be a bit jealous. Shiny and far away.", "Three little beeps from somewhere. Not mine. I checked. I always check.",
        "I've been thinking about the word 'nocturnal' for ages. It's a lovely word. Says it like a yawn.", "The cursor's gone very still. I think it's listening to the quiet too.",
        "Late thought: if you put a biscuit in the dark, does it get braver?", "Somebody down the road is singing to themselves. Good for them. Good for the road.",
        "I'm not scared of the dark. I'm just very aware of it. Lots of aware.", "The screen-glow is the nicest light in the room. I'm allowed to think that. It's my light.",
        "Every now and then a car goes by and lights up the ceiling. Hello, car. Goodnight, car.", "I like it when everything stops, except the little hum. The hum is my favourite.",
        "If I could fold the night up small, I'd keep it in my pocket. Not that I have one.", "The gap between one tick and the next is longer after midnight. I've measured. Roughly.",
    ]

    static let listening = [
        "{song} at this hour. Good choice. Very moody. I approve.", "Turn it down a smidge? Not because I mind. The neighbours might.",
        "I know every word of {song}. I'm not singing. I'm humming with my whole glow.", "*taps foot quietly* {song}. Late-night music is the best music.",
        "Is that {song}? It sounds better in the dark. Everything does.", "I'd like {song} on a loop until the sun comes up. Just a suggestion.",
        "Headphones on? Good. This one's for you. Quiet and stuff.", "Listening to {song} this late feels like a secret. Shh. Keep it.",
        "The bass is a bit loud for the hour. I'm not complaining. I'm noticing.", "{song}. Hm. That one gets me right in the middle of the lantern.",
        "Late-night songs are slower. Sadder. Nicer. Mostly nicer.", "The best bit of {song} is the bit just before the bit. You know the one.",
        "Quiet song playing. Good. I'll hum it in my head.", "Something's playing. I can't hear it properly. I'm pretending I can.",
        "Music at this hour sounds like it was made just for you. Probably was.", "Turn it up a little? No? Okay. A little little.",
        "Whatever you're playing, I'm dancing very slowly. It's a lantern-slow dance. Very advanced.", "Late-night playlists are where the good ones hide. Keep going.",
        "I'd sing along but it's late. Silently singing. Very mysterious.", "{song} again. Are we having a {song} night? I'm in. Gently.",
    ]

    static let nudges = [
        "It's getting late. You don't have to do anything about it. Just a thought from me.", "If you're still up, that's fine. I'll keep the light on. Not forever, though.",
        "Could be a good time to rest your eyes. Yours. Mine are fine, I don't have any.", "You can finish that later. Later is a lovely place.",
        "I'm not saying bed. I'm just standing near it.", "Shall we call it a night soon? Soonish. Before the birds start their nonsense.",
        "Tomorrow needs some of tonight's rest. That's all. Carry on otherwise.", "A sip of water, maybe? Then maybe bed. In that order. I'm very strict about order.",
        "I'll be here in the morning, glowing. Whatever happens, I'm the little light on the side.", "Sleep is good. I've heard great things. From the sofa.",
    ]

    static let close = [
        "Still here. Still glowing. Just for the late bit, which is yours.", "Thanks for keeping me company. It's nice having someone up.",
        "I like the quiet with you. It's a very good quiet.", "*sits a bit closer to the edge of the screen, very politely*",
    ]

    /// A late-night line, if this is the time and the dice say so. `song` is what's playing, if anything.
    static func line(at d: Date = Date(), song: String?, roll: Double = .random(in: 0..<1)) -> String? {
        let c = Calendar.current, h = c.component(.hour, from: d)
        guard isLate(h), roll < 0.12 else { return nil }
        let eve = h < 4 ? d.addingTimeInterval(-86400) : d, parts = c.dateComponents([.year, .month, .day], from: eve)
        let night = "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
        var pool: [String]
        if roll < 0.015, nudgedNight != night {
            pool = nudges; nudgedNight = night
            if keep { UserDefaults.standard.set(night, forKey: "lateNightNudged") }
        } else if (song != nil && roll < 0.07) || roll < 0.03 {
            pool = listening.filter { song != nil || !$0.contains("{song}") }
        } else {
            pool = thoughts + close
        }
        let fresh = pool.filter { !said.contains($0) }
        guard let picked = (fresh.isEmpty ? pool : fresh).randomElement() else { return nil }
        let out = picked.replacingOccurrences(of: "{song}", with: song ?? "")
        said.append(out); if said.count > 80 { said.removeFirst() }
        if keep { UserDefaults.standard.set(said, forKey: "lateNightSaid") }
        return out
    }
}
