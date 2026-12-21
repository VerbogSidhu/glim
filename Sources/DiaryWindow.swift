import AppKit
import SwiftUI

/// His diary, in its own little window from his menu. Nothing about it goes on the desktop.
@MainActor final class DiaryWindow {
    static let shared = DiaryWindow()
    private var window: NSWindow?

    func show(name: String) {
        let w = window ?? NSWindow(contentRect: NSRect(x: 0, y: 0, width: 380, height: 440), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        if window == nil { w.isReleasedWhenClosed = false; w.center(); window = w }
        w.title = "\(name)'s Diary"
        w.contentView = NSHostingView(rootView: DiaryView(name: name, diary: Diary.load(), songs: ListenLog.load()))
        NSApp.activate(); w.makeKeyAndOrderFront(nil)
    }
}

/// Newest day first. Today is always there, even before anything has happened, and so is any day with songs in it.
struct DiaryView: View {
    let name: String
    let days: [Diary.Day], songs: ListenLog
    let kept: Bool
    @State private var at = 0

    init(name: String, diary: Diary, songs: ListenLog) {
        self.name = name; self.songs = songs; kept = Feature.diary.on
        let today = Diary.stamp(Date())
        let stamps = Set(diary.days.map(\.day)).union(songs.plays.map { Diary.stamp(Date(timeIntervalSince1970: $0.at)) }).union([today])
        days = stamps.sorted(by: >).map { diary.day($0) ?? Diary.Day(day: $0) }
    }

    var body: some View {
        let d = days[min(at, days.count - 1)]
        let date = Diary.date(d.day)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Plate("Later", plain: true, off: at == 0) { at = max(0, at - 1) }
                Spacer(minLength: 4)
                Plate("Earlier", plain: true, off: at >= days.count - 1) { at = min(days.count - 1, at + 1) }
            }
            if let date { PixelText(date.formatted(.dateTime.weekday(.wide).day().month(.wide)), Ink.dark, 1.5) }
            if !kept { Text("\(name) isn't keeping a diary right now. Turn it back on under Things \(name) Does.").font(typed(11.5)).foregroundStyle(Color(Ink.red)).fixedSize(horizontal: false, vertical: true) }
            ScrollView {
                Text(Diary.entry(d, songs: Diary.songs(on: d.day, in: songs)))
                    .font(typed(13.5)).frame(maxWidth: .infinity, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                    .padding(10).background(Notched(2).fill(Color(0xFFFCF1))).overlay(Notched(2).stroke(Color(Ink.paperEdge), lineWidth: 2))
                    .padding(.trailing, 10)
            }
        }
        .padding(14).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(Ink.paper))
    }
}
