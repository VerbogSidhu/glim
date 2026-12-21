import Foundation

/// What goes in his diary when things happen to him, written in his own words as they happen. Kept apart from
/// Diary.swift because it names the app's own types (Food, Form, Place, Achievement). The journal lines he already
/// writes (`PetStore.note`) go in through Diary.add directly.
extension Diary {
    static func one(_ l: [String]) -> String { l.randomElement() ?? "" }

    /// Called for every event the pet store sends out (see World.swift).
    static func heard(_ e: PetEvent) {
        let line: String?
        switch e {
        case .ate(let f, let loved):
            line = loved ? one(["I ate \(f.title.lowercased()). Loved it. Ten out of ten.", "Had \(f.title.lowercased()). Best thing I've had all week."])
                         : "Had \(f.title.lowercased()). It was fine. I ate all of it anyway."
        case .refused: line = one(["Refused my dinner. Stubborn. Me, not the food.", "Wouldn't eat. Sat with my arms folded instead."])
        case .petted: line = one(["You gave me a pat. It was a good one.", "A pat. Right on the top. I'm keeping it."])
        case .washed: line = one(["Had a bath. Bubbles. I'm still a bit bubbly.", "Bath time. I'm very clean. Smell me."])
        case .healed: line = "Felt better after a bit of looking after."
        case .rekindled: line = "Woke back up after being out. Felt like a new match."
        case .woke: line = one(["Woke up. Good morning, me.", "Woke up. The light was still on. Good."])
        case .slept: line = one(["Went to sleep. Goodnight, lantern.", "Off to sleep. Don't let the bed get cold."])
        case .hatched: line = "Hatched! I'm out. Hello."
        case .evolved(let form): line = "Grew into a \(form.title.lowercased()). Still me, a bit taller."
        case .trick(_, let nailed): line = nailed ? "Did a trick. Nailed it. I'm pretending I meant to." : "Tried a trick. Didn't quite. Tried again."
        case .departed(let p): line = "Went off to \(p.title). Packed light. Forgot a sock."
        case .returned: line = "Came back from my trip with something. Show you later."
        case .knock: line = "Someone knocked. A visitor. I was very polite about it."
        case .unlocked(let a): line = "Got a sticker: \(a.title)."
        case .played: line = one(["We played a game. I won. Probably.", "Played together. You were very good. I was better."])
        case .nibbled, .wishReady: line = nil
        }
        if let line { add(line) }
    }
}
