import AppKit

/// Keeps Glim up to date from the releases on GitHub (github.com/VerbogSidhu/glim).
/// It asks GitHub once a day for the latest release, and only ever downloads after you say yes.
/// The new copy is checked (same app, right version, intact signature) before it replaces this one.
/// Glim's save lives in Application Support, so updating never touches his progress.
@MainActor final class Updater {
    nonisolated static let repo = "VerbogSidhu/glim"
    private var busy = false, timer: Timer?
    /// The release on offer, if newer than this copy.
    struct Release: Sendable { var version: Version, notes: String, zip: URL, page: URL }

    var current: Version { Version(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0") ?? Version("0")! }

    /// Checks soon after launch, then once a day. Test runs never check.
    func start() {
        guard !DesktopPet.trace else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 45) { [weak self] in self?.check(quietly: true) }
        timer = Timer.scheduledTimer(withTimeInterval: 24 * 3600, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.check(quietly: true) } }
    }

    /// Looks for a newer release. Quietly means: say nothing unless there is one (and you haven't skipped it).
    func check(quietly: Bool) {
        guard !busy else { return }
        busy = true
        Task {
            let found = await Self.latest()
            busy = false
            guard let found else { if !quietly { tell("Couldn't reach GitHub", "Check your internet connection and try again.") }; return }
            guard found.version > current else { if !quietly { tell("Glim is up to date", "You have the newest version, \(current).") }; return }
            if quietly, UserDefaults.standard.string(forKey: "skippedVersion") == found.version.description { return }
            offer(found)
        }
    }

    nonisolated static func latest() async -> Release? {
        var r = URLRequest(url: URL(string: "https://api.github.com/repos/\(Self.repo)/releases/latest")!, timeoutInterval: 15)
        r.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept"); r.setValue("Glim-updater", forHTTPHeaderField: "User-Agent")
        guard let (data, resp) = try? await URLSession.shared.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200,
              let d = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let tag = d["tag_name"] as? String, let v = Version(tag),
              let assets = d["assets"] as? [[String: Any]], let zip = assets.first(where: { ($0["name"] as? String) == "Glim.zip" })?["browser_download_url"] as? String,
              let zipURL = URL(string: zip), zipURL.host?.hasSuffix("github.com") == true else { return nil }
        let page = URL(string: d["html_url"] as? String ?? "") ?? URL(string: "https://github.com/\(Self.repo)/releases")!
        return Release(version: v, notes: d["body"] as? String ?? "", zip: zipURL, page: page)
    }

    private func offer(_ r: Release) {
        let a = NSAlert(); a.messageText = "Glim \(r.version) is out!"
        let notes = r.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        a.informativeText = "You have \(current).\(notes.isEmpty ? "" : "\n\n" + String(notes.prefix(600)))\n\nHis save and progress stay exactly as they are."
        a.addButton(withTitle: "Update Now"); a.addButton(withTitle: "Later"); a.addButton(withTitle: "Skip This Version")
        NSApp.activate(ignoringOtherApps: true)
        switch a.runModal() {
        case .alertFirstButtonReturn: install(r)
        case .alertThirdButtonReturn: UserDefaults.standard.set(r.version.description, forKey: "skippedVersion")
        default: break
        }
    }

    private func install(_ r: Release) {
        busy = true
        Task {
            defer { busy = false }
            do {
                let (fresh, work) = try await Self.prepare(r)
                let here = Bundle.main.bundleURL
                guard FileManager.default.isWritableFile(atPath: here.deletingLastPathComponent().path) else { try? FileManager.default.removeItem(at: work); throw Fail("Glim can't replace itself where it is (\(here.deletingLastPathComponent().path)). Download it from the release page instead.") }
                try Self.swap(here, with: fresh, cleanup: work, after: ProcessInfo.processInfo.processIdentifier, then: "/usr/bin/open")
                NSApp.terminate(nil)
            } catch {
                let a = NSAlert(); a.messageText = "The update didn't work"; a.informativeText = (error as? Fail)?.why ?? error.localizedDescription
                a.addButton(withTitle: "Open Release Page"); a.addButton(withTitle: "OK")
                if a.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(r.page) }
            }
        }
    }
    /// Downloads and unpacks the release, and checks it's the real thing: the same app, the version promised,
    /// with an intact signature. Returns the new app and the folder to tidy away afterwards.
    nonisolated static func prepare(_ r: Release, id: String? = Bundle.main.bundleIdentifier) async throws -> (URL, URL) {
        let work = FileManager.default.temporaryDirectory.appendingPathComponent("glim-update-" + UUID().uuidString)
        do {
            try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
            let (tmp, resp) = try await URLSession.shared.download(from: r.zip)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { throw Fail("The download didn't come through.") }
            let zip = work.appendingPathComponent("Glim.zip"); try FileManager.default.moveItem(at: tmp, to: zip)
            guard run("/usr/bin/ditto", ["-x", "-k", zip.path, work.path]) == 0 else { throw Fail("The download couldn't be unpacked.") }
            let fresh = work.appendingPathComponent("Glim.app")
            guard let b = Bundle(url: fresh), b.bundleIdentifier == id,
                  Version(b.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") == r.version,
                  run("/usr/bin/codesign", ["--verify", "--deep", "--strict", fresh.path]) == 0 else { throw Fail("The download didn't check out, so nothing was changed.") }
            _ = run("/usr/bin/xattr", ["-dr", "com.apple.quarantine", fresh.path])
            return (fresh, work)
        } catch { try? FileManager.default.removeItem(at: work); throw error }
    }
    /// Once process `pid` has quit: swaps the new app in, keeping the old one until the swap has worked, then runs `then` on it.
    nonisolated static func swap(_ here: URL, with fresh: URL, cleanup: URL, after pid: Int32, then: String) throws {
        let script = """
        while kill -0 \(pid) 2>/dev/null; do sleep 0.2; done
        mv "$1" "$1.old" && mv "$2" "$1" && rm -rf "$1.old" || { [ -d "$1.old" ] && [ ! -d "$1" ] && mv "$1.old" "$1"; }
        "$4" "$1"; rm -rf "$3"
        """
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/sh"); p.arguments = ["-c", script, "glim-update", here.path, fresh.path, cleanup.path, then]
        try p.run()
    }
    struct Fail: Error { let why: String; init(_ w: String) { why = w } }
    private func tell(_ title: String, _ text: String) { let a = NSAlert(); a.messageText = title; a.informativeText = text; NSApp.activate(ignoringOtherApps: true); a.runModal() }
    @discardableResult nonisolated static func run(_ tool: String, _ args: [String]) -> Int32 {
        let p = Process(); p.executableURL = URL(fileURLWithPath: tool); p.arguments = args; p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return -1 }; p.waitUntilExit(); return p.terminationStatus
    }
}
