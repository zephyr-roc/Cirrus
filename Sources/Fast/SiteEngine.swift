// Modified for Cirrus. WebKit-only macOS fork.
import Foundation

/// HTTP(S) hosts, with the conventional www alias sharing a site's rule.
/// Recommended is represented by absence, so resetting leaves no stale override.
enum SiteEngineChoice: String, Codable, CaseIterable, Sendable {
    case recommended, chromium, webKit
}

@MainActor
struct SiteEngineSettings {
    static let shared = SiteEngineSettings(store: Store.settings)
    let store: UserDefaults

    static func host(_ url: URL?) -> String? {
        guard let url, ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
              let raw = url.host, !raw.isEmpty else { return nil }
        let host = raw.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
        return host.isEmpty ? nil : host
    }

    func choice(for url: URL?) -> SiteEngineChoice { .recommended }
    @discardableResult func set(_ choice: SiteEngineChoice, for url: URL) -> Bool { false }
}

@MainActor extension PageEngineFactory {
    func resolved(_ current: PageEngineKind, at url: URL?) -> PageEngineKind { .webKit }
}

@MainActor extension Tab {
    var siteEngineChoice: SiteEngineChoice { .recommended }
    var engineProfileMatches: Bool { true }
    func wantsWebKit(for url: URL, emeFailure: Bool = false) -> Bool { true }
    static func protectedSite(_ url: URL?) -> String? { nil }
    func protectsVideo(at url: URL?) -> Bool { false }
    func routesToChromium(_ target: URL, byPerson: Bool = true, method: String? = "GET") -> Bool { false }
    func routeSiteEngine(_ request: URLRequest, byPerson: Bool = false) async throws -> Bool { false }
    func setSiteEngineChoice(_ choice: SiteEngineChoice) async throws {}
}
