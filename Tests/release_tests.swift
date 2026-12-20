import Foundation

/// Album birthdays and era props for Jane Remover and brakence. Called from tests.swift.
@MainActor func releaseTests(_ ok: (Bool, String) -> Void) {
  var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "UTC")!
  func day(_ y: Int, _ m: Int, _ d: Int) -> Date { cal.date(from: DateComponents(year: y, month: m, day: d, hour: 15))! }

  // the list itself
  ok(Releases.all.allSatisfy { r in cal.date(from: DateComponents(year: r.year, month: r.month, day: r.day)).map { cal.component(.day, from: $0) == r.day } ?? false }, "every release date is a real day")
  ok(Releases.all.allSatisfy { (2016...2026).contains($0.year) }, "and in a sensible year")
  ok(Set(Releases.all.map { "\($0.title)|\($0.kind)" }).count == Releases.all.count, "no release listed twice")
  ok(Era.allCases.allSatisfy { e in Releases.all.contains { $0.era == e && $0.kind != .single } }, "every era has an album or EP behind it")
  ok(Releases.all.filter { $0.title == "marroW" }.first.map { $0.year == 2026 && $0.month == 10 && $0.day == 23 } ?? false, "marroW came out 23 October 2026")
  ok(Releases.all.contains { $0.title == "Frailty" && $0.year == 2021 && $0.month == 11 && $0.day == 12 } && Releases.all.contains { $0.title == "Revengeseekerz" && $0.month == 4 && $0.day == 4 }, "Frailty and Revengeseekerz on the right days")

  // birthdays
  ok(Releases.on(day(2026, 10, 23), cal: cal).isEmpty, "the day it came out isn't a birthday")
  let m = Releases.on(day(2027, 10, 23), cal: cal)
  ok(m.map(\.title) == ["marroW"] && Releases.age(m[0], on: day(2027, 10, 23), cal: cal) == 1, "marroW turns one in 2027")
  ok(Releases.on(day(2026, 12, 20), cal: cal).isEmpty, "nothing today, 20 December")
  let twins = Releases.on(day(2027, 6, 27), cal: cal)
  ok(twins.count == 2 && Releases.remarks(twins, on: day(2027, 6, 27), cal: cal).allSatisfy { $0.contains("Royal Blue Walls") && $0.contains("Cage Girl") }, "two on one day get one remark between them")
  ok(Releases.era(on: day(2027, 12, 2), cal: cal) == .hypochondriac && Releases.era(on: day(2027, 9, 25), cal: cal) == nil, "an album's birthday dresses him all day; a single's doesn't")
  for r in Releases.all {
    let d = day(2030, r.month, r.day), l = Releases.remarks(Releases.on(d, cal: cal).filter { $0 == r }, on: d, cal: cal)
    ok(l.count >= 3 && l.allSatisfy { !$0.contains(":3") && ($0.contains(r.title) || $0.contains("Heart EP")) && ($0.contains("year") || $0.contains("today")) }, "remarks for \(r.title) name it and its age")
  }
  let hy = Releases.remarks(Releases.on(day(2027, 12, 2), cal: cal), on: day(2027, 12, 2), cal: cal)
  ok(hy.contains { $0.contains("five years") } && hy.allSatisfy { $0.first?.isUppercase == true || $0.hasPrefix("hypochondriac") }, "hypochondriac turns five in 2027, said properly: \(hy[0])")
  let heart = Releases.remarks(Releases.on(day(2026, 12, 5), cal: cal), on: day(2026, 12, 5), cal: cal)
  ok(heart.allSatisfy { $0.contains("Heart EP") && !$0.contains("the Heart EP the") } && heart.contains { $0.hasPrefix("The Heart EP") } && heart.contains { $0.contains("one year") }, "the Heart EP by name, one year: \(heart[0])")
  let cd = Releases.remarks(Releases.on(day(2027, 9, 20), cal: cal), on: day(2027, 9, 20), cal: cal)
  ok(cd.contains { $0.hasPrefix("The Census Designated single") } && !cd.contains { $0.contains("single the single") }, "the title single isn't mixed up with the album")
  ok(Releases.years(1) == "one year" && Releases.years(4) == "four years" && Releases.years(25) == "25 years", "counting years in words")

  let up = Releases.upcoming(after: day(2026, 12, 20), cal: cal)
  ok(up.count == 5 && up.map(\.days) == up.map(\.days).sorted() && up.allSatisfy { $0.days > 0 } && up.first?.release.title == "CBD" && up.first?.days == 32, "next up after 20 December: CBD in 32 days: \(up.map { "\($0.release.title) \($0.days)" })")
  ok(!Releases.upcoming(after: day(2026, 10, 22), count: 40, cal: cal).contains { $0.release.title == "marroW" && $0.days == 1 }, "a record that's not out a year yet has no birthday tomorrow")
  ok(Releases.upcoming(after: day(2027, 10, 22), cal: cal).first.map { $0.release.title == "marroW" && $0.days == 1 } ?? false, "but a year on it does")
  if let u = Releases.upcoming(after: day(2027, 10, 22), cal: cal).first { ok(Releases.menuLine(u.release, date: u.date, days: u.days, cal: cal) == "23 Oct · marroW turns one (tomorrow)", "menu line: \(Releases.menuLine(u.release, date: u.date, days: u.days, cal: cal))") }

  ok(Releases.birthday(artist: "brakence", album: "hypochondriac", song: "Teeth", on: day(2027, 12, 2), cal: cal)?.title == "hypochondriac", "a song off an album on the album's birthday")
  ok(Releases.birthday(artist: "brakence", album: "Argyle - Single", song: "Argyle", on: day(2027, 10, 8), cal: cal)?.title == "Argyle", "a single on its own birthday")
  ok(Releases.birthday(artist: "brakence", album: "hypochondriac", song: "Argyle", on: day(2027, 10, 8), cal: cal)?.title == "Argyle", "and the same song off the album still counts")
  ok(Releases.birthday(artist: "Jane Remover", album: "Heart - EP", song: "Music Baby", on: day(2026, 12, 5), cal: cal)?.title == "♡" && Releases.birthday(artist: "Jane Remover", album: "♡", song: "So What?", on: day(2026, 12, 5), cal: cal) != nil, "the Heart EP, spelt either way")
  ok(Releases.birthday(artist: "brakence", album: "hypochondriac", song: "Teeth", on: day(2027, 12, 3), cal: cal) == nil && Releases.birthday(artist: "Someone", album: "hypochondriac", song: "Teeth", on: day(2027, 12, 2), cal: cal) == nil, "not the day after, not another artist")
  ok(Releases.birthday(artist: "brakence", album: "marroW", song: "heart", on: day(2026, 12, 5), cal: cal) == nil, "brakence's song heart isn't Jane's Heart EP")
  ok(Releases.all.allSatisfy { Releases.onItsBirthday($0).allSatisfy { !$0.contains(":3") } }, "no :3 on birthdays")

  // eras
  ok(Era.of(artist: "Jane Remover", album: "Revengeseekerz", song: "JRJRJR") == .revengeseekerz, "Revengeseekerz by album")
  ok(Era.of(artist: "Jane Remover", album: "Royal Blue Walls - Single", song: "Royal Blue Walls") == .census, "a single from the Census Designated days")
  ok(Era.of(artist: "brakence", album: "marroW", song: "heart") == .marrow && Era.of(artist: "Jane Remover", album: "♡", song: "Music Baby") == .heart && Era.of(artist: "Jane Remover", album: "Heart - EP", song: "So What?") == .heart, "heart the song and Heart the EP")
  ok(Era.of(artist: "dltzk", album: "frailty", song: "Pretender") == .frailty && Era.of(artist: "brakence", album: "punk2 (Deluxe)", song: "fwb") == .punk2 && Era.of(artist: "brakence", album: "", song: "Caffeine") == .hypochondriac, "dltzk, deluxe editions, missing albums")
  ok(Era.of(artist: "Someone Else", album: "hypochondriac", song: "x") == nil && Era.of(artist: "Jane Remover", album: "Teen Week", song: "Let Down") == nil, "nothing for other artists or eras without a prop")
  ok(Era.of(artist: "brakence feat. 50landing", album: "punk2", song: "nosering") == .punk2, "features still count")

  let worn: [Hat] = [.crown, .scarf, .bow]
  ok(Era.outfit(worn, era: .frailty, party: false).wear == Hat.dressed([.scarf, .bow]) && Era.outfit(worn, era: .frailty, party: false).prop == .frailty, "the map pin takes the hat's place")
  ok(Era.outfit(worn, era: .punk2, party: false).wear == Hat.dressed([.crown, .bow]), "the collar takes the scarf's")
  ok(Era.outfit(worn, era: .census, party: false).wear == Hat.dressed([.crown, .scarf]), "the grass takes the bow's")
  ok(Era.outfit(worn, era: .hypochondriac, party: false).wear == Hat.dressed(worn), "the thermometer goes with anything")
  let party = Era.outfit(worn, era: .frailty, party: true)
  ok(party.wear.contains(.party) && !party.wear.contains(.crown) && party.prop == nil, "a party hat wins over the map pin")
  ok(Era.outfit([], era: nil, party: false).wear.isEmpty, "nothing on, nothing added")
  ok(Era.allCases.allSatisfy { e in e.donning.count >= 2 && e.donning.allSatisfy { !$0.contains(":3") && $0.lowercased().contains(e.album.replacingOccurrences(of: "the ", with: "").lowercased()) } }, "each prop has its own lines, naming the album")

  // drawing: each prop shows up, on its own, without repainting him
  let plain = GlimArt.draw(.beacon, .dusk, wear: [], Pose(t: 1))
  for e in Era.allCases {
    let dressed = GlimArt.draw(.beacon, .dusk, wear: [], Pose(t: 1), prop: e)
    let changed = zip(plain.px, dressed.px).filter { $0 != $1 }.count
    ok(changed >= 8 && changed < 400, "\(e.rawValue) draws a small prop (\(changed) pixels)")
    let flipped = GlimArt.draw(.beacon, .dusk, wear: [], { var p = Pose(t: 1); p.flip = true; return p }(), prop: e)
    ok(zip(plain.px, flipped.px).contains { $0 != $1 }, "\(e.rawValue) still draws facing the other way")
  }
  ok(GlimArt.draw(.egg, .dusk, wear: [], Pose(), prop: .marrow).px == GlimArt.draw(.egg, .dusk, wear: [], Pose()).px, "eggs don't dress up")

  ok(Feature.eras.group == .moments && Feature.releaseDays.group == .talking && Feature.eras.key == "featureEras" && Feature.releaseDays.key == "featureReleaseDays", "both have switches")
}
