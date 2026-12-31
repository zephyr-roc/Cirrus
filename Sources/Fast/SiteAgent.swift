// Modified for Cirrus. WebKit-only macOS fork.
import WebKit

enum SiteAgent {
    // Preserve WKWebView's default identity and explicit Developer Tools overrides.
    @MainActor static func apply(_ web: WKWebView, for url: URL) -> Bool { false }
}
