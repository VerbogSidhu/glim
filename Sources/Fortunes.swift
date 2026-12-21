import Foundation

/// His lantern fortunes: once a day, from his menu, he glows and reads you a little one. Only ever a speech bubble.
/// Each one he's read goes in a log (newest first, kept in UserDefaults as `fortuneBook`), so he doesn't read you the same
/// one twice until he's been through the lot. Foundation only, so the rule checks can run it.
struct FortuneBook: Codable, Equatable {
    struct Entry: Codable, Equatable { var day: Int, text: String }
    var log: [Entry] = []

    static let key = "fortuneBook", most = 300, recent = 12
    /// Tests set this to false so nothing lands in real preferences.
    nonisolated(unsafe) static var keep = true

    static func load(_ ud: UserDefaults = .standard) -> FortuneBook { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(FortuneBook.self, from: $0) } ?? FortuneBook() }
    func save(_ ud: UserDefaults = .standard) { if Self.keep, let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }

    /// A calendar day as a number, 20261221, so days compare without time zones getting in the way.
    static func day(_ d: Date, _ cal: Calendar = .current) -> Int { let c = cal.dateComponents([.year, .month, .day], from: d); return (c.year ?? 0) * 10000 + (c.month ?? 0) * 100 + (c.day ?? 0) }
    static func date(_ day: Int, _ cal: Calendar = .current) -> Date? { cal.date(from: DateComponents(year: day / 10000, month: day / 100 % 100, day: day % 100)) }

    /// Whether he has already read one today.
    func readToday(_ d: Date = Date(), _ cal: Calendar = .current) -> Bool { log.first?.day == Self.day(d, cal) }

    /// Something he hasn't read you yet. Once they've all been read, the oldest come back, but never one of the last few.
    static func pick(avoiding used: [String], from pool: [String] = pool, roll: (Int) -> Int = { Int.random(in: 0..<$0) }) -> String {
        let fresh = pool.filter { !used.contains($0) }
        if !fresh.isEmpty { return fresh[roll(fresh.count)] }
        let lately = Array(used.prefix(recent)), back = pool.filter { !lately.contains($0) }
        return back.isEmpty ? pool[roll(pool.count)] : back[roll(back.count)]
    }

    /// Today's fortune, once. Nil if he's already read one today. Written into the log.
    @discardableResult mutating func read(_ d: Date = Date(), _ cal: Calendar = .current, roll: (Int) -> Int = { Int.random(in: 0..<$0) }) -> String? {
        guard !readToday(d, cal) else { return nil }
        let text = Self.pick(avoiding: log.map(\.text), roll: roll)
        log.insert(Entry(day: Self.day(d, cal), text: text), at: 0)
        if log.count > Self.most { log.removeLast(log.count - Self.most) }
        return text
    }

    /// The little words he puts in front, so it reads as him holding up the lantern.
    static let openers = ["*squints into the lantern*", "The lantern says:", "Okay. Lantern. Speak.", "*holds the lantern up to the light*", "The lantern has something to say.", "*peers in*"]

    static let pool: [String] = [
        // Music
        "You will hear a song tonight that makes you stop mid-step. Don't look at me like that. It's the lantern's idea.",
        "A bassline will find you on a bus. Let it. Nod along, nobody's looking.",
        "The next song you skip will be the one you needed. Give it ten seconds. Please.",
        "A drop is coming. I can't tell you when. I can only say: brace.",
        "An old track will come up on shuffle and you'll say 'oh, THAT one.' Tell it I said hello.",
        "Turn it up one notch. Just one. The lantern insists.",
        "A quiet bit is coming. Let it be quiet. Don't fill it with talking.",
        "The lyrics you mumble wrong will still be the best part of the day.",
        "You will learn a chorus by accident and sing it wrong for a week. Worth it.",
        "Somewhere a song is being finished about a thing you did this morning. It's mostly about the toast.",
        "Your favourite song is sitting in a folder, wondering where you've been.",
        "*claps* Something with a big chorus is on its way. Keep your hands free.",
        "Someone in your playlist is waiting for their turn. Be fair to them.",
        "A song you thought you hated will be fine by Friday. Then good. Then you'll hum it in the shower.",
        "The lantern thinks your playlist has been making good decisions lately. Keep it up.",
        "Put the headphones on. Just one ear. Balance is important, and so is hearing the kettle.",
        "You'll hear a sound in a track today and feel it in your chest. That's the one. Remember it.",
        // Oddly specific
        "Three socks will be found today. Only two will be yours. Don't ask.",
        "A spoon is going to disappear. It is not lost. It has gone on a trip.",
        "The number 11 will show up at least four times. I counted. I count everything.",
        "Something you were about to forget will come back, on a Thursday, at a bus stop.",
        "You will find a pen that works. Treat it kindly. It has been through things.",
        "A stranger will almost tell you something important, then say 'nevermind'. Let them keep it.",
        "The kettle will be faster than you expect today. Don't gloat. The kettle is sensitive.",
        "Your next good idea will arrive while you're brushing your teeth. Have a notepad near. Or don't, it'll be fine.",
        "A small bird will look at you like it knows something. It does. Nod politely.",
        "You'll open a drawer for one thing and find a different thing you needed. That's the universe saying tidy up.",
        "Biscuits are involved. Not a lot. Just enough.",
        "A puddle will be much deeper than it looks. You'll learn this the fun way.",
        "The next time someone says 'it's not far', it will be far. Pack a snack.",
        "Your phone will say 14%. Then 9%. Then it'll be gone. Charge it now. I'm a lantern, not a psychic.",
        "The bus you didn't want is the bus that's on time. Get on it. Sit at the front.",
        "Someone will return a thing you lent them two years ago. Be dignified about it.",
        // Gentle
        "You're doing a bit better than you think. Keep going. I'll hold the light.",
        "Rest is allowed. Rest is ALLOWED. Lie down for a bit. I'll keep watch.",
        "Someone is thinking nice thoughts about you right now. Could be your gran. Hi, Gran.",
        "The day is going to be long, but not all of it will be bad. Some of it will be lovely in a small way.",
        "Drink some water. The lantern can see you not drinking water.",
        "Good things are slow. The lantern says be patient. I say have a biscuit while you wait.",
        "Being a bit tired is fine. Tired things still shine. Look at me.",
        "You don't have to finish everything. Finish one thing and call that a Tuesday.",
        "Whatever you're carrying, you can put it down for an hour. The lantern will hold it. Just put it down.",
        "The sky is doing something nice today. Go and look. Ten seconds. Go on.",
        "Tomorrow will be a little bit better than today. Not a lot. A little. The little counts.",
        // Callbacks and Glim things
        "The snail is doing well. Still slow. Still unbothered. Still winning.",
        "The chicken has an opinion about you. It's mostly good.",
        "You'll find something of mine in a pocket. Keep it. It's a coin, probably.",
        "A ghost will pass through your thoughts today. Wave. It's been waiting ages for someone to wave back.",
        "I'll be here. Obviously. Where else would I be? Your desktop is very nice.",
        "Somebody will ask what you're listening to and you'll have a better answer than you expected.",
        // Dry
        "You will be right about one thing today. Just one. Make it count.",
        "The lantern is not allowed to say who wins the argument. It says you will not enjoy being right as much as you hoped.",
        "A meeting will end a little early. The lantern approves. Nobody knows why it approves.",
        "A password will be needed. You'll remember it on the third try. Cool. Very cool.",
        "A tab you forgot about will still be open. It has been there longer than you think. Say hi.",
        "Somebody will say 'we should get lunch' and mean it. Go.",
        "A parking machine will tell you off today. You'll deserve it. Mostly.",
        "A bit of toast will land butter-side down. The lantern is sorry. The lantern is also laughing.",
        // Stage directions and counts
        "*the lantern flickers, goes very still, then flickers again.* Good day. Probably.",
        "*spins slowly.* A big one is coming. Could be a sandwich. Could be a sandwich with a surprise in it.",
        "*whispers* You're going to be fine. *whispers louder* Mostly fine.",
        "Seven good things will happen today. I've counted three already. Four to go.",
        "Two small wins before three o'clock. I'm counting. Don't let me down.",
        "You'll say 'okay' eleven times today. Ten of them will mean 'fine'. The eleventh means something else. Listen to it.",
        "Your jumper will turn out to be the best thing you own. The lantern has checked the back of the wardrobe. It's there.",
        "Your sandwich will be better than yesterday's. The lantern has tasted both. Trust the lantern.",
        "The lantern says it's proud of you for reading this. Yes, you. Hi.",
    ]
}
