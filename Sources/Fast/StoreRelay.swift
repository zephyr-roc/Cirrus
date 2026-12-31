// Modified for Cirrus. WebKit-only macOS fork.
import Combine
import WebKit

// The Chrome Web Store, made to work for this browser.
//
// The store sees a browser that isn't Chrome and says so: a banner asking to
// "Switch to Chrome", and an "Add to Chrome" button that stays gray. yab
// installs from the store on its own (Extensions.install, through Crx), so on
// the store's pages the banner goes and the gray button is replaced by an
// "Add to yab" one, the button people already look for, rather than a bar
// at the bottom of the window they would have to notice. What gets installed
// is read from the tab's own address, never from anything the page says; the
// page only asks, and the usual confirmation still stands between the asking
// and the installing.

final class StoreRelay: NSObject, PageScriptReceiving {
    static let name = "yabStore"

    weak var tab: Tab?

    func receive(_ message: PageScriptMessage) {}
}

/// A tab held without keeping it open.
struct WeakTab {
    weak var tab: Tab?
    init(_ tab: Tab) { self.tab = tab }
}

extension Browser {
    /// Where "Chrome Web Store…" goes: its extensions, not its themes.
    static let webStore = URL(string: "https://chromewebstore.google.com/category/extensions")!

    /// The page's "Add to yab" was pressed: the extension this tab is showing.
    func addFromStore(_ tab: Tab) { Extensions.here.installFolder() }
    /// Reduce Motion, and a notice should say so instead.
    func arrived(_ id: String, name: String, icon: NSImage?) -> Bool {
        guard #available(macOS 15.4, *),
              let tab = storeAskers.removeValue(forKey: id)?.tab, tab === active,
              let page = tab.webKitOnly("WebKit page message relay", build: false), page.window != nil,
              let icon, let sky = hoard.sky,
              !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        else { return false }
        let extensions = Extensions.of(tab: tab)
        // A beat for the question's sheet to go up, off the page.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self, weak page, weak sky] in
            guard let page, let sky else { return }
            page.evaluateInYab("window.__yabStore ? window.__yabStore.spot() : null") { result in
                MainActor.assumeIsolated {
                    let found = result as? [String: Any]
                    guard let start = (found?["logo"] as? [String: Any] ?? found?["button"] as? [String: Any]).flatMap({ Browser.rect($0, in: page) }) else {
                        extensions.hop()
                        return
                    }
                    sky.fly(icon: icon, from: start, to: {
                        guard let puzzle = extensions.anchors[Extensions.menuAnchor]?.view, puzzle.window === page.window else { return nil }
                        return puzzle.convert(NSPoint(x: puzzle.bounds.midX, y: puzzle.bounds.midY), to: nil)
                    }) { home in
                        page.evaluateInYab("window.__yabStore && window.__yabStore.landed()")
                        if home { extensions.hop() } else { self?.announce("\(name) installed", mark: "puzzlepiece.extension", feedback: .success) }
                    }
                }
            }
        }
        return true
    }

    /// A box the page measured, in CSS pixels from its top left, in the
    /// window's points.
    private static func rect(_ box: [String: Any], in page: WKWebView) -> CGRect? {
        guard let x = box["x"] as? Double, let y = box["y"] as? Double,
              let width = box["width"] as? Double, let height = box["height"] as? Double, width > 0, height > 0
        else { return nil }
        let zoom = page.pageZoom * page.magnification
        var rect = CGRect(x: x * zoom, y: y * zoom, width: width * zoom, height: height * zoom)
        if !page.isFlipped { rect.origin.y = page.bounds.height - rect.maxY }
        return page.convert(rect, to: nil)
    }

    /// Tells a store page what is installed and what is on its way, so its
    /// button can say "Added to yab" or "Adding…".
    func tellStore(_ tab: Tab) {}
    func followStore() {}
}
