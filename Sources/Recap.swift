import Foundation

/// His weekly music recap, kept from the songs he hears himself through Music or Cider. No Last.fm and no other app's
/// history: if he didn't hear it, it isn't in here. A song counts once he's heard 30 seconds of it (or half of a short one),
/// so skips don't. Weeks run Sunday to Saturday. Kept in UserDefaults as `listenLog`, five weeks deep. Foundation only, so
/// the rule checks can run it.
struct ListenLog: Codable, Equatable {
    struct Play: Codable, Equatable { var name: String, artist: String, at: Double, secs: Double }
    var plays: [Play] = []
    /// Start of the last week he told you about out loud, so he only does it once.
    var told = 0.0

    static let key = "listenLog", keepFor = 35.0 * 86400, most = 6000
    /// Tests set this to false so nothing lands in real preferences.
    nonisolated(unsafe) static var keep = true
    static func load(_ ud: UserDefaults = .standard) -> ListenLog { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(ListenLog.self, from: $0) } ?? ListenLog() }
    func save(_ ud: UserDefaults = .standard) { if Self.keep, let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }

    /// Whether `heard` seconds of a song `length` seconds long is a proper listen.
    static func counts(_ heard: Double, of length: Double) -> Bool { heard >= 30 || length > 0 && heard >= 10 && heard >= length * 0.5 }

    /// Writes a finished song down if it counts. Old weeks fall off the end.
    @discardableResult mutating func add(_ name: String, _ artist: String, heard: Double, length: Double = 0, at d: Date = Date()) -> Bool {
        guard !name.isEmpty, Self.counts(heard, of: length) else { return false }
        let now = d.timeIntervalSince1970
        plays.append(Play(name: name, artist: artist, at: now - heard, secs: length > 0 ? min(heard, length) : heard))
        plays.removeAll { now - $0.at > Self.keepFor }; if plays.count > Self.most { plays.removeFirst(plays.count - Self.most) }
        return true
    }

    /// Weeks start on Sunday, wherever you are.
    static func calendar(_ base: Calendar = .current) -> Calendar { var c = base; c.firstWeekday = 1; c.minimumDaysInFirstWeek = 1; return c }
    static func weekStart(_ d: Date, _ cal: Calendar = calendar()) -> Date { cal.dateInterval(of: .weekOfYear, for: d)?.start ?? cal.startOfDay(for: d) }

    /// The recap for the week `d` falls in. Artists he heard in the four weeks before count as old friends.
    func week(of d: Date = Date(), _ cal: Calendar = calendar()) -> Recap {
        let start = Self.weekStart(d, cal), end = cal.date(byAdding: .day, value: 7, to: start) ?? start.addingTimeInterval(7 * 86400)
        let before = cal.date(byAdding: .day, value: -7, to: start) ?? start.addingTimeInterval(-7 * 86400)
        func within(_ a: Date, _ b: Date) -> [Play] { plays.filter { $0.at >= a.timeIntervalSince1970 && $0.at < b.timeIntervalSince1970 } }
        let back = start.addingTimeInterval(-28 * 86400)
        return Recap(start: start, these: within(start, end), last: within(before, start), earlier: within(back, start), cal: cal)
    }
    /// Last week's recap, the first time he's around in a new week, if there's enough in it to talk about.
    func due(_ now: Date = Date(), _ cal: Calendar = calendar()) -> Recap? {
        let lastWeek = Self.weekStart(now, cal).addingTimeInterval(-3 * 86400), r = week(of: lastWeek, cal)
        return r.start.timeIntervalSince1970 > told && r.plays >= 5 ? r : nil
    }
}

/// One week, added up, with what he has to say about it.
struct Recap: Equatable {
    struct Row: Equatable { var name: String, by = "", plays: Int }
    var start: Date, plays = 0, minutes = 0, artists: [Row] = [], tracks: [Row] = [], newArtists: [String] = [], lastWeek = 0
    var lateNight = 0, busiest: (day: String, plays: Int)? = nil, kinds = 0

