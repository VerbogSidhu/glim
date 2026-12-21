import Foundation

/// Glim's diary: one entry a day about what actually happened to him. Each thing is written down as it happens, in his
/// own words, and the entry is put together from them when you open it. Songs come from his listening log (ListenLog),
/// so only what he heard himself. Kept in UserDefaults as `glimDiary`, sixty days deep, and nothing about it ever goes
/// on the desktop: it lives in his diary window (DiaryWindow.swift). Foundation only, so the rule checks can run it.
struct Diary: Codable, Equatable {
    /// One day. `day` is "yyyy-MM-dd" in the calendar of the day it's about.
    struct Day: Codable, Equatable {
        var day: String
        var lines: [String] = []
    }
    var days: [Day] = []

    static let key = "glimDiary", keepDays = 60, perDay = 40
    /// Tests set this to false so nothing lands in real preferences.
    nonisolated(unsafe) static var keep = true

    static func load(_ ud: UserDefaults = .standard) -> Diary { ud.data(forKey: key).flatMap { try? JSONDecoder().decode(Diary.self, from: $0) } ?? Diary() }
    func save(_ ud: UserDefaults = .standard) { if Self.keep, let d = try? JSONEncoder().encode(self) { ud.set(d, forKey: Self.key) } }

    static func stamp(_ d: Date, _ cal: Calendar = .current) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
    /// Midday on the day `s` names, so it's the same day whatever the time zone does at night.
    static func date(_ s: String, _ cal: Calendar = .current) -> Date? {
        let p = s.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        return cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 12))
    }
    func day(_ s: String) -> Day? { days.first { $0.day == s } }

    /// Writes one thing down for the day `d` falls on. The same thing twice in a row is only written once, and a day
    /// that gets very busy keeps its latest things rather than its first.
    mutating func write(_ line: String, at d: Date = Date(), _ cal: Calendar = .current) {
        let s = Self.stamp(d, cal)
        if !days.contains(where: { $0.day == s }) { days.append(Day(day: s)) }
        guard let i = days.firstIndex(where: { $0.day == s }), days[i].lines.last != line else { return }
        days[i].lines.append(line)
        if days[i].lines.count > Self.perDay { days[i].lines.removeFirst(days[i].lines.count - Self.perDay) }
        days.sort { $0.day < $1.day }
        if days.count > Self.keepDays { days.removeFirst(days.count - Self.keepDays) }
    }

    /// Writes one thing down if he's keeping a diary (the "Keeping His Diary" switch). Called wherever something happens to him.
    static func add(_ line: String, at d: Date = Date()) {
        guard Feature.diary.on, !line.isEmpty else { return }
        var book = load(); book.write(line, at: d); if keep { book.save() }
    }

    /// The songs he heard on the day `s` names, oldest first, from his listening log. "Title by Artist" when there's an artist.
    static func songs(on s: String, in log: ListenLog, _ cal: Calendar = .current) -> [String] {
        log.plays.filter { stamp(Date(timeIntervalSince1970: $0.at), cal) == s }.sorted { $0.at < $1.at }
            .map { $0.artist.isEmpty ? $0.name : "\($0.name) by \($0.artist)" }
    }

    /// The entry for one day: an opening, the songs, the things that happened in order (eight at most, spread across the
    /// day), and a sign-off. The picks come from the day itself, so the same day always reads the same.
    static func entry(_ day: Day, songs: [String]) -> String {
        var pick = Pick(seed: day.day.unicodeScalars.reduce(UInt64(7)) { $0 &* 31 &+ UInt64($1.value) })
        if day.lines.isEmpty && songs.isEmpty {
            return pick.one(["Nothing happened today. I'm not sure that's allowed.", "A quiet one. I spent most of it looking out of the window.", "I've got nothing to write. Tomorrow, maybe."])
        }
        var out = [pick.one(["Here's today, as best I remember it.", "Today, in order.", "Right. Today."])]
        if !songs.isEmpty {
            var counts: [String: Int] = [:]; for s in songs { counts[s, default: 0] += 1 }
            let best = counts.values.max() ?? 1, top = songs.first { counts[$0] == best } ?? songs[0], n = songs.count
            out.append(n == 1 ? pick.one(["I heard one song. \(top). I'd have liked a second.", "One song today: \(top). Good one."])
                              : pick.one(["I heard \(n) songs. \(top) was the one I kept humming.", "\(n) songs today. \(top) came up most. I didn't mind."]))
        }
        let l = day.lines
        out += l.count <= 8 ? l : (0..<8).map { l[$0 * (l.count - 1) / 7] }
        out.append(pick.one(["*closes the diary*", "That's all of it. Goodnight.", "Tomorrow, more. Maybe. Come sit by my light."]))
        return out.joined(separator: " ")
    }

    /// Picks from a list the same way every time for the same seed.
    private struct Pick {
        var seed: UInt64
        mutating func one(_ l: [String]) -> String { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return l[Int((seed >> 33) % UInt64(l.count))] }
    }
}
