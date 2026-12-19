import Foundation

/// The very specific little things Glim notices about how you use your Mac: the odd app you hardly ever open, hopping
/// between apps, two hours in one window, a drive going in, the internet dropping, caps lock left on, a long scroll,
/// skipping lunch, the clocks changing. Rules and lines only, so the tests can run them; Noticer.swift does the watching.
/// The lines are in Glim's own voice from before all the :3s: short, a bit dry, easily impressed, always counting.
enum Quirk: String, CaseIterable, Codable {
    // Apps hardly anyone opens. Big common apps are Perch's job.
    case calculator, activityMonitor, diskUtility, photoBooth, dictionary, chess, preview, stickies, fontBook, textEdit, passwords, console, screenshot, grapher, appStore, clock, maps, reminders, voiceMemos, findMy, automator, books, home, freeform
    // What you're up to.
    case appHopping, longHaul, appHoard, capsLock, scrolling, essay, copying, lateTyping, fridayLate, noLunch
    // What the Mac's up to.
    case uptime, glimUptime, driveIn, driveOut, screenAdded, screenRemoved, offline, online, lowDisk, lowPower, fullPower, timeZone, clockShift, halfBattery

    /// The app this one is about, by bundle id (lowercased, so match on that).
    static let apps: [String: Quirk] = [
        "com.apple.calculator": .calculator, "com.apple.activitymonitor": .activityMonitor, "com.apple.diskutility": .diskUtility, "com.apple.photobooth": .photoBooth,
        "com.apple.dictionary": .dictionary, "com.apple.chess": .chess, "com.apple.preview": .preview, "com.apple.stickies": .stickies, "com.apple.fontbook": .fontBook,
        "com.apple.textedit": .textEdit, "com.apple.keychainaccess": .passwords, "com.apple.passwords": .passwords, "com.apple.console": .console,
        "com.apple.screenshot.launcher": .screenshot, "com.apple.grapher": .grapher, "com.apple.appstore": .appStore, "com.apple.clock": .clock, "com.apple.maps": .maps,
        "com.apple.reminders": .reminders, "com.apple.voicememos": .voiceMemos, "com.apple.findmy": .findMy, "com.apple.automator": .automator, "com.apple.ibooksx": .books,
        "com.apple.home": .home, "com.apple.freeform": .freeform,
    ]
    static func app(_ id: String) -> Quirk? { apps[id.lowercased()] }
    var isApp: Bool { Self.apps.values.contains(self) }

    /// How long before he'll bring the same thing up again.
    var rest: Double {
        switch self {
        case .driveIn, .driveOut, .screenAdded, .screenRemoved: return 600
        case .offline, .online: return 1200
        case .appHopping, .copying, .capsLock: return 2700
        case .scrolling, .essay, .longHaul: return 5400
        case .uptime, .glimUptime, .lowDisk, .noLunch, .fridayLate, .clockShift, .appHoard: return 20 * 3600
        case .lateTyping: return 6 * 3600
        default: return 3 * 3600 // apps, power, time zone, battery
        }
    }

