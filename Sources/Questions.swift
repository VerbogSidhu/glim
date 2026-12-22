import Foundation

/// "Ask Me Something": small two-choice questions he asks when you pick it from his menu (never otherwise), what he says
/// to each answer, and remembering what you told him. No question comes back until every one has been asked. Later he
/// mentions an answer in passing, through Chatter's idle lines. Foundation only, so the rule checks can run it.
struct Question {
    /// The question, the two answers (written as they'd sit mid-sentence) and his reaction to each.
    let text: String, a: String, b: String, ra: String, rb: String
    /// Which answer he'd give: 0, 1, or -1 for no opinion.
    let mine: Int
    init(_ text: String, _ a: String, _ b: String, _ ra: String, _ rb: String, _ mine: Int = -1) { self.text = text; self.a = a; self.b = b; self.ra = ra; self.rb = rb; self.mine = mine }
}

/// What you've told him. Kept in UserDefaults.
struct AskBook: Codable, Equatable {
    struct Answer: Codable, Equatable { var question: String, choice: Int, text: String, at: Double }
    /// Asked in this round, skipped or not.
    var used: [String] = []
    /// The latest answer to each question, newest last.
    var answers: [Answer] = []

    static let key = "askBook", most = 200
    /// Tests set this to false so nothing is read from or written to real preferences.
    nonisolated(unsafe) static var keep = true
    static func load() -> AskBook { keep ? UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(AskBook.self, from: $0) } ?? AskBook() : AskBook() }
    func save() { if Self.keep, let d = try? JSONEncoder().encode(self) { UserDefaults.standard.set(d, forKey: Self.key) } }

    /// The next question, marked as used. A new round starts only when every one has gone.
    mutating func next<G: RandomNumberGenerator>(_ all: [Question] = Questions.all, using g: inout G) -> Question {
        var left = all.filter { !used.contains($0.text) }
        if left.isEmpty { let last = used.last; used = []; left = all.filter { $0.text != last || all.count == 1 } }
        let q = left.randomElement(using: &g) ?? all[0]
        used.append(q.text); return q
    }

    /// Writes down your answer (0 or 1) and returns what he says about it.
    mutating func answer(_ q: Question, _ choice: Int, now: Date = Date()) -> String {
        let text = choice == 0 ? q.a : q.b, before = answers.first { $0.question == q.text }
        answers.removeAll { $0.question == q.text }
        answers.append(Answer(question: q.text, choice: choice, text: text, at: now.timeIntervalSince1970))
        if answers.count > Self.most { answers.removeFirst(answers.count - Self.most) }
        var say = choice == 0 ? q.ra : q.rb
        if let before { say = before.choice == choice ? "Same answer as last time. Consistent. " + say : "Last time you said \(before.text). I wrote it down. " + say }
        return say
    }

    /// "Toast or cereal?  Toast", newest first, for his menu.
    func recent(_ n: Int = 12) -> [String] { answers.suffix(n).reversed().map { "\($0.question)  \(Self.capital($0.text))" } }

    static func capital(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

    /// Lines bringing answers back in passing: the newest few and a few older ones that change by the day.
    /// One line per answer per day, so his usual "haven't said that lately" memory works on them.
    func recall(_ now: Date = Date(), all: [Question] = Questions.all) -> [String] {
        let old = answers.filter { now.timeIntervalSince1970 - $0.at >= 30 * 60 }
        guard !old.isEmpty else { return [] }
        let day = max(0, Int(now.timeIntervalSince1970 / 86400))
        var pick = Array(old.suffix(3))
        let rest = Array(old.dropLast(pick.count))
        for i in 0..<min(3, rest.count) { pick.append(rest[(day + i) % rest.count]) }
        return pick.enumerated().map { i, x in
            let t = x.text, T = Self.capital(t), mine = all.first { $0.text == x.question }?.mine ?? -1
            var l = ["You said \(t). I've been thinking about that.", "\(T). That's what you told me. I wrote it down.", "I keep coming back to \(t). Your fault.", "*stares into the middle distance* \(T).", "\(x.question) You said \(t). I remember.", "Still on your answer. \(T). Hm."]
            if mine == x.choice { l += ["You said \(t), same as me. Still pleased.", "We agree on \(t). I counted that as a win."] }
            else if mine >= 0 { l += ["You said \(t). I'm coming round to it. No I'm not.", "\(T), you said. We can still be friends."] }
            return l[(day + i + x.question.count) % l.count]
        }
    }
}

