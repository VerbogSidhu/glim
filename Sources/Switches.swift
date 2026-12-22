import Foundation

/// On/off switches for the things Glim gets up to by himself. Everything starts on, so nothing changes until you
/// flip one off in the "Things He Does" menu. Turning one off only stops him doing it unprompted: asking from his
/// menu still works (a visitor you invite still comes, a happening you pick still happens).
/// The lantern fortune is the one switch that's asked for from his menu, so off takes that menu item away instead.
/// Kept in UserDefaults, not the save, like his other settings.
enum Feature: String, CaseIterable {
    case dreams, happenings, visitors, presents, plant, musings, songTalk, weeklyRecap, appTalk, notices, littleThings, pointerPlay, afkWait, toyPlay, photos, doodles, songMoments, eras, releaseDays, diary, poems, fortunes, weeklyLetter, songOfDay

    enum Group: String, CaseIterable { case moments = "Moments", talking = "Talking", play = "Play" }

    var title: String {
        switch self {
        case .dreams: "Dreams While He Sleeps"
        case .happenings: "Random Happenings"
        case .visitors: "Visitors Dropping By"
        case .presents: "Bringing You Presents"
        case .photos: "Snapping Photos"
        case .doodles: "Drawing Doodles"
        case .plant: "Tending His Desk Plant"
        case .eras: "Dressing Up for Each Album"
        case .musings: "Thinking Out Loud"
        case .songTalk: "Talking About Songs"
        case .songMoments: "Reacting to Big Song Moments"
        case .weeklyRecap: "Bringing Up Last Week's Music"
        case .weeklyLetter: "Writing Him a Letter Each Week"
        case .releaseDays: "Marking Album Birthdays"
        case .diary: "Keeping His Diary"
        case .poems: "Writing Little Poems About Songs"
        case .fortunes: "Reading His Lantern Fortune"
        case .songOfDay: "Picking a Song of the Day"
        case .appTalk: "Commenting on Your Apps"
        case .notices: "Noticing Holidays and Your Mac"
        case .littleThings: "Noticing Little Things"
        case .pointerPlay: "Playing With Your Pointer"
        case .afkWait: "Waiting When You Step Away"
        case .toyPlay: "Playing With Toys by Himself"
        }
    }
    var group: Group {
        switch self {
        case .dreams, .happenings, .visitors, .presents, .photos, .plant, .doodles, .eras: .moments
        case .musings, .songTalk, .weeklyRecap, .appTalk, .notices, .littleThings, .songMoments, .releaseDays, .diary, .poems, .fortunes, .weeklyLetter, .songOfDay: .talking
        case .pointerPlay, .afkWait, .toyPlay: .play
        }
    }
    var key: String { "feature" + rawValue.prefix(1).uppercased() + rawValue.dropFirst() }

    /// Tests set this to false so flipping switches never touches real preferences.
    nonisolated(unsafe) static var keep = true
    /// The switches that have been set, read from preferences once. They're asked about many times a second, and only ever changed here.
    private nonisolated(unsafe) static var known: [Feature: Bool] = keep ? allCases.reduce(into: [:]) { $0[$1] = UserDefaults.standard.object(forKey: $1.key) as? Bool } : [:]

    var on: Bool {
        get { Self.known[self] ?? true }
        nonmutating set { Self.known[self] = newValue; if Self.keep { UserDefaults.standard.set(newValue, forKey: key) } }
    }
    static var allOn: Bool { allCases.allSatisfy(\.on) }
    static func turnAllOn() { for f in allCases { f.on = true } }
}