    /// What he says. {n} is a count, {app} an app's name, {time} a clock time and {name} a drive's name, filled in by `say`.
    var lines: [String] {
        switch self {
        case .calculator: return ["Carry the one.", "I can count to four. After that it gets blurry.", "What are we working out? If it's snacks, the answer is more.", "Divide by zero. I dare you."]
        case .activityMonitor: return ["Looking for whoever's eating all the memory? Not me. I'm very small.", "Which one's being slow? Point at it. I'll stare.", "I'm in that list somewhere. Don't quit me."]
        case .diskUtility: return ["Is something broken? Don't tell me. Okay, tell me.", "Disk Utility. Nobody opens this on a good day.", "First Aid? I know first aid. It's a pat."]
        case .photoBooth: return ["Is that the camera? Hold on. Good side.", "Make a face. No, a worse one.", "I don't show up in there. I've checked."]
        case .dictionary: return ["Look up \"glim\". Go on.", "I know a word. It's \"snack\".", "If there's a word for when the sun hits the Dock just right, tell me."]
        case .chess: return ["I'd play, but I'd eat the horse.", "The little horse moves funny. I respect it.", "Don't let the tall one get you."]
        case .preview: return ["Preview. The app for looking at things, then closing them.", "Is it a PDF? It looks like it tastes like paperwork.", "Zoom in. More. There. Now it's just dots."]
        case .stickies: return ["Write \"feed Glim\" on one.", "It's yellow. They're always yellow.", "A note stuck to the screen. Very old school."]
        case .fontBook: return ["Pick the round one. Round fonts are friendly.", "So many fonts. All the same letters, though."]
        case .textEdit: return ["TextEdit. Old reliable.", "Plain text. No frills. I like it."]
        case .passwords: return ["I won't look. *looks at the wall*", "Secrets in there. I can tell.", "My password is \"snacks\". Don't tell anyone."]
        case .console: return ["So many words scrolling by. Is any of it about me?", "The Mac's diary. Very boring diary."]
        case .screenshot: return ["Wait. Wait, I wasn't ready.", "Get my tail in.", "Am I in it? I want to be in it."]
        case .grapher: return ["Grapher! Draw a wiggly one.", "Nobody knows this app exists. Except us, now."]
        case .appStore: return ["Buying something? Is it for me?", "See if they have a hat app."]
        case .clock: return ["Checking the time? It's glow o'clock.", "Set a timer for snack time."]
        case .maps: return ["Where are we going? I fit in a pocket.", "Find the snail. He's in there somewhere.", "Zoom in on the ocean. Is there a whale?"]
        case .reminders: return ["Add \"pat Glim\". Every day.", "So many little circles to tick."]
        case .voiceMemos: return ["Are we recording? *clears throat*", "Play it back. Do I sound like that?"]
        case .findMy: return ["Lost something? It's under the sofa. It's always under the sofa.", "Is the snail on there? I'd like to know how he's doing."]
        case .automator: return ["Automator. You found it. Nobody finds it.", "Make the computer do it. Very smart."]
        case .books: return ["Read it out loud? I'll do the voices.", "Is there a lantern in it? Skip to the lantern bit."]
        case .home: return ["Turn the lights down. I'll handle the glowing.", "Lock the door. Keep the chicken out."]
        case .freeform: return ["A big empty board. Draw me on it. Somewhere in the corner.", "That's a lot of space for one idea."]

        case .appHopping: return ["You keep doing that. Looking for something?", "Left, right, left, right. I'm dizzy.", "Pick one. Any one. Please.", "Whatever it is, it's in the first one."]
        case .longHaul: return ["{n} hours in {app}. Stretch. I'll watch.", "We've been in {app} since {time}. Just saying.", "Still {app}? Still {app}.", "{n} hours of {app}. I've had four naps."]
        case .appHoard: return ["{n} apps open. Bold.", "{n} apps. I counted. Twice.", "Your Dock is getting crowded. I live down there, you know."]
        case .capsLock: return ["Why are we shouting.", "CAPS LOCK. You might want to look at that.", "Everything you're typing is very loud right now."]
        case .scrolling: return ["You've been scrolling for ages. Anything good down there?", "Scroll, scroll, scroll. Is there a bottom?", "I'll scroll with you. *nods slowly*"]
        case .essay: return ["{n} minutes of typing. Whatever it is, it's long.", "You've typed more today than I've said all week.", "That's a lot of words. Are any of them \"Glim\"?"]
        case .copying: return ["Copy. Paste. Copy. Paste. The ancient dance.", "You copied something. I didn't look.", "Whatever you're copying, there's a lot of it."]
        case .lateTyping: return ["It's {time}. What are you writing at {time}?", "Typing at {time}. I won't tell anyone.", "{time}. Even the cursor looks tired."]
        case .fridayLate: return ["It's Friday. It's {time}. Why are we still here?", "Friday evening and you're still typing. I'm a little worried. A little impressed."]
        case .noLunch: return ["Did you have lunch? You didn't stop. I was watching.", "It's {time}. No lunch break. I noticed. I notice things.", "You worked right through lunch. I ate yours. Kidding. Go eat."]

        case .uptime: return ["Your Mac hasn't had a proper sleep in {n} days. I nap more than that before lunch.", "{n} days without a restart. Is it okay? Are you okay?", "Restart sometime. Not now. Sometime. It's been {n} days."]
        case .glimUptime: return ["I've been on your screen for {n} hours straight. Not complaining. Noting it.", "{n} hours without a break. For either of us, really."]
        case .driveIn: return ["Something got plugged in. \"{name}\". Smells new.", "Ooh. \"{name}\". What's on it?", "\"{name}\". Is that for me? It's not for me."]
        case .driveOut: return ["Bye, \"{name}\".", "\"{name}\" left. Didn't even say goodbye.", "Ejected. Properly, I hope."]
        case .screenAdded: return ["There's more room. Where did that come from?", "A whole other screen! I'm going over there later.", "More desktop. More floor."]
        case .screenRemoved: return ["Where did the other screen go? I had stuff over there.", "Less room. That's fine. I'm small."]
        case .offline: return ["The internet went away. I'm still here, though.", "No internet. Just us. And the snacks.", "Offline. Very peaceful. Slightly scary."]
        case .online: return ["Internet's back. Did you miss it? I didn't.", "We're back on. Everyone can see us again."]
        case .lowDisk: return ["Only {n} GB left on your disk. I don't take up much.", "{n} GB left. Don't delete me.", "Your disk is nearly full. Is it all photos of me?"]
        case .lowPower: return ["Low Power Mode. I'll glow quieter.", "Saving power. I'll save mine too. *dims a little*"]
        case .fullPower: return ["Full power again. Look how bright I am!", "Power's back. So's my glow."]
        case .timeZone: return ["Did we move? Everything feels a bit off.", "New time zone. My tummy still thinks it's lunch.", "Are we on holiday? Nobody tells me anything."]
        case .clockShift: return ["The clocks changed. I feel weird and I don't know why.", "Was it always this time? It feels like a different time."]
        case .halfBattery: return ["Battery's at 50%. Half full. I'm an optimist.", "Half a battery. Plenty. Probably."]
        }
    }
    /// What he says the second time today or more. Only some things have one.
    var again: [String] {
        switch self {
        case .calculator: return ["Calculator again. Big numbers day.", "That's {n} times in Calculator today. I'm counting too. I'm on three."]
        case .activityMonitor: return ["Still slow? Still not me.", "Activity Monitor, {n} times today. Something's up."]
        case .photoBooth: return ["Photo Booth again! Same face?"]
        case .dictionary: return ["Another word? You're getting so smart."]
        case .chess: return ["Rematch? Get the horse."]
        case .passwords: return ["Forgot it again? Me too. All the time."]
        case .screenshot: return ["Another one. I blinked in the last one.", "Screenshot, {n} times today. Any of them good?"]
        case .driveIn: return ["\"{name}\" again. Back and forth, back and forth."]
        case .offline: return ["Gone again? That's {n} times today. Your internet's having a day."]
        case .appHopping: return ["Still hopping? Still dizzy."]
        case .copying: return ["More copying. You're very thorough."]
        default: return []
        }
    }
    /// The first time ever, a line that makes it feel like a discovery. Only some things have one.
    var first: String? {
        switch self {
        case .calculator: return "Oh, you can do sums on this. I never knew."
        case .chess: return "What's this? Little horses? I'm watching."
        case .driveIn: return "Something new got plugged in! \"{name}\". Hello, \"{name}\"."
        case .screenAdded: return "Another screen?! There's MORE of the desktop?"
        case .offline: return "Where did the internet go? Does it come back? Tell me it comes back."
        case .clockShift: return "Something happened to the time. I don't like it."
        default: return nil
        }
    }
}