    init(start: Date, these: [ListenLog.Play], last: [ListenLog.Play] = [], earlier: [ListenLog.Play] = [], cal: Calendar = ListenLog.calendar()) {
        self.start = start; plays = these.count; lastWeek = last.count; minutes = Int(these.reduce(0) { $0 + $1.secs } / 60)
        // Same artist or song however the app spells it, shown the way he first heard it.
        func tally(_ list: [ListenLog.Play], _ key: (ListenLog.Play) -> String, _ row: (ListenLog.Play) -> Row) -> [Row] {
            var n: [String: Int] = [:], first: [String: (Int, Row)] = [:]
            for (i, p) in list.enumerated() { let k = key(p); n[k, default: 0] += 1; if first[k] == nil { first[k] = (i, row(p)) } }
            let rows: [(Int, Row)] = first.map { k, v in var r = v.1; r.plays = n[k] ?? 0; return (v.0, r) }
            return rows.sorted { a, b in a.1.plays != b.1.plays ? a.1.plays > b.1.plays : a.0 < b.0 }.map { $0.1 }
        }
        artists = tally(these.filter { !$0.artist.isEmpty }, { $0.artist.lowercased() }, { Row(name: $0.artist, plays: 0) })
        kinds = artists.count
        tracks = tally(these, { $0.name.lowercased() + "\t" + $0.artist.lowercased() }, { Row(name: $0.name, by: $0.artist, plays: 0) })
        let known = Set(earlier.map { $0.artist.lowercased() })
        newArtists = earlier.isEmpty ? [] : artists.map(\.name).filter { !known.contains($0.lowercased()) }
        lateNight = these.filter { (0..<5).contains(cal.component(.hour, from: Date(timeIntervalSince1970: $0.at))) }.count
        var days: [Int: Int] = [:]; for p in these { days[cal.component(.weekday, from: Date(timeIntervalSince1970: p.at)), default: 0] += 1 }
        if let (d, n) = days.max(by: { $0.value != $1.value ? $0.value < $1.value : $0.key > $1.key }), n >= 3, days.count >= 2 {
            let names = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]; busiest = (names[(d + 6) % 7], n)
        }
    }
    static func == (a: Recap, b: Recap) -> Bool { a.start == b.start && a.plays == b.plays && a.minutes == b.minutes && a.artists == b.artists && a.tracks == b.tracks && a.newArtists == b.newArtists && a.lastWeek == b.lastWeek && a.lateNight == b.lateNight && a.busiest?.day == b.busiest?.day && a.busiest?.plays == b.busiest?.plays }

    var topArtist: Row? { artists.first }
    var topTrack: Row? { tracks.first.flatMap { $0.plays >= 2 ? $0 : nil } }
    var hours: String { minutes < 90 ? "\(minutes) minute\(minutes == 1 ? "" : "s")" : String(format: minutes % 60 < 15 || minutes % 60 > 45 ? "%.0f hours" : "%.1f hours", Double(minutes) / 60) }

    /// Everything he thinks about the week, one remark per thing worth remarking on. Same week, same remarks,
    /// so the card doesn't reshuffle every time you open it.
    func remarks(_ name: String = "Glim") -> [String] {
        var seed = UInt64(max(0, start.timeIntervalSince1970)) / 86400
        func pick(_ l: [String]) -> String { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return l[Int((seed >> 33) % UInt64(l.count))] }
        guard plays > 0 else { return [pick(["Not one song this week. I checked. Twice.", "Nothing this week. I sat here with my ears out the whole time.", "No music this week. I hummed to myself. It wasn't the same."])] }
        var l: [String] = []
        l.append(plays >= 200 ? pick(["\(plays) songs this week. I'm not complaining. I'm just saying the number.", "\(plays) songs. I counted every one. My counting finger is tired."])
                 : plays >= 40 ? pick(["\(plays) songs this week. I counted.", "\(plays) songs. That's \(hours) of music. I was there for all of it.", "\(hours) of music this week. \(plays) songs. Good week."])
                 : plays >= 15 ? pick(["\(plays) songs this week. Respectable.", "\(plays) songs this week. I counted. It didn't take long. I still enjoyed it.", "\(plays) songs. \(hours) of music. Not bad."])
                 : pick(["\(plays) songs this week. A quiet one.", "Only \(plays) songs this week. I made the most of them.", "\(plays) songs. Short week, but I liked it."]))
        if let a = topArtist {
            let share = Double(a.plays) / Double(max(plays, 1))
            if kinds == 1 { l.append(pick(["All \(a.name). Every single song. I respect the commitment.", "Just \(a.name) this week. Nobody else got a look in."])) }
            else if share > 0.5 { l.append(pick(["\(a.name) was more than half of it. \(a.plays) plays. I'm not saying anything. *says nothing, loudly*", "Mostly \(a.name). \(a.plays) of \(plays). We both saw that coming."])) }
            else if a.plays >= 2 { l.append(pick(["Top of the week: \(a.name). \(a.plays) plays.", "\(a.name) wins the week. \(a.plays) plays. No trophy. I don't have a trophy.", "Most played artist: \(a.name). \(a.plays) times. I've written it down."])) }
            if artists.count > 1, artists[1].plays >= 3, artists[1].plays * 4 >= a.plays * 3 { l.append("\(artists[1].name) came a close second. \(artists[1].plays) plays. So close.") }
        }
        if let t = topTrack {
            l.append(t.plays >= 10 ? pick(["\"\(t.name)\" \(t.plays) times. I know it by heart now. Against my will. No, I like it.", "\"\(t.name)\". \(t.plays) plays. I could hum it backwards. I won't."])
                     : pick(["Most played song: \"\(t.name)\". \(t.plays) times.", "\"\(t.name)\" was the song of the week. \(t.plays) plays.", "You played \"\(t.name)\" \(t.plays) times. I noticed. I notice things."]))
        } else if tracks.count >= 5 { l.append(pick(["No song twice all week. You kept me guessing.", "Not one repeat. Very unpredictable. I liked it."])) }
        if newArtists.count >= 3 { l.append("\(newArtists.count) artists I'd never heard before. Including \(newArtists[0]). I've added them to the list.") }
        else if let n = newArtists.first { l.append(pick(["New this week: \(n). Never heard them before. Now I have.", "\(n) is new. Welcome, \(n)."])) }
        if kinds >= 20 { l.append("\(kinds) different artists. You get around.") }
        if let b = busiest, b.plays >= 8, b.plays * 3 >= plays { l.append(pick(["\(b.day) was the big one. \(b.plays) songs. What happened on \(b.day)?", "\(b.plays) songs on \(b.day) alone. Busy \(b.day)."])) }
        if lateNight >= 5 { l.append(pick(["\(lateNight) songs after midnight. I was awake for all of them.", "\(lateNight) songs in the small hours. Go to bed. After this one."])) }
        if lastWeek >= 5 {
            if plays >= lastWeek + max(5, lastWeek / 4) { l.append("That's \(plays - lastWeek) more than last week. I keep records.") }
            else if plays + max(5, lastWeek / 4) <= lastWeek { l.append(pick(["Quieter than last week. \(lastWeek - plays) fewer. I noticed.", "\(lastWeek - plays) fewer songs than last week. Busy? I'm not asking. I'm asking a bit."])) }
        }
        l.append(pick(["Same time next week.", "*closes the notebook*", "That's the week. Thanks for the music.", "Come sit by my light. Play me something."]))
        return l
    }

    /// The short version, for saying out loud.
    func spoken(_ name: String = "Glim") -> String {
        guard plays > 0 else { return remarks(name)[0] }
        var s = "This week: \(plays) song\(plays == 1 ? "" : "s")"
        if let a = topArtist, a.plays >= 2 { s += ", mostly \(a.name)" }
        s += "."; if let t = topTrack { s += " \"\(t.name)\" \(t.plays) times." }
        return s
    }
    /// What he says the first time he's around in a new week.
    func lastWeekAloud() -> String {
        var s = "Last week: \(plays) songs"
        if let a = topArtist, a.plays >= 2 { s += ", mostly \(a.name)" }
        s += "."; if let t = topTrack { s += " \"\(t.name)\" won. \(t.plays) plays." }
        return s + " It's in my Music tray. I wrote it all down."
    }
}
