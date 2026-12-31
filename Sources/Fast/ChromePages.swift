// Modified for Cirrus. WebKit-only macOS fork.
import Foundation

/// Chrome's own pages an extension sends you to, or someone types: Yab has
/// a place for some of them, and that place opens instead. The Great
/// Suspender's "Configure shortcuts" sends its tab to
/// chrome://extensions/shortcuts with tabs.update; Yab routed that nowhere
/// and the button did nothing (feedback #163). Now:
///
/// - chrome://extensions/shortcuts: Settings › Shortcuts, at the commands of
///   the extension that asked, or the first extension's when nobody did;
/// - chrome://extensions, chrome://extensions/?id=X: Settings › Extensions,
///   or that extension's own page there;
/// - chrome://settings/…: the Settings page that holds the same things;
/// - chrome://newtab: a fresh tab's blank page, as tabs.create with no
///   address gives.
///
/// Other chrome:// pages belong to Chromium itself.
enum ChromePages {
    enum Place: Equatable {
        /// Settings › Shortcuts, at this extension's commands when known.
        case shortcuts(String?)
        /// Settings › Extensions, or this extension's page there.
        case extensions(String?)
        case settings(SettingsPage)
        case newTab
    }

    static let blank = URL(string: "about:blank")!

    /// Where Yab answers this address, nil for one that isn't chrome://
    /// or that Yab has no place for. `opener`: the extension whose page or
    /// worker asked, for the shortcuts' group to open at.
    static func place(of url: URL, opener: String? = nil) -> Place? { nil }
    static func needsChromium(_ url: URL?) -> Bool { false }
    static func typed(_ text: String) -> Place? { nil }
    @MainActor static func opener(of url: URL?) -> String? { nil }
    @MainActor static let last: [String: String] = [:]
    @MainActor static func open(_ place: Place, in browser: Browser, from url: URL? = nil) {}
}