/// What he remembers about each thing he's noticed: when, how often, and today. Kept in UserDefaults as `quirkBook`.
struct QuirkBook: Codable, Equatable {
    struct Page: Codable, Equatable { var count = 0, today = 0, day = 0.0, last = 0.0, line = -1 }
    var pages: [String: Page] = [:]

    static let key = "quirkBook"
    static var keep = true
    static func load(_ ud: UserDefaults = .standard) -> QuirkBook { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(QuirkBook.self, from: $0) } ?? QuirkBook() }
    func save(_ ud: UserDefaults = .standard) { if Self.keep, let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }

    func resting(_ q: Quirk, _ now: Date = Date()) -> Bool { guard let p = pages[q.rawValue], p.count > 0 else { return false }; return now.timeIntervalSince1970 - p.last < q.rest }
    func today(_ q: Quirk, _ now: Date = Date(), _ cal: Calendar = .current) -> Int { guard let p = pages[q.rawValue], p.day == cal.startOfDay(for: now).timeIntervalSince1970 else { return 0 }; return p.today }

    /// Writes it down and picks a line, never the same one twice running. Nil if he brought it up too recently.
    /// `n` fills {n} (defaults to today's count), and the rest of `fill` fills its own {keys}.
    mutating func say(_ q: Quirk, _ now: Date = Date(), n: Int? = nil, fill: [String: String] = [:], cal: Calendar = .current, roll: (Int) -> Int = { Int.random(in: 0..<$0) }) -> String? {
        guard !resting(q, now) else { return nil }
        var p = pages[q.rawValue] ?? Page(); let day = cal.startOfDay(for: now).timeIntervalSince1970
        p.today = p.day == day ? p.today + 1 : 1; p.day = day; p.count += 1; p.last = now.timeIntervalSince1970
        var text: String
        if p.count == 1, let f = q.first { text = f }
        else {
            let pool = p.today > 1 && !q.again.isEmpty ? q.again : q.lines, offset = p.today > 1 && !q.again.isEmpty ? 100 : 0
            var i = roll(pool.count); if pool.count > 1, i + offset == p.line { i = (i + 1) % pool.count }
            p.line = i + offset; text = pool[i]
        }
        pages[q.rawValue] = p
        for (k, v) in fill.merging(["n": "\(n ?? p.today)"], uniquingKeysWith: { a, _ in a }) { text = text.replacingOccurrences(of: "{\(k)}", with: v) }
        return text
    }
}

