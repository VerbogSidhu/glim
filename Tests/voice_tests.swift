import Foundation

/// Glim's voice. Called from tests.swift. (Not babble.swift: on a case-insensitive Mac its object file would clash with Sources/Babble.swift.)
func voiceTests(_ ok: (Bool, String) -> Void) {
  typealias B = Babble
  func secs(_ b: [B.Bit]) -> Double { b.reduce(0) { $0 + $1.len } }
  func clean(_ a: [Float]) -> Bool { a.allSatisfy { $0.isFinite && abs($0) <= 0.71 } && a.contains { abs($0) > 0.15 } }
  let t = B.Tone()
  ok(B.plan("Hello there!", t) == B.plan("Hello there!", t), "the same line always sounds the same")
  ok(B.plan("Hello there!", t) != B.plan("Goodbye now!", t), "different lines sound different")
  ok(B.tokens("hi :3 (aside) *purrs* >:3 why?") == [.word("hi"), .mark(":3"), .act("purrs"), .mark(">:3"), .word("why"), .mark("?")], "reads words, faces, actions and marks, and skips asides")
  let q = B.plan("Really?", t).last!, e = B.plan("Really.", t).last!
  ok(q.to > q.from * 1.3 && e.to < e.from, "a question goes up, a statement comes down")
  ok(B.plan("ok :3", t).suffix(3) == ArraySlice(B.mew(t.pitch)), "a :3 ends in a little mew")
  ok(B.plan("*purrs*", t).contains { $0.kind == .purr } && B.plan("mrrrrrp", t).contains { $0.kind == .trill } && B.plan("zzz", t).contains { $0.kind == .breath }, "purrs, mrrps and snores are the real thing")
  ok(B.plan("*stares*", t).isEmpty && B.plan("(a slow blink means I love you :3)", t).isEmpty, "quiet actions and asides make no sound")
  ok(B.plan("Hehehe! Stop!", t).filter { $0.kind == .breath }.count >= 3, "hehehe is a giggle")
  let loud = B.plan("NOPE", t).filter { if case .vowel = $0.kind { return true }; return false }, soft = B.plan("nope", t).filter { if case .vowel = $0.kind { return true }; return false }
  ok(loud.first!.loud > soft.first!.loud, "shouting is louder")
  let long = String(repeating: "This is a very long sentence that goes on and on. ", count: 8) + ":3"
  ok(secs(B.plan(long, t)) < B.cap + 0.9, "long lines don't ramble: \(String(format: "%.2f", secs(B.plan(long, t))))s")
  ok(B.Tone.of(.spark, .calm).pitch > B.Tone.of(.gloam, .calm).pitch && B.Tone.of(.wick, .grumpy).pitch < B.Tone.of(.wick, .bouncy).pitch && B.Tone.of(.wick, .calm, sleepy: true).pace < 1, "little ones squeak, grumpy is low, sleepy is slow")
  ok(B.plan("Hello!", B.Tone.of(.egg, .calm)).count == 3, "an egg only goes mm-mm")
  let lines = Feeling.allCases.flatMap(\.lines) + ["mrrp :3", "GOTCHA >:3", "*boop received*", "WAAAAH", "I'm FINE. :<", "achoo!", "*pop pop pop*", "+5 coins <3", "nya :3", "mlem", "Hmph.", "...peep?", "*sniff* They grow up so fast."]
  ok(lines.allSatisfy { let b = B.plan($0, .of(.flicker, .cuddly)); return b.isEmpty || clean(B.render(b)) }, "all \(lines.count) sample lines render clean sound")
  ok(clean(B.render(B.purr(1.1))) && clean(B.render(B.munch(760, 3))) && clean(B.render(B.snore(760))) && clean(B.render(B.sneeze(760))), "purr, nom nom, snore and sneeze render clean sound")
}
