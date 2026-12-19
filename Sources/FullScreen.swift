import CoreGraphics

/// Works out whether something is filling a whole screen, from where windows are. Never their titles or contents.
enum FullScreen {
    struct Window { var layer: Int, rect: CGRect, mine = false, alpha = 1.0 }
    /// The menu bar's own window, which every screen has until something goes full screen on it.
    static let menuBar = Int(CGWindowLevelForKey(.mainMenuWindow))

    /// A zoomed window under a notch is exactly the size of a full-screen one, so size alone can't tell them apart.
    /// The difference is the menu bar, which only leaves for the real thing. Everything here is measured from the top left.
    static func fills(_ screen: CGRect, _ windows: [Window]) -> Bool {
        guard screen.width > 0, !windows.contains(where: { $0.layer == menuBar && $0.rect.intersects(screen) }) else { return false }
        return windows.contains { w in
            let r = w.rect.intersection(screen)
            return !w.mine && w.alpha > 0.1 && (w.layer == 0 || w.layer > 1000) && r.width >= screen.width * 0.99 && r.height >= screen.height * 0.9
        }
    }
    static func windows(me: Int) -> [Window] {
        ((CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]) ?? []).compactMap { d in
            guard let l = d[kCGWindowLayer as String] as? Int, let b = d[kCGWindowBounds as String] as? [String: Any], let r = CGRect(dictionaryRepresentation: b as CFDictionary) else { return nil }
            return Window(layer: l, rect: r, mine: d[kCGWindowOwnerPID as String] as? Int == me, alpha: d[kCGWindowAlpha as String] as? Double ?? 1)
        }
    }
}
