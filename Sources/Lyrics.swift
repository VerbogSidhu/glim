import Foundation

/// Timed lyrics, so he can sing a line or two at the right moment.
/// They come from LRCLIB (lrclib.net), a free public lyrics library. Asking it sends the song's title,
/// artist, album and length, and nothing else. Nothing is stored on disk.
enum Lyrics {
    struct Line: Equatable { var at: Double, text: String }
    struct Found { var lines: [Line], instrumental: Bool, album = "" }

    /// Reads "[01:23.45] words" lines. A line can carry several times; tags like [ar:...] are skipped.
    static func parse(_ lrc: String) -> [Line] {
        var out: [Line] = []
        for raw in lrc.split(whereSeparator: \.isNewline) {
            var s = Substring(raw), times: [Double] = []
            while s.hasPrefix("["), let close = s.firstIndex(of: "]") {
                let tag = s[s.index(after: s.startIndex)..<close]; s = s[s.index(after: close)...]
                let parts = tag.split(separator: ":")
                if parts.count == 2, let m = Double(parts[0]), let sec = Double(parts[1]) { times.append(m * 60 + sec) }
            }
            let text = s.trimmingCharacters(in: .whitespaces)
            for t in times where !text.isEmpty { out.append(Line(at: t, text: text)) }
        }
        return out.sorted { $0.at < $1.at }
    }

    /// The few lines worth singing: the chorus if there is one (whatever repeats most), spread out through the song.
    static func picks(_ lines: [Line], count: Int, after: Double = 12) -> [Line] {
        func key(_ s: String) -> String { s.lowercased().filter { $0.isLetter || $0.isNumber || $0 == " " } }
        let usable = lines.filter { $0.at >= after && $0.text.count >= 3 }
        var tally: [String: Int] = [:]; for l in usable { tally[key(l.text), default: 0] += 1 }
        let chorus = tally.filter { $0.value >= 2 }.sorted { $0.value > $1.value || $0.value == $1.value && $0.key < $1.key }.first?.key
        let pool = chorus.map { c in usable.filter { key($0.text) == c } } ?? usable.shuffled()
        var chosen: [Line] = []
        for l in pool.sorted(by: { $0.at < $1.at }) where chosen.count < count && chosen.allSatisfy({ abs($0.at - l.at) > 20 }) { chosen.append(l) }
        return chosen
    }

    @MainActor private static var cache: [String: Found] = [:]
    /// Asks LRCLIB for this song's timed lyrics. Nil if it couldn't be reached.
    @MainActor static func fetch(name: String, artist: String, album: String, length: Double) async -> Found? {
        let s = (name: name, artist: artist, album: album, length: length)
        guard !s.name.isEmpty, !s.artist.isEmpty else { return nil }
        let id = [s.name, s.artist, s.album].joined(separator: "\u{1}")
        if let hit = cache[id] { return hit }
        func ask(_ path: String, _ items: [URLQueryItem]) async -> Any? {
            var c = URLComponents(string: "https://lrclib.net/api/" + path)!; c.queryItems = items
            guard let url = c.url else { return nil }
            var r = URLRequest(url: url, timeoutInterval: 10); r.setValue("Glim desktop pet (personal use)", forHTTPHeaderField: "User-Agent")
            guard let (data, resp) = try? await URLSession.shared.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            return try? JSONSerialization.jsonObject(with: data)
        }
        func found(_ d: [String: Any]) -> Found { Found(lines: parse(d["syncedLyrics"] as? String ?? ""), instrumental: d["instrumental"] as? Bool ?? false, album: d["albumName"] as? String ?? "") }
        var items = [URLQueryItem(name: "track_name", value: s.name), URLQueryItem(name: "artist_name", value: s.artist)]
        if !s.album.isEmpty { items.append(URLQueryItem(name: "album_name", value: s.album)) }
        if s.length > 0 { items.append(URLQueryItem(name: "duration", value: String(Int(s.length.rounded())))) }
        var result: Found?
        if let d = await ask("get", items) as? [String: Any] { result = found(d) }
        if result == nil || result!.lines.isEmpty && !result!.instrumental, let list = await ask("search", Array(items.prefix(2))) as? [[String: Any]] {
            // The closest in length that has timed lyrics.
            let timed = list.filter { ($0["syncedLyrics"] as? String)?.isEmpty == false }
            let best = timed.min { abs(($0["duration"] as? Double ?? 0) - s.length) < abs(($1["duration"] as? Double ?? 0) - s.length) }
            if let best { result = found(best) } else if result == nil { result = Found(lines: [], instrumental: list.first?["instrumental"] as? Bool ?? false) }
        }
        if let result { cache[id] = result }
        return result
    }

    /// Made-up words for tests, so no real lyrics are ever needed to try it out.
    static let sample = """
    [ar:Nobody]
    [00:05.00] tiny lantern on the shelf
    [00:10.50] humming softly to myself
    [00:16.00] glow glow glow until the morning
    [00:21.00] glow glow glow without a warning
    [00:30.00] counting icons one by one
    [00:35.50] dancing till the battery's done
    [00:41.00][01:12.00] glow glow glow until the morning
    [00:46.00][01:17.00] glow glow glow without a warning
    """
}
