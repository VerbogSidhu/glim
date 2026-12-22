import Foundation

/// The rules and lines for "Focus With Me" and "Remind Me": what's due, how long, and what he says about it.
/// Foundation only, so the rule checks can run it. The menus, dialog and bubbles are in Errands.swift.
struct FocusDay: Codable, Equatable {
    var day = "", count = 0
    static let key = "focusDay"
    static func stamp(_ d: Date, _ cal: Calendar = .current) -> String { let c = cal.dateComponents([.year, .month, .day], from: d); return "\(c.year!)-\(c.month!)-\(c.day!)" }
    func today(_ now: Date = Date(), _ cal: Calendar = .current) -> Int { day == Self.stamp(now, cal) ? count : 0 }
    /// One more finished session. Returns how many that makes today.
    mutating func finish(_ now: Date = Date(), _ cal: Calendar = .current) -> Int { count = today(now, cal) + 1; day = Self.stamp(now, cal); return count }
    static func load(_ ud: UserDefaults = .standard) -> FocusDay { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(FocusDay.self, from: $0) } ?? FocusDay() }
    func save(_ ud: UserDefaults = .standard) { if let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }
}

enum FocusTalk {
    static let lengths = [15, 25, 50]
    static func minutesLeft(_ end: Date, _ now: Date = Date()) -> Int { max(1, Int((end.timeIntervalSince(now) / 60).rounded(.up))) }
    static func breakMinutes(_ session: Int) -> Int { session >= 50 ? 10 : session >= 25 ? 5 : 3 }
    static func start(_ m: Int) -> [String] {
        ["\(m) minutes. I'll read. You do the thing.", "Right. \(m) minutes. *opens book*", "\(m) minutes of quiet. I'm very good at it.", "*settles down* \(m) minutes. Go.",
         "I've got a book. You've got a thing. \(m) minutes.", "Shh. Starting now. \(m) minutes.", "\(m) minutes. I'll sit here. Being studious.", "Working. Both of us. \(m) minutes."]
    }
    static func done(_ m: Int, today n: Int) -> [String] {
        let b = breakMinutes(m)
        let rest = ["Take \(b). Stretch something.", "\(b) minute break. Go and look at a tree.", "Water. Then \(b) minutes of nothing.", "Stand up for \(b) minutes. I'll mind the book.",
                    "\(b) minutes off. You've earned a biscuit.", "Rest your eyes for \(b). I'll rest mine too."]
        let head = ["Done. \(m) whole minutes.", "*closes book* That's \(m) minutes.", "\(m) MINUTES. We did it.", "Time. You sat so still.", "Finished. I only looked up twice.", "\(m) minutes, gone. Nicely."]
        let count = n <= 1 ? ["First one today.", "That's 1 today. I'm counting."] : ["That's \(n) today. I'm counting.", "\(n) today. \(n >= 4 ? "A LOT." : "Look at you.")"]
        return head.flatMap { h in rest.flatMap { r in count.map { "\(h) \($0) \(r)" } } }
    }
    static let early = ["Okay. *closes book*", "Stopping. That's allowed.", "Book down. What's next?", "Done for now. I kept your place.", "Right. I was at a good bit. Never mind.",
                        "*bookmark* We can do another whenever.", "Short one. Still nice.", "Fine by me. I liked sitting with you."]
    static func sessions(_ n: Int) -> String { "\(n) session\(n == 1 ? "" : "s") finished today" }
}

struct Reminder: Codable, Equatable { var id: Int, text: String, set: Date, due: Date }

