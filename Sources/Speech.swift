/// How much a line matters, so the one bubble over his head isn't always won by whoever spoke last.
/// Raw values only name them; `gives(way:)` holds the rule.
enum Speech: Int {
    /// A line of the song, sung along. Never worth cutting anything off for.
    case aside
    /// Something he brought up by himself. Waits its turn behind anything meant to be read.
    case idle
    /// An answer to something that just happened. Shows straight away.
    case line
    /// Meant to be read to the end: a poem, a dream, a fortune, a recap, a joke, a note that only comes once.
    case keep
    /// Something you asked to be told (a reminder, the end of a focus session). Nothing else talks over it.
    case urgent

    /// Whether a new line of this kind may replace what's in the bubble (`nil` when there's nothing in it).
    func mayReplace(_ showing: Speech?) -> Bool {
        guard let showing else { return true }
        switch self {
        case .aside: return showing == .aside
        case .idle: return showing != .keep && showing != .urgent
        case .line, .keep: return showing != .urgent
        case .urgent: return true
        }
    }
}