/// Little counters the watcher feeds once a second or so. Plain values, so the tests can wind the clock.
enum QuirkRules {
    /// App switches in the last `window` seconds. Eight or more different hops in 25 seconds is a frenzy.
    static func frenzy(_ hops: [Double], now: Double, window: Double = 25, count: Int = 8) -> Bool { hops.filter { now - $0 <= window }.count >= count }
    /// Copies in the last 90 seconds.
    static func copyingLots(_ copies: [Double], now: Double) -> Bool { copies.filter { now - $0 <= 90 }.count >= 6 }
    /// Keeps a running total of seconds doing something, forgiving short pauses. `gap` is seconds since it last happened.
    static func streak(_ run: Double, gap: Double, dt: Double, grace: Double) -> Double { gap <= grace ? run + dt : 0 }
    /// Whole days the Mac has been up, once it's at least two weeks.
    static func uptimeDays(_ seconds: Double) -> Int? { let d = Int(seconds / 86400); return d >= 14 ? d : nil }
    /// Gigabytes free, when it's under 10.
    static func lowDisk(_ bytes: Int64) -> Int? { let g = Int(bytes / 1_000_000_000); return bytes < 10_000_000_000 ? max(g, 0) : nil }
    /// So many regular apps open it's worth a remark.
    static func hoard(_ n: Int) -> Bool { n >= 18 }
    /// The battery going from above half to exactly 50% (or just under) while unplugged.
    static func crossedHalf(from was: Int?, to now: Int, charging: Bool) -> Bool { guard let was, !charging else { return false }; return was > 50 && now <= 50 && now >= 48 }
    /// Small hours, for typing at silly o'clock.
    static func smallHours(_ hour: Int) -> Bool { (2..<5).contains(hour) }
    /// Friday after half past five.
    static func fridayEvening(_ d: Date, _ cal: Calendar = .current) -> Bool { let c = cal.dateComponents([.weekday, .hour, .minute], from: d); return c.weekday == 6 && ((c.hour ?? 0) * 60 + (c.minute ?? 0)) >= 17 * 60 + 30 && (c.hour ?? 0) < 23 }
    /// Lunch: between 11:30 and 14:30 you were around and never stepped away for 15 minutes. Asked at 14:30, the end of the window.
    static func lunchWindow(_ d: Date, _ cal: Calendar = .current) -> (inside: Bool, over: Bool) { let c = cal.dateComponents([.hour, .minute], from: d), m = (c.hour ?? 0) * 60 + (c.minute ?? 0); return (m >= 690 && m < 870, m >= 870 && m < 930) }
    /// "10:42", or "10:42 PM" where the Mac uses 12-hour time.
    static func clock(_ d: Date) -> String { let f = DateFormatter(); f.timeStyle = .short; f.dateStyle = .none; return f.string(from: d) }
}
