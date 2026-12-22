import Foundation

/// The shortcuts that save work have to give exactly the same answers as doing it the long way.
func thriftTests(_ ok: (Bool, String) -> Void) {
  let c = GlimArt.draw(.beacon, .dusk, wear: [.crown, .scarf], Pose(t: 1)), slow = PixelCanvas(c.w, c.h), quick = PixelCanvas(c.w, c.h)
  slow.px = c.px; quick.px = c.px
  // The outline, worked out one neighbour at a time, with something drawn right up to the edges too.
  for x in [slow, quick] { x.rect(0, 0, 3, 3, 0xFF0000); x.rect(c.w - 2, c.h - 4, 2, 4, 0x00FF00); x.rect(0, 40, 1, 1, 0x0000FF) }
  var add: [Int] = []
  for y in 0..<slow.h { for x in 0..<slow.w where slow.px[y * slow.w + x] >> 24 < 128 {
    if slow.alpha(x - 1, y) > 200 || slow.alpha(x + 1, y) > 200 || slow.alpha(x, y - 1) > 200 || slow.alpha(x, y + 1) > 200 { add.append(y * slow.w + x) }
  } }
  for i in add { slow.px[i] = 0xFF12_3456 }
  quick.outline(0x123456)
  ok(!add.isEmpty && slow.px == quick.px, "the quick outline matches the slow one, edges and all")
  ok(GlimArt.draw(.beacon, .dusk, wear: [.crown, .scarf], Pose(t: 1)).same(as: c), "the same pose is the same picture")
  let moved = PixelCanvas(c.w, c.h); moved.px = c.px; moved.set(0, 0, 0xFFFFFF)
  ok(!c.same(as: moved) && !c.same(as: nil) && !PixelCanvas(4, 2).same(as: PixelCanvas(2, 4)), "one pixel, no picture or another shape counts as different")
  ok(Cider.movedOn(1.02, in: 1) && Cider.movedOn(2.4, in: 2.5), "a song moving along at the right speed is playing")
  ok(!Cider.movedOn(0, in: 1) && !Cider.movedOn(0.5, in: 1) && !Cider.movedOn(40, in: 1) && !Cider.movedOn(-3, in: 1) && !Cider.movedOn(30, in: 30), "paused, just paused, skipped about or not asked for ages: ask Cider")
}
