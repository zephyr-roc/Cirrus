// Modified for Cirrus. WebKit-only macOS fork.
import Foundation
import WebKit
enum SiteAgent {
    static func chrome(on day: Date = Date()) -> String {
        head + "\(version(on: day)).0.0.0 Safari/537.36"
    }

    /// Chrome's major version in that agent.
    static func version(on day: Date = Date()) -> Int {
        let start = Date(timeIntervalSince1970: 1_759_190_400)  // 2025-09-30
        return 141 + max(0, Int(day.timeIntervalSince(start) / (28 * 86_400)))
    }

    /// The agent a page at this address goes with: Chrome's for the hosts
    /// above, nil (Yab's own) anywhere else.
    static func agent(for url: URL?) -> String? { nil }
    /// Before a main frame loads `url`: the view's agent made the one that
    /// address goes with. True when it changed, so the load is asked again
    /// with it in its own request too. Another agent (Developer Mode's
    /// Device) is left as it is.
    @MainActor static func apply(_ web: WKWebView, for url: URL) -> Bool {
        let now = web.customUserAgent ?? ""
        if !now.isEmpty, !isOurs(now) { return false }
        let wanted = agent(for: url) ?? ""
        guard now != wanted else { return false }
        web.customUserAgent = wanted.isEmpty ? nil : wanted
        return true
    }

    static let head = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/"

    static func isOurs(_ agent: String) -> Bool {
        agent.hasPrefix(head) && agent.hasSuffix(".0.0.0 Safari/537.36")
    }
}
