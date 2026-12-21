import Foundation

/// Glim's song of the day: one song he's actually heard, from his own listen log (ListenLog in Recap.swift, never Last.fm
/// or another app's history), picked on a fresh morning with a short reason. It lives in the Music menu; nothing goes on the
/// desktop. Foundation only, so the rule checks can run it.
struct SongOfTheDay: Codable, Equatable {
    struct Pick: Codable, Equatable { var day: String, name: String, artist: String, plays: Int, reason: String }
    /// A song he's heard, tallied over the last month.
    struct Entry { var count = 0, last = 0.0, name = "", artist = "" }

    var history: [Pick] = []
    /// The last day he tried, so a morning with nothing to pick from doesn't retry every minute.
    var tried = ""

    static let key = "songOfTheDay", most = 120, sameAgain = 14, window = 30.0 * 86400, morning = 6, needs = 2, cap = 12
    /// Tests set this to false so nothing lands in real preferences.
    nonisolated(unsafe) static var keep = true
    static func load(_ ud: UserDefaults = .standard) -> SongOfTheDay { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(SongOfTheDay.self, from: $0) } ?? SongOfTheDay() }
    func save(_ ud: UserDefaults = .standard) { if Self.keep, let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }

    /// "2026-12-21", in the calendar's own time zone.
    static func dayKey(_ d: Date, _ cal: Calendar = .current) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    static func ident(_ name: String, _ artist: String) -> String { SongTalk.plain(name) + "\t" + artist.lowercased() }

    /// Today's pick, if there is one.
    func today(_ now: Date = Date(), _ cal: Calendar = .current) -> Pick? { history.last.flatMap { $0.day == Self.dayKey(now, cal) ? $0 : nil } }

    /// Songs picked in the last couple of weeks, so the same one doesn't come round every few days.
    private func recent(_ now: Date, _ cal: Calendar) -> Set<String> {
        let since = Self.dayKey(now.addingTimeInterval(-Double(Self.sameAgain) * 86400), cal)
        return Set(history.filter { $0.day >= since }.map { Self.ident($0.name, $0.artist) })
    }
    private mutating func add(_ p: Pick) { history.append(p); if history.count > Self.most { history.removeFirst(history.count - Self.most) } }

    /// Picks today's song once it's morning and he has heard enough to choose from. True when it made a new pick.
    @discardableResult mutating func pickIfNeeded(_ log: ListenLog, now: Date = Date(), _ cal: Calendar = .current) -> Bool {
        let day = Self.dayKey(now, cal)
        guard today(now, cal) == nil, tried != day, cal.component(.hour, from: now) >= Self.morning else { return false }
        tried = day
        guard let p = Self.choose(log, day: day, now: now, avoid: recent(now, cal)) else { return false }
        add(p); return true
    }
    /// From the menu: picks again today, replacing today's pick, whatever the switch says.
    @discardableResult mutating func pickNow(_ log: ListenLog, now: Date = Date(), _ cal: Calendar = .current) -> Pick? {
        let day = Self.dayKey(now, cal)
        history.removeAll { $0.day == day }
        guard let p = Self.choose(log, day: day, now: now, avoid: recent(now, cal)) else { return nil }
        add(p); return p
    }

    /// The pick for `day`, from songs heard at least twice in the last month. Songs picked lately are skipped unless
    /// there's nothing else. More plays, more chances, but capped so one song can't win every single day.
    static func choose(_ log: ListenLog, day: String, now: Date, avoid: Set<String>) -> Pick? {
        var tally: [String: Entry] = [:]
        let since = now.timeIntervalSince1970 - window
        for p in log.plays where p.at >= since && p.at <= now.timeIntervalSince1970 {
            let k = ident(p.name, p.artist); var e = tally[k] ?? Entry(name: p.name, artist: p.artist)
            e.count += 1; e.last = max(e.last, p.at); tally[k] = e
        }
        let all = tally.filter { $0.value.count >= needs }.sorted { $0.key < $1.key }
        let fresh = all.filter { !avoid.contains($0.key) }
        let pool = fresh.isEmpty ? all : fresh
        guard !pool.isEmpty else { return nil }
        var seed = mix(day + "|song")
        let total = pool.reduce(0) { $0 + min($1.value.count, cap) }
        var r = Int(step(&seed) % UInt64(total)), v = pool[0].value
        for (_, x) in pool { let w = min(x.count, cap); if r < w { v = x; break }; r -= w }
        var line = mix(day + "|" + ident(v.name, v.artist))
        return Pick(day: day, name: v.name, artist: v.artist, plays: v.count, reason: reason(v, step(&line), now: now))
    }

    /// Why today: a line he's already got for that track if it's Jane Remover or brakence, otherwise the count.
    static func reason(_ v: Entry, _ seed: UInt64, now: Date) -> String {
        let t = SongTalk.plain(v.name), fan = SongTalk.fan(v.artist)
        if fan == .jane, let l = SongTalk.janeSongs[t], !l.isEmpty { return l[Int(seed % UInt64(l.count))] }
        if fan == .brakence, let l = SongTalk.brakenceSongs[t], !l.isEmpty { return l[Int(seed % UInt64(l.count))] }
        let n = v.count, days = max(0, Int((now.timeIntervalSince1970 - v.last) / 86400))
        let when = days == 0 ? "Heard it today." : days == 1 ? "Last one was yesterday." : "Last one was \(days) days ago."
        let counts = ["\(n) plays in the last month. I was counting. I'm not sorry.", "You've had this on \(n) times this month. That's a pick, not a coincidence.",
                      "\(n) plays. Nobody asked me to keep track. I kept track.", "\(n) times this month. I've made my decision."]
        return counts[Int(seed % UInt64(counts.count))] + " " + when
    }

    private static func mix(_ s: String) -> UInt64 { var h: UInt64 = 1469598103934665603; for b in s.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }; return h }
    private static func step(_ s: inout UInt64) -> UInt64 { s = s &* 6364136223846793005 &+ 1442695040888963407; return s >> 33 }
}