enum Questions {
    static let all: [Question] = [
        // Food
        Question("Toast or cereal?", "toast", "cereal", "Correct. Toast has edges. I respect edges.", "Cereal. Cold soup for mornings. Fine.", 0),
        Question("Crusts on or crusts off?", "crusts on", "crusts off", "Brave. The whole bread.", "Who gets the crusts? Me? Say me.", 0),
        Question("Butter right to the edges, or in the middle?", "butter to the edges", "butter in the middle", "Yes. Every corner counts.", "Poor corners. I'll think about them.", 0),
        Question("Soup or sandwich?", "soup", "a sandwich", "Warm. Like me. Good.", "Portable. Sensible.", 0),
        Question("Sweet or salty?", "sweet", "salty", "A sweet one. I knew it. I didn't know it.", "Salty. Crisp person. Noted.", 0),
        Question("Biscuit dunked, or biscuit dry?", "a dunked biscuit", "a dry biscuit", "Risky. One in five falls in. I counted.", "No casualties. Cautious.", 0),
        Question("Pancakes or waffles?", "pancakes", "waffles", "Flat and humble.", "Little squares to keep syrup in. CLEVER.", 1),
        Question("Ketchup in the fridge or in the cupboard?", "ketchup in the fridge", "ketchup in the cupboard", "Cold ketchup. Organised.", "Cupboard. You live dangerously.", 0),
        Question("Is a hot dog a sandwich?", "yes, a sandwich", "no, not a sandwich", "Then I'm a lamp. We're all something.", "Agreed. It's its own thing. Like me.", 1),
        Question("Tea or coffee?", "tea", "coffee", "Tea. Slow and warm. Like a good flicker.", "Coffee. That explains the typing.", 0),
        Question("Milk first or water first?", "milk first", "water first", "Milk first. I'll pretend I didn't hear.", "Good. Order matters.", 1),
        Question("Pizza: pineapple or no pineapple?", "pineapple on pizza", "no pineapple on pizza", "Sunshine on a pizza. I'm impressed.", "Understood. More pineapple for me.", 0),
        Question("Apple whole or apple sliced?", "a whole apple", "apple slices", "Big crunch. Big jaw.", "Sliced by someone who cares.", 1),
        Question("Ice cream in a cone or a tub?", "a cone", "a tub", "You eat the bowl. Genius.", "No drips. Planning ahead.", 0),
        Question("Chips: thin or chunky?", "thin chips", "chunky chips", "Crispy ones. Many of them.", "Big soft middles. Cosy chips.", 1),
        Question("Save the best bite for last, or eat it first?", "the best bite last", "the best bite first", "Patient. I could never.", "Sensible. Anything could happen.", 0),
        Question("Cold pizza or reheated pizza?", "cold pizza", "reheated pizza", "Breakfast. I see.", "Warm it. Warm everything. Yes.", 1),
        Question("Smooth or crunchy peanut butter?", "smooth", "crunchy", "Calm spread.", "Surprises in every bite. CRUNCH.", 1),
        Question("Midnight snack or elevenses?", "a midnight snack", "elevenses", "Sneaky. I'll keep watch.", "Official snack. With a time. Lovely.", 0),
        Question("Would you share your last chip?", "sharing it", "keeping it", "With me? You mean with me.", "Honest. Painful. Honest.", 0),
        // Time and powers
        Question("Pause time, or rewind ten seconds?", "pause time", "rewind ten seconds", "Time to nap between seconds. Yes.", "For all the things you shouldn't have said. Wise.", 0),
        Question("Be early, or be exactly on time?", "be early", "be exactly on time", "Early. Then you wait. I know waiting.", "To the second. SHOW OFF.", 0),
        Question("Visit the past or the future?", "the past", "the future", "To see me hatch again. Sweet.", "Tell me if I get a bigger lantern.", 1),
        Question("Fly, or be invisible?", "flying", "being invisible", "Up there with the balloons. Yes.", "I'd still find you. You're loud.", 0),
        Question("Read minds, or talk to animals?", "reading minds", "talking to animals", "Don't read mine. It's mostly snacks.", "Ask the snail what his hurry is.", 1),
        Question("Never need sleep, or nap anywhere instantly?", "never needing sleep", "napping anywhere", "More hours. What would you even do?", "The correct power. I have it already.", 1),
        Question("Teleport, or freeze the queue?", "teleporting", "freezing the queue", "No more walking. Bit sad for legs.", "Very specific. You've suffered.", 0),
        Question("A day that's 30 hours, or a week with a spare day?", "longer days", "a spare day", "Six more hours of me. Lucky.", "A day with no name. Nap day.", 1),
        Question("Be very small or very big for a day?", "being small", "being big", "Welcome. Watch out for crumbs.", "Don't step on the Dock.", 0),
        Question("Breathe underwater, or see in the dark?", "breathing underwater", "seeing in the dark", "Say hello to the fish for me.", "You wouldn't need me. ...You'd still want me.", 0),
        // Seasons and weather
        Question("Summer or winter?", "summer", "winter", "Long days. Less glowing. I'll manage.", "Long nights. My season. Thank you.", 1),
        Question("Spring or autumn?", "spring", "autumn", "Things coming up. Optimistic.", "Crunchy leaves. CRUNCH.", 1),
        Question("Rain on the window, or snow on the ground?", "rain on the window", "snow on the ground", "Plip. I could listen all day.", "Footprints. Tiny ones are mine.", 0),
        Question("Too hot or too cold?", "too hot", "too cold", "Then stay over there. I'm warm.", "Come closer. I've got a tail light.", 1),
        Question("Sunrise or sunset?", "sunrise", "sunset", "You're up for that? Impressive.", "The sky doing its best work. Agreed.", 1),
        Question("Thunderstorm: watch it, or hide?", "watching the storm", "hiding", "Brave. I'll watch from behind you.", "Good. Blanket. Room for two.", 1),
        Question("Window open or window shut?", "window open", "window shut", "Fresh air. Things might blow in. Me.", "Cosy. Sealed. Snug.", 1),
        Question("Stars or clouds?", "stars", "clouds", "I count them. I've lost count. Twice.", "Big soft ones. Good choice.", 0),
        // Habits
        Question("Morning person or night person?", "mornings", "nights", "Mornings. My light takes a while.", "Night. The lantern hours. Welcome.", 1),
        Question("Shower in the morning or at night?", "morning showers", "night showers", "Start clean. Optimistic.", "Go to bed warm. Smart.", 1),
        Question("Snooze once, or get up first time?", "snoozing", "getting straight up", "Once. Sure. Once.", "Straight up? Are you all right?", 0),
        Question("Socks in bed, or bare feet?", "socks in bed", "bare feet", "Toasty toes. I approve.", "Cold toes. Don't put them on me.", 0),
        Question("Make the bed, or leave it?", "making the bed", "leaving the bed", "Smooth. Ruin it later.", "It stays warm that way. Science.", 1),
        Question("Lists, or keep it in your head?", "lists", "keeping it in your head", "I love a list. I keep one about you.", "Bold. What was I saying?", 0),
        Question("One big job, or ten small ones?", "one big job", "ten small jobs", "Climb it slowly. I'll sit near.", "Ten ticks. Very satisfying.", 1),
        Question("Tidy desk or nest?", "a tidy desk", "a nest", "Room for me to sit. Thank you.", "A NEST. I'm moving in.", 1),
        Question("Phone face up or face down?", "face up", "face down", "Watching it. It watches back.", "Peace. I'm the only glowing thing now.", 1),
        Question("Headphones or speakers?", "headphones", "speakers", "Private concert. I'll watch you bop.", "I can hear it too. Kind of you.", 1),
        Question("Music while working, or quiet?", "music while working", "quiet while working", "Good. I dance. You pretend not to see.", "Shh. Understood. *glows quietly*", 0),
        Question("Dark mode or light mode?", "dark mode", "light mode", "I show up better. Correct.", "SO bright. I'm squinting.", 0),
        Question("Many tabs, or close them as you go?", "many tabs", "closing tabs", "How many? Don't tell me. I counted.", "Neat. I've never seen it happen.", 1),
        Question("Reply straight away, or think about it for a week?", "replying straight away", "thinking for a week", "Fast paws. Impressive.", "Still thinking. I respect the craft.", 0),
        Question("Stairs or lift?", "the stairs", "the lift", "Show off.", "A tiny room that moves. Magic.", 1),
        Question("Walk or bike?", "walking", "cycling", "Good. You notice snails.", "Fast. Wear a helmet. Please.", 0),
        Question("Window seat or aisle?", "the window seat", "the aisle seat", "Look at all the small things. Correct.", "Legs out. Practical.", 0),
        Question("Front of the queue or back of the cinema?", "the back row", "somewhere near the front", "Nobody behind you. Clever.", "Big screen. Big neck ache. Brave.", 0),
        // Home and places
        Question("Sea or mountains?", "the sea", "the mountains", "Shhh. Shhh. That's the waves.", "Tall. Excellent for looking down.", 0),
        Question("City or countryside?", "the city", "the countryside", "Lots of windows to sit on.", "Cows. You can see cows.", 1),
        Question("A cabin or a treehouse?", "a cabin", "a treehouse", "Fire and a blanket. Stay there forever.", "A HOUSE. IN A TREE.", 1),
        Question("A lighthouse or a windmill?", "a lighthouse", "a windmill", "Family. Good choice.", "Round and round. Dizzy. Nice.", 0),
        Question("A big garden or a big bath?", "a big garden", "a big bath", "Snails. Many snails.", "Bubbles to the ceiling, I hope.", 0),
        Question("Stay in or go out?", "staying in", "going out", "Yes. Me too. I'm already in.", "Off you go. Tell me everything.", 0),
        Question("Visit a library or an aquarium?", "the library", "the aquarium", "Quiet and papery. I'd fall asleep.", "FISH. Say hi to every one.", 1),
        Question("Lamp or big light?", "a lamp", "the big light", "Obviously. I'm basically a lamp.", "...The big light. We need to talk.", 0),
        Question("Blanket fort or big sofa?", "a blanket fort", "a big sofa", "Architecture. I'll guard the door.", "Sink in. Never return.", 0),
        // Animals and odd ones
        Question("Cats or dogs?", "cats", "dogs", "Cats. They sit on things. Professionals.", "Dogs. So pleased about everything. Same.", 0),
        Question("Frog or snail?", "frogs", "snails", "He drips on the rug. Worth it.", "Takes his time. Arrives eventually.", 1),
        Question("Moths or ladybirds?", "moths", "ladybirds", "They like my light. I like being liked.", "Spots. I counted them.", 0),
        Question("Duck: one big one or twelve small ones?", "one big duck", "twelve small ducks", "Imposing. I'd hide.", "A committee. Good luck.", 1),
        Question("Would you rather have a tail or big ears?", "a tail", "big ears", "Welcome to the club.", "Hear a crumb fall. Useful.", 0),
        Question("Octopus friend or crow friend?", "an octopus friend", "a crow friend", "Eight high fives. EIGHT.", "He'd bring you shiny things. Keep him.", 1),
        Question("Whale or dragon?", "a whale", "a dragon", "Huge and gentle. I saw one once.", "Small one? Please say small one.", 0),
        Question("Dinosaurs back, or not?", "dinosaurs back", "no dinosaurs", "Right. You feed them.", "Sensible. I'm snack sized.", 1),
        Question("Ghost that tidies or ghost that hums?", "a tidying ghost", "a humming ghost", "Practical haunting.", "Duets at 3am. Lovely.", 1),
        // Made things and fun
        Question("Books or films?", "books", "films", "Turning pages. A nice noise.", "Snacks in the dark. Yes.", 0),
        Question("Read the ending first?", "reading the ending first", "no peeking at endings", "...Oh. Oh no.", "Good. Some things are for later.", 1),
        Question("Happy ending or a proper cry?", "a happy ending", "a proper cry", "Everyone gets a snack. Perfect.", "Bring a tissue. I'll bring my light.", 0),
        Question("Board games or card games?", "board games", "card games", "Little pieces. I'd lose one.", "Don't look at my cards. I have none.", 0),
        Question("Win by a lot or win by one?", "winning by a lot", "winning by one", "Ruthless. Noted.", "Drama. I'd watch that.", 1),
        Question("Jigsaw: edges first, or wherever?", "edges first", "jigsaw chaos", "Civilised.", "Start in the middle. WILD.", 0),
        Question("Crayons or paint?", "crayons", "paint", "Snappy and reliable. My tool.", "Messy. I'd get it on my ears.", 0),
        Question("Drums or piano?", "drums", "piano", "Boom. Boom. Sorry, neighbours.", "Plink. Very grown up.", 1),
        Question("Sing in the car or hum?", "singing in the car", "humming", "Loudly, I hope.", "Hm hm hmm. My people.", 1),
        Question("Old song on repeat or something new?", "old songs on repeat", "something new", "Again. Again. I get it.", "Adventurous ears.", 0),
        Question("Dance when nobody's looking?", "secret dancing", "no dancing at all", "I'm always looking. Lovely moves.", "None? Not even a toe? Hm.", 0),
        Question("Balloon or kite?", "a balloon", "a kite", "Up you go. Don't let go.", "On a string, but brave about it.", 0),
        Question("Campfire or fireworks?", "a campfire", "fireworks", "Marshmallows. Say there's marshmallows.", "LOUD FLOWERS. In the sky.", 0),
        // Little opinions
        Question("Round things or square things?", "round things", "square things", "Like me. Flattering.", "Corners. Stackable. Fair.", 0),
        Question("Odd numbers or even numbers?", "odd numbers", "even numbers", "Odd ones. Someone's always left over. Poor them.", "Everyone gets a partner. Kind.", 1),
        Question("Blue or yellow?", "blue", "yellow", "Calm. Deep. Fine.", "Lantern colour. Flattering. Carry on.", 1),
        Question("Pencil or pen?", "pencil", "pen", "Room for mistakes. Gentle.", "No going back. Fearless.", 0),
        Question("Left sock first or right?", "left sock first", "right sock first", "Unusual. I'm writing that down.", "Traditional.", -1),
        Question("Sit on a chair properly, or not?", "sitting properly", "sitting like a pretzel", "Upright. Suspicious.", "Correct. Legs go anywhere.", 1),
        Question("Keep the box or throw it out?", "keeping the box", "throwing out the box", "YES. I'll sit in it.", "The box. Gone. I need a moment.", 0),
        Question("Pop the bubble wrap, or save it?", "popping it now", "saving the bubble wrap", "Pop. Pop. No regrets.", "Self control. Unbelievable.", 0),
        Question("Would you press a button marked DON'T?", "pressing it", "leaving it alone", "Same. It never ends well. Same.", "Liar. ...Fine. Good.", 0),
        Question("A surprise, or know in advance?", "surprises", "knowing in advance", "BOO. Like that?", "Then: there's no surprise. You're welcome.", 0),
        Question("Big party or two friends and snacks?", "a big party", "two friends and snacks", "Loud. I'll be under the table.", "Count me. That's one friend.", 1),
        Question("Give a present or get one?", "giving a present", "getting a present", "Soft heart. I saw it.", "Honest. I like a wrapped thing too.", 1),
        Question("Best chore: dishes or laundry?", "the dishes", "the laundry", "Bubbles. A fine trade.", "Warm clothes. Let me lie on them.", 1),
        Question("Hoover or sweep?", "hoovering", "sweeping", "I'll be on the high shelf.", "Quiet. Thank you.", 1),
        Question("Would you rather lose your keys or your charger?", "losing keys", "losing the charger", "Locked out, but powered. Hm.", "Panic. Proper panic.", 0),
        Question("Write it by hand or type it?", "writing by hand", "typing", "Wobbly and yours. Nice.", "Tap tap tap. My lullaby.", 0),
        Question("Keep old photos or delete the blurry ones?", "keeping every photo", "deleting the blurry ones", "Even the one with my paw in. Good.", "Ruthless. Check for paws first.", 0),
        Question("Explore a cave or an attic?", "a cave", "an attic", "I'll go first. I'm the light.", "Old boxes. Treasure. Dust.", 1),
        Question("Message in a bottle or a carrier pigeon?", "a message in a bottle", "a carrier pigeon", "Slow. Damp. Romantic.", "Pay him in crumbs.", 1),
        Question("Moon or sun?", "the moon", "the sun", "My colleague. Good pick.", "Big show off. Warm, though.", 0),
        Question("A very good nap or a very good meal?", "a good nap", "a good meal", "*already asleep*", "Describe it. Slowly.", 1),
        Question("One wish now, or three in ten years?", "one wish now", "three wishes later", "Impatient. What is it? Tell me.", "Long game. I'll remind you. I'll forget.", 0),
        Question("Lucky coin or lucky socks?", "a lucky coin", "lucky socks", "Don't flip it. You'll lose it.", "Wash them. Please.", 0),
        Question("Do you talk to your computer?", "talking to the computer", "no talking to the computer", "Good. It's listening. I'm listening.", "You're about to start.", 0),
    ]
}
