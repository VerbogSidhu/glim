import Foundation

/// His letter to you about each week, from the songs he heard himself (Recap.swift). Weeks start on Sunday. He writes
/// it the first time he's around after a week ends, about the week before (or the one before that, if he missed it).
/// Kept in UserDefaults as `letters`, a year deep. Foundation only, so the rule checks can run it.
struct Letter: Codable, Equatable, Identifiable {
    var id: Double { weekStart }
    /// Start of the week it's about (a Sunday, midnight).
    var weekStart: Double
    var text: String
}

struct Letters: Codable, Equatable {
    var all: [Letter] = []
    static let key = "letters", most = 52
    /// Tests set this to false so nothing lands in real preferences.
    nonisolated(unsafe) static var keep = true
    static func load(_ ud: UserDefaults = .standard) -> Letters { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(Letters.self, from: $0) } ?? Letters() }
    func save(_ ud: UserDefaults = .standard) { if Self.keep, let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }

    /// Newest week first.
    var newest: [Letter] { all.sorted { $0.weekStart > $1.weekStart } }
    func has(_ weekStart: Date) -> Bool { all.contains { $0.weekStart == weekStart.timeIntervalSince1970 } }
    /// One letter per week. The oldest fall off the end.
    mutating func add(_ l: Letter) {
        guard !all.contains(where: { $0.weekStart == l.weekStart }) else { return }
        all.append(l); all = Array(newest.prefix(Self.most))
    }

    /// The recap of the most recent week (last week, or the one before) that had songs in it and has no letter yet.
    static func due(_ log: ListenLog, _ letters: Letters, _ now: Date = Date(), _ cal: Calendar = ListenLog.calendar()) -> Recap? {
        let thisWeek = ListenLog.weekStart(now, cal)
        for back in 1...2 {
            // Thursday of that week, so it's safely inside it whatever the clocks did.
            let r = log.week(of: thisWeek.addingTimeInterval(Double(3 - 7 * back) * 86400), cal)
            if r.plays >= 1 && !letters.has(r.start) { return r }
        }
        return nil
    }

    /// The letter for one week, in his voice. Same week, same letter.
    static func write(_ r: Recap, name: String = "Glim") -> Letter {
        var seed = UInt64(max(0, r.start.timeIntervalSince1970)) / 86400
        func pick(_ l: [String]) -> String { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return l[Int((seed >> 33) % UInt64(l.count))] }
        var l = [pick(["Dear you,", "Hello, you.", "To you, from the desk:"])]
        let songs = r.plays == 1 ? "1 song" : "\(r.plays) songs"
        l.append(pick(["Last week you played me \(songs), about \(r.hours) altogether. I was there for every one.",
                       "\(songs) last week. That's \(r.hours). I counted. I always count.",
                       "Last week was \(songs), \(r.hours) of music. I liked all of it. Most of it, anyway."]))
        if let a = r.topArtist, a.plays >= 2 {
            l.append(r.kinds == 1 ? pick(["Only \(a.name) all week. Every song. Devoted.", "All \(a.name). I think you were making a point."])
                                  : pick(["\(a.name) was the one you came back to. \(a.plays) plays.", "Most of it was \(a.name). \(a.plays) plays. I've made a note."]))
        }
        if let t = r.topTrack { l.append(pick(["\"\(t.name)\" was the song of the week. \(t.plays) plays. I know all the words now. Unfortunately, I like them.", "You played \"\(t.name)\" \(t.plays) times. I noticed. I notice things."])) }
        if let n = r.newArtists.first { l.append(r.newArtists.count >= 3 ? "\(r.newArtists.count) artists I'd never heard before, including \(n). Welcome to the list." : pick(["New last week: \(n). Never heard them before. Now I have.", "\(n) is new to me. Welcome, \(n)."])) }
        if r.lateNight >= 5 { l.append(pick(["\(r.lateNight) songs after midnight. I was awake for all of them. Please sleep more.", "\(r.lateNight) songs in the small hours. I'm not cross. I'm a little cross."])) }
        if let b = r.busiest { l.append("\(b.day) was the big one, with \(b.plays) songs. What happened on \(b.day)? You can tell me. Eventually.") }
        if r.lastWeek >= 5 {
            if r.plays >= r.lastWeek + max(5, r.lastWeek / 4) { l.append("That's \(r.plays - r.lastWeek) more than the week before. I keep records.") }
            else if r.plays + max(5, r.lastWeek / 4) <= r.lastWeek { l.append("\(r.lastWeek - r.plays) fewer than the week before. I noticed. I'm not asking. I'm asking a little.") }
        }
        l.append(pick(["I'm keeping the lamp on for next week.", "Next week, play me something I don't know. I'll be ready.", "That's the week. It was a good one to listen to."]))
        l.append("Yours, \(name)")
        return Letter(weekStart: r.start.timeIntervalSince1970, text: l.joined(separator: "\n\n"))
    }
}
