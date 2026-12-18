import Foundation

/// Reads your listening history from Last.fm, so Glim knows your favourites. Read only: Glim never scrobbles
/// (the Last.fm app does that) and never needs your password. All it needs is a username, and if the Last.fm app
/// on this Mac is signed in, Glim borrows the name from there.
/// Asking sends the username, and the title and artist of the song playing, to ws.audioscrobbler.com.
enum LastFM {
    /// The same public API key the Last.fm app uses. Public read calls only need a key, not a sign-in.
    static let key = "b5940532a8c9dfde75381c3060972a65"

    static var username: String {
        get {
            let mine = UserDefaults.standard.string(forKey: "lastfmUser"), theirs = UserDefaults(suiteName: Cider.scrobbler)?.string(forKey: "lastfm_username") ?? ""
            return (mine ?? theirs).trimmingCharacters(in: .whitespacesAndNewlines) // an empty name of his own means "don't"
        }
        set { UserDefaults.standard.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "lastfmUser") }
    }
    static var profileURL: URL? { username.isEmpty ? nil : URL(string: "https://www.last.fm/user/" + (username.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? username)) }
    static func songURL(name: String, artist: String) -> URL? {
        func bit(_ s: String) -> String { s.replacingOccurrences(of: " ", with: "+").addingPercentEncoding(withAllowedCharacters: .urlPathAllowed.subtracting(CharacterSet(charactersIn: "/?#"))) ?? s }
        return URL(string: "https://www.last.fm/music/\(bit(artist))/_/\(bit(name))")
    }

    /// What Last.fm knows about one song, and about you and that song.
    struct Song: Equatable { var plays = 0, loved = false, listeners = 0, tags: [String] = [] }
    /// You, in numbers.
    struct Profile: Equatable { var scrobbles = 0, since: Date?, top: [String] = [], recent: [String] = [] }

    // MARK: Reading replies

    private static func json(_ d: Data) -> [String: Any]? { (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] }
    /// Last.fm sends numbers as strings, and a list of one as a bare object.
    private static func int(_ v: Any?) -> Int { (v as? NSNumber)?.intValue ?? Int(v as? String ?? "") ?? 0 }
    private static func list(_ v: Any?) -> [[String: Any]] { v as? [[String: Any]] ?? (v as? [String: Any]).map { [$0] } ?? [] }

    static func parseSong(_ d: Data) -> Song? {
        guard let t = json(d)?["track"] as? [String: Any] else { return nil }
        let tags = list((t["toptags"] as? [String: Any])?["tag"]).compactMap { $0["name"] as? String }
        return Song(plays: int(t["userplaycount"]), loved: int(t["userloved"]) == 1, listeners: int(t["listeners"]), tags: tags)
    }
    static func parseUser(_ d: Data) -> (scrobbles: Int, since: Date?)? {
        guard let u = json(d)?["user"] as? [String: Any] else { return nil }
        let reg = int((u["registered"] as? [String: Any])?["unixtime"] ?? (u["registered"] as? [String: Any])?["#text"])
        return (int(u["playcount"]), reg > 0 ? Date(timeIntervalSince1970: Double(reg)) : nil)
    }
    static func parseArtists(_ d: Data) -> [String] {
        list((json(d)?["topartists"] as? [String: Any])?["artist"]).compactMap { $0["name"] as? String }
    }
    static func parseSimilar(_ d: Data) -> [String] {
        list((json(d)?["similarartists"] as? [String: Any])?["artist"]).compactMap { $0["name"] as? String }
    }

    // MARK: Asking

    private static func ask(_ method: String, _ params: [String: String]) async -> Data? {
        var c = URLComponents(string: "https://ws.audioscrobbler.com/2.0/")!
        c.queryItems = [URLQueryItem(name: "method", value: method), URLQueryItem(name: "api_key", value: key), URLQueryItem(name: "format", value: "json")] + params.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let url = c.url else { return nil }
        var r = URLRequest(url: url, timeoutInterval: 10); r.setValue("Glim desktop pet (personal use)", forHTTPHeaderField: "User-Agent")
        guard let (data, resp) = try? await URLSession.shared.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200, json(data)?["error"] == nil else { return nil }
        return data
    }

    @MainActor private static var songs: [String: Song] = [:], similar: [String: [String]] = [:]
    @MainActor static func song(name: String, artist: String) async -> Song? {
        let id = [name, artist, username].joined(separator: "\u{1}").lowercased()
        if let hit = songs[id] { return hit }
        var p = ["track": name, "artist": artist, "autocorrect": "1"]
        if !username.isEmpty { p["username"] = username }
        guard let d = await ask("track.getInfo", p), let s = parseSong(d) else { return nil }
        songs[id] = s; return s
    }
    /// Who's playing now, then the top 50 artists ever and the top 10 this week.
    static func profile() async -> Profile? {
        let user = username
        guard !user.isEmpty, let d = await ask("user.getInfo", ["user": user]), let u = parseUser(d) else { return nil }
        async let ever = ask("user.getTopArtists", ["user": user, "period": "overall", "limit": "50"])
        async let week = ask("user.getTopArtists", ["user": user, "period": "7day", "limit": "10"])
        return Profile(scrobbles: u.scrobbles, since: u.since, top: await ever.map(parseArtists) ?? [], recent: await week.map(parseArtists) ?? [])
    }
    @MainActor static func similar(to artist: String) async -> [String] {
        let id = artist.lowercased()
        if let hit = similar[id] { return hit }
        guard let d = await ask("artist.getSimilar", ["artist": artist, "autocorrect": "1", "limit": "12"]) else { return [] }
        let found = parseSimilar(d); similar[id] = found; return found
    }

    /// Big round numbers worth a party: every 1,000, and every 10,000 once past 10,000. The highest one crossed going from a to b.
    static func milestone(from a: Int, to b: Int) -> Int? {
        guard a > 0, b > a else { return nil }
        let step = b >= 10_000 ? 10_000 : 1_000, m = b / step * step
        return m > a ? m : nil
    }
}
