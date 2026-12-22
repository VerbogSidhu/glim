import Foundation

/// Focus sessions and reminders: counting, due times, typed times and lines. Called from tests.swift.
func focusTests(_ ok: (Bool, String) -> Void) {
  let t = Date(timeIntervalSince1970: 1_800_000_000)
  var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "UTC")!
  var day = FocusDay()
  ok(day.today(t, cal) == 0 && day.finish(t, cal) == 1 && day.finish(t, cal) == 2 && day.today(t, cal) == 2, "focus sessions are counted by the day")
  ok(day.today(t.addingTimeInterval(86400), cal) == 0 && day.finish(t.addingTimeInterval(86400), cal) == 1, "the count starts again the next day")
  ok(FocusTalk.minutesLeft(t.addingTimeInterval(1500), t) == 25 && FocusTalk.minutesLeft(t.addingTimeInterval(61), t) == 2 && FocusTalk.minutesLeft(t, t) == 1, "minutes left rounds up and never says none")
  ok(FocusTalk.lengths.map(FocusTalk.breakMinutes) == [3, 5, 10], "longer sessions, longer breaks")
  let done = FocusTalk.done(25, today: 3)
  ok(done.count >= 60 && done.allSatisfy { $0.contains("3 today") }, "plenty of ways to say done, all counting")
  let said = FocusTalk.early + FocusTalk.start(25) + done + RemindTalk.set(90) + RemindTalk.openers + RemindTalk.lateOpeners + RemindTalk.awayOpeners
  ok(!said.contains { $0.contains(":3") || $0.lowercased().contains("nya") }, "no :3 or nya in focus and reminder lines")
  // reminders
  var book = ReminderBook()
  ok(book.add("   ", minutes: 5, now: t) == nil && book.add("x", minutes: 0, now: t) == nil && book.nextDue == nil, "no empty or instant reminders")
  let b = book.add("call\n  mum ", minutes: 30, now: t), a = book.add("tea", minutes: 5, now: t)
  ok(b?.text == "call mum" && book.pending.map(\.text) == ["tea", "call mum"] && book.nextDue == a?.due && a?.id != b?.id, "tidied, numbered and kept in due order")
  ok(book.take(t.addingTimeInterval(200)).isEmpty, "nothing before it's due")
  ok(book.take(t.addingTimeInterval(299.5)).map(\.text) == ["tea"] && book.pending.count == 1 && book.told.map(\.text) == ["tea"], "due ones move to told")
  ok(book.take(t.addingTimeInterval(300)).isEmpty, "told once only")
  let back = try? JSONDecoder().decode(ReminderBook.self, from: JSONEncoder().encode(book))
  ok(back == book, "reminders survive being saved")
  book.remove(b!.id); ok(book.pending.isEmpty && book.nextDue == nil, "a reminder can be removed")
  for i in 0..<30 { book.add("r\(i)", minutes: i + 1, now: t) }
  ok(book.pending.count == ReminderBook.most, "the list has a limit")
  ok(book.take(t.addingTimeInterval(86400)).count == ReminderBook.most && book.told.count == ReminderBook.keptTold, "overdue ones all come at once, only the last few are kept")
  ok(ReminderBook.tidy(String(repeating: "a", count: 500)).count == ReminderBook.longest, "long text is cut")
  // typed times
  ok(["45", "45m", " 45 mins ", "2h", "1.5 hours", "1h30", "1 hr 5 min"].map(RemindTalk.minutes) == [45, 45, 45, 120, 90, 90, 65], "typed times are understood")
  ok(["", "soon", "0", "-5", "1:30", "999999", "200h", "h"].allSatisfy { RemindTalk.minutes($0) == nil }, "nonsense and over a week are refused")
  ok(RemindTalk.span(1) == "1 minute" && RemindTalk.span(60) == "1 hour" && RemindTalk.span(150) == "2 hours 30 minutes", "times are said properly")
  // messages
  let one = Reminder(id: 1, text: "tea", set: t, due: t)
  ok(RemindTalk.message([one], opener: "Oi:", now: t) == "Oi:\ntea", "on time: just the reminder")
  ok(RemindTalk.message([one], opener: "Late:", now: t.addingTimeInterval(600)) == "Late:\ntea\n(10 minutes late.)", "overdue says how late")
  ok(RemindTalk.message(Array(repeating: one, count: 6), opener: "Oi:", now: t).contains("and 2 more"), "a pile of them is summed up")
  ok(RemindTalk.reading("tea") >= 10 && RemindTalk.reading(String(repeating: "a", count: 900)) == 30, "bubbles stay long enough to read")
}
