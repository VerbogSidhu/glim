import Foundation

/// The on/off switches for what he does by himself. Called from tests.swift.
@MainActor func featureTests(_ ok: (Bool, String) -> Void) {
  ok(Feature.allCases.allSatisfy(\.on) && Feature.allOn, "every switch starts on")
  ok(Set(Feature.allCases.map(\.key)).count == Feature.allCases.count && Feature.dreams.key == "featureDreams" && Feature.songTalk.key == "featureSongTalk", "each switch has its own key")
  ok(Set(Feature.allCases.map(\.title)).count == Feature.allCases.count, "each switch has its own title")
  ok(Feature.Group.allCases.allSatisfy { g in Feature.allCases.contains { $0.group == g } }, "every group has a switch in it")
  Feature.dreams.on = false; ok(!Feature.dreams.on && Feature.happenings.on && !Feature.allOn, "turning dreams off leaves the rest alone")
  Feature.turnAllOn(); ok(Feature.allOn, "turn everything back on")
  // photos: off stops the ones he snaps himself, never one you take
  let p = PetStore(folder: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)); p.s.form = .wick; p.s.asleep = false
  Feature.photos.on = false; ok(p.snap(.hatched) == nil && p.snap(.you) != nil, "photos off: no auto snaps, yours still develop")
  Feature.photos.on = true; ok(p.snap(.hatched) != nil, "photos back on")
  Feature.turnAllOn()
}
