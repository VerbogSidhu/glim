import Foundation

/// Cider, the other Apple Music app, through its local API on this Mac (http://127.0.0.1:10767/api/v1/playback).
/// Cider has to have it turned on (Settings > Connectivity), and it can ask for an app token, sent as an `apptoken` header.
/// Nothing here leaves the Mac: every request goes to 127.0.0.1.
/// If the Last.fm app on this Mac already has a Cider token and port, Glim borrows those, so there's nothing to set twice.
enum Cider {
    static let defaultPort = 10767
    /// The Last.fm scrobbler's own settings, read only.
    static let scrobbler = "com.verbog.lastfm"

    struct NowPlaying: Equatable {
        var name: String, artist: String, album = "", genre = "", length = 0.0, position = 0.0, playing = false, id = "", artwork: URL? = nil
        /// The same keys Music.app sends in its playerInfo announcements, so both are read the same way.
        var asPlayerInfo: [String: Any] {
            ["Player State": playing ? "Playing" : "Paused", "Name": name, "Artist": artist, "Album": album, "Genre": genre, "Total Time": length * 1000, "Player Position": position]
        }
    }
    enum Reply: Equatable {
        case song(NowPlaying?) // nil when Cider is open with nothing loaded
        case off               // nothing answering: Cider closed, or its API is turned off
        case locked            // it wants an app token, or a different one
    }

    static var token: String {
        get {
            let mine = UserDefaults.standard.string(forKey: "ciderToken") ?? ""
            let theirs = UserDefaults(suiteName: scrobbler)?.string(forKey: "lyrics_ciderAppToken") ?? ""
            return (mine.isEmpty ? theirs : mine).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "ciderToken") }
    }
    static var port: Int {
        let mine = UserDefaults.standard.integer(forKey: "ciderPort"), theirs = UserDefaults(suiteName: scrobbler)?.integer(forKey: "lyrics_ciderPort") ?? 0
        return mine > 0 ? mine : theirs > 0 ? theirs : defaultPort
    }

    /// Reads a now-playing reply: `{"status":"ok","info":{"name":…,"artistName":…,"durationInMillis":…,"currentPlaybackTime":…}}`.
    static func parse(_ data: Data) -> NowPlaying? {
        guard let body = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        let info = body["info"] as? [String: Any] ?? body
        guard let name = info["name"] as? String, !name.isEmpty else { return nil }
        func num(_ k: String) -> Double { (info[k] as? NSNumber)?.doubleValue ?? 0 }
        let params = info["playParams"] as? [String: Any]
        var art: URL?
        if let a = info["artwork"] as? [String: Any], let u = a["url"] as? String {
            art = URL(string: u.replacingOccurrences(of: "{w}", with: "300").replacingOccurrences(of: "{h}", with: "300").replacingOccurrences(of: "{f}", with: "jpg"))
        }
        return NowPlaying(name: name, artist: info["artistName"] as? String ?? "", album: info["albumName"] as? String ?? "",
                          genre: (info["genreNames"] as? [String])?.first { $0 != "Music" } ?? "", length: num("durationInMillis") / 1000,
                          position: num("currentPlaybackTime"), playing: info["isPlaying"] as? Bool ?? false,
                          id: params?["id"] as? String ?? info["songId"] as? String ?? "", artwork: art)
    }

    private static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 1.5; c.timeoutIntervalForResource = 2; c.requestCachePolicy = .reloadIgnoringLocalCacheData
        c.connectionProxyDictionary = [:] // it's this Mac: never through a proxy
        return URLSession(configuration: c)
    }()
    private static func request(_ path: String, post: [String: Any]? = nil) async -> (Int, Data)? {
        guard let url = URL(string: "http://127.0.0.1:\(port)/api/v1/playback/\(path)") else { return nil }
        var r = URLRequest(url: url); r.setValue("application/json", forHTTPHeaderField: "Accept")
        if !token.isEmpty { r.setValue(token, forHTTPHeaderField: "apptoken") }
        if let post {
            r.httpMethod = "POST"; r.setValue("application/json", forHTTPHeaderField: "Content-Type")
            r.httpBody = try? JSONSerialization.data(withJSONObject: post)
        }
        guard let (data, resp) = try? await session.data(for: r) else { return nil }
        return ((resp as? HTTPURLResponse)?.statusCode ?? 0, data)
    }

    /// The last answer: which song, how far in, and when that was.
    private typealias Seen = (name: String, artist: String, position: Double, at: Double)
    private nonisolated(unsafe) static var seen: Seen?
    private static let seenLock = NSLock()
    private static func swapSeen(_ s: Seen) -> Seen? { seenLock.withLock { let b = seen; seen = s; return b } }
    /// Whether a song that got this much further in this many seconds must have been playing all along.
    static func movedOn(_ by: Double, in time: Double) -> Bool { time > 0.3 && time < 6 && abs(by - time) < time * 0.15 }

    /// What Cider is playing right now.
    static func nowPlaying() async -> Reply {
        guard let (status, data) = await request("now-playing") else { return .off }
        if status == 401 || status == 403 { return .locked }
        guard (200..<300).contains(status), status != 204, var song = parse(data) else { return .song(nil) }
        // is-playing is the reliable answer for play or pause. Older Cider put isPlaying in now-playing instead.
        // While the same song keeps moving along at the right speed it's plainly playing, so there's no need to ask.
        let now = ProcessInfo.processInfo.systemUptime, before = swapSeen((song.name, song.artist, song.position, now))
        if let b = before, b.name == song.name, b.artist == song.artist, movedOn(song.position - b.position, in: now - b.at) { song.playing = true; return .song(song) }
        if let (s, d) = await request("is-playing"), (200..<300).contains(s), let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let p = j["is_playing"] as? Bool { song.playing = p }
        return .song(song)
    }

    enum Command { case playpause, next, previous, love, unlove, library, shuffle }
    /// Asks Cider to do something. True if it said yes.
    @discardableResult static func send(_ c: Command) async -> Bool {
        let (path, body): (String, [String: Any]?) = switch c {
        case .playpause: ("playpause", nil)
        case .next: ("next", nil)
        case .previous: ("previous", nil)
        case .love: ("set-rating", ["rating": 1])
        case .unlove: ("set-rating", ["rating": 0])
        case .library: ("add-to-library", nil)
        case .shuffle: ("toggle-shuffle", nil)
        }
        guard let (status, _) = await request(path, post: body ?? [:]) else { return false }
        return (200..<300).contains(status)
    }
}