/// Reminders waiting, and the last few he's told you, so one you missed is still in the menu.
struct ReminderBook: Codable, Equatable {
    var pending: [Reminder] = [], told: [Reminder] = [], last = 0
    static let key = "reminders", most = 20, keptTold = 5, longest = 120
    var nextDue: Date? { pending.first?.due }
    /// Nil if there's nothing written, or the list is full. Kept in the order they're due.
    @discardableResult mutating func add(_ text: String, minutes: Int, now: Date = Date()) -> Reminder? {
        let t = Self.tidy(text); guard !t.isEmpty, minutes > 0, pending.count < Self.most else { return nil }
        last += 1; let r = Reminder(id: last, text: t, set: now, due: now.addingTimeInterval(Double(minutes) * 60))
        pending.append(r); pending.sort { $0.due < $1.due }; return r
    }
    mutating func remove(_ id: Int) { pending.removeAll { $0.id == id } }
    /// Everything due by now, moved from pending to told. A second's grace for a timer that fires a hair early.
    mutating func take(_ now: Date = Date()) -> [Reminder] {
        let due = pending.filter { $0.due <= now.addingTimeInterval(1) }; guard !due.isEmpty else { return [] }
        pending.removeAll { r in due.contains { $0.id == r.id } }
        told = Array((told + due).suffix(Self.keptTold)); return due
    }
    /// One line, no longer than a bubble can hold.
    static func tidy(_ s: String) -> String {
        let one = s.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return one.count > longest ? String(one.prefix(longest - 1)) + "…" : one
    }
    static func load(_ ud: UserDefaults = .standard) -> ReminderBook { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(ReminderBook.self, from: $0) } ?? ReminderBook() }
    func save(_ ud: UserDefaults = .standard) { if let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }
}

enum RemindTalk {
    static let choices = [5, 15, 30, 60, 120]
    static func span(_ minutes: Int) -> String {
        let h = minutes / 60, m = minutes % 60, hours = "\(h) hour\(h == 1 ? "" : "s")", mins = "\(m) minute\(m == 1 ? "" : "s")"
        return h == 0 ? mins : m == 0 ? hours : "\(hours) \(mins)"
    }
    /// Typed time: "45", "45m", "90 mins", "2h", "1.5 hours", "1h30". Nil if it isn't one, or is over a week.
    static func minutes(_ s: String) -> Int? {
        let t = s.lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: ",", with: ".")
        let pattern = "^(?:([0-9]+(?:\\.[0-9]+)?)(?:hours|hour|hrs|hr|h))?(?:([0-9]+)(?:minutes|minute|mins|min|m)?)?$"
        guard !t.isEmpty, let re = try? NSRegularExpression(pattern: pattern), let x = re.firstMatch(in: t, range: NSRange(t.startIndex..., in: t)) else { return nil }
        func part(_ i: Int) -> Double { Range(x.range(at: i), in: t).flatMap { Double(t[$0]) } ?? 0 }
        let total = (part(1) * 60 + part(2)).rounded()
        return total >= 1 && total <= 7 * 24 * 60 ? Int(total) : nil
    }
    static func set(_ minutes: Int) -> [String] {
        let s = span(minutes)
        return ["Noted. \(s).", "*writes it down* \(s).", "I'll tell you in \(s). I'm counting.", "\(s). Leave it with me.", "Got it. \(s). I won't forget. Probably. I won't.", "Right. \(s) from now."]
    }
    static let openers = ["Oi. You asked me to say:", "*taps you* Reminder:", "It's time.", "You told me to tell you:", "PSST. Important:", "*holds up note*", "Remember this? You do now:", "I counted all the way. Here:"]
    static let lateOpeners = ["Sorry, this is late:", "I'm late with this:", "*out of breath* Late one:", "This was due a while ago:", "Better late. Probably:"]
    static let awayOpeners = ["You were away. Again:", "In case you missed it:", "Saying it again, slowly:", "*waits for you* This one:"]
    /// What goes in the bubble: an opener, then each reminder on its own line.
    static func message(_ due: [Reminder], opener: String, now: Date = Date()) -> String {
        var lines = due.prefix(4).map(\.text)
        if due.count > 4 { lines.append("and \(due.count - 4) more. They're in my menu.") }
        let late = lateness(due, now: now)
        if late >= 1 { lines.append("(\(span(late)) late.)") }
        return ([opener] + lines).joined(separator: "\n")
    }
    /// Whole minutes the oldest is overdue. Under two doesn't count.
    static func lateness(_ due: [Reminder], now: Date = Date()) -> Int {
        let m = Int((due.map { now.timeIntervalSince($0.due) }.max() ?? 0) / 60); return m >= 2 ? m : 0
    }
    /// How long it stays up: much longer than chatter.
    static func reading(_ text: String) -> Double { min(30, 10 + Double(text.count) * 0.08) }
}
