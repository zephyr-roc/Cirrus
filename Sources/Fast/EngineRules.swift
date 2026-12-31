// Modified for Cirrus. WebKit-only macOS fork.
import AppKit
import Combine
import SwiftUI

struct EngineBuiltInRule: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    /// Matched as ChromiumDRM matches: the domain itself or below it.
    let domains: [String]
    let engine: PageEngineKind
    let reason: String

    /// The host its mark is fetched for.
    var host: String { domains[0] }

    static let protectedVideo = "Protected video"

    /// Our own CEF has no Widevine and no Apple Pay: those go to WebKit.
    static let all: [EngineBuiltInRule] = []

    static func matching(host: String) -> EngineBuiltInRule? {
        nil
    }
}

/// The default engine, as the Settings menu names it.
enum EngineDefault: String, CaseIterable, Sendable {
    case auto, webKit, webKitFirst, chromium

    /// What the menu offers. WebKit First stays out until its cost under memory
    /// pressure is understood (the 8 GB stand: 19% more memory than WebKit).
    static let offered: [EngineDefault] = [.webKit]

    var title: String {
        switch self {
        case .auto: "Auto"
        case .webKit: "WebKit"
        case .webKitFirst: "WebKit First"
        case .chromium: "Chromium"
        }
    }

    /// The engine of a tab with no rule and memory to spare.
    var base: PageEngineKind {
        switch self {
        case .auto, .chromium: .chromium
        case .webKit, .webKitFirst: .webKit
        }
    }
}

/// What decided a tab's engine, for the hover card's foot.
struct EngineDecision: Equatable, Sendable {
    enum Source: Equatable, Sendable {
        /// ⌘K's Open in: this tab only, until it closes.
        case tab
        case own
        case builtIn(String)
        /// The default engine, Auto or not.
        case standard
        /// Memory was tight when the tab opened: WebKit First chose Chromium.
        /// Auto never spares (the owner, 2026-11-02).
        case spared
    }
    let kind: PageEngineKind
    let source: Source

    var reason: String? {
        guard case .builtIn(let id) = source else { return nil }
        return EngineBuiltInRule.all.first { $0.id == id }?.reason ?? EngineBuiltInRule.protectedVideo
    }
}

enum EngineRules {
    static let defaultKey = "engine.default"
    static let builtInPrefix = "engine.builtin."
    static let ownPrefix = "site.engine."

    /// Whether this build has Yab's own Chromium (YAB_CEF=1), or a development
    /// world asking for it. Without it there is no Engine page and no actions.
    /// PageEngineFactory.chromiumAvailable, read off the main actor too.
    static var available: Bool { false }
    static var memoryTight: Bool { false }

    /// The rule order, kept free of the store so it can be tested alone.
    /// `base` is the engine the tab would use with no rule: the window's.
    static func decide(held: PageEngineKind?, own: SiteEngineChoice, builtIn: (rule: String, kind: PageEngineKind)?,
                       base: PageEngineKind, auto: Bool, webKitFirst: Bool = false, tight: Bool) -> EngineDecision {
        return EngineDecision(kind: .webKit, source: .standard)
    }
}

/// The rules live in the same defaults as the old Opens in: own rules keep
/// their `site.engine.<host>` keys, so nothing needs migrating.
@MainActor
extension SiteEngineSettings {
    struct OwnRule: Identifiable, Equatable {
        let host: String
        let kind: PageEngineKind
        var id: String { host }
    }

    /// The owner's rules, by host.
    var ownRules: [OwnRule] {
        store.dictionaryRepresentation().compactMap { key, value in
            guard key.hasPrefix(EngineRules.ownPrefix), let raw = value as? String,
                  let choice = SiteEngineChoice(rawValue: raw), choice != .recommended else { return nil }
            return OwnRule(host: String(key.dropFirst(EngineRules.ownPrefix.count)), kind: choice == .chromium ? .chromium : .webKit)
        }
        .sorted { $0.host < $1.host }
    }

    func setOwn(_ kind: PageEngineKind?, host: String) {
        let key = EngineRules.ownPrefix + host
        if let kind { store.set(kind == .chromium ? SiteEngineChoice.chromium.rawValue : SiteEngineChoice.webKit.rawValue, forKey: key) }
        else { store.removeObject(forKey: key) }
    }

    /// A built-in rule's engine, the owner's override first.
    func engine(of rule: EngineBuiltInRule) -> PageEngineKind {
        store.string(forKey: EngineRules.builtInPrefix + rule.id).flatMap(PageEngineKind.init(rawValue:)) ?? rule.engine
    }

    /// Picking a built-in rule's own engine again removes the override.
    func set(_ kind: PageEngineKind, for rule: EngineBuiltInRule) {
        let key = EngineRules.builtInPrefix + rule.id
        if kind == rule.engine { store.removeObject(forKey: key) } else { store.set(kind.rawValue, forKey: key) }
    }

    /// The built-in rule for this page, with its engine now.
    func builtIn(for url: URL?) -> (rule: String, kind: PageEngineKind)? {
        guard let host = Self.host(url) else { return nil }
        if let rule = EngineBuiltInRule.matching(host: host) { return (rule.id, engine(of: rule)) }
        // An isolated acceptance world's stand-in for a protected service.

        return nil
    }

    /// Auto unless Chromium or WebKit First was picked by name. WebKit is the
    /// window's own engine (YabPageEngine), not a value kept here.
    var auto: Bool {
        let picked = store.string(forKey: EngineRules.defaultKey)
        return picked != EngineDefault.chromium.rawValue && picked != EngineDefault.webKitFirst.rawValue
    }

    var webKitFirst: Bool { store.string(forKey: EngineRules.defaultKey) == EngineDefault.webKitFirst.rawValue }

    /// Chromium picked by name as the default engine, not Auto: no page is
    /// moved to WebKit on a guess, only by a rule.
    var chromiumByName: Bool { store.string(forKey: EngineRules.defaultKey) == EngineDefault.chromium.rawValue }

    func decide(_ base: PageEngineKind, at url: URL?, held: PageEngineKind? = nil,
                tight: Bool = false) -> EngineDecision {
        EngineDecision(kind: .webKit, source: .standard)
    }
}

@MainActor
extension EngineRules {
    /// What the Default engine menu shows.
    static var standard: EngineDefault { .webKit }
    static func choose(_ value: EngineDefault) {}

    /// Yab's own pages: their addresses are answered by handlers on WebKit's
    /// configuration, and Chromium would show a failed load.
    nonisolated static func onlyWebKit(_ url: URL?) -> Bool {
        guard let scheme = url?.scheme?.lowercased() else { return false }
        return scheme == "yab" || scheme == "yab-artifact"
    }

    /// Which pages the default engine applies to: web pages and a tab with
    /// none yet. Another scheme's page keeps the engine that owns it.
    nonisolated static func followsDefault(_ url: URL?) -> Bool {
        guard let url else { return true }
        return ["http", "https", "about", "data", "file"].contains(url.scheme?.lowercased() ?? "")
    }

    /// A tab coming back from the session: saved engines record the default
    /// of their day, so the default now decides, or a choice never reaches
    /// the tabs of a profile that has only ever been WebKit. Rules decide
    /// on top of it when the page opens.
    nonisolated static func restored(saved: PageEngineKind, url: URL?, standard: PageEngineKind?) -> PageEngineKind {
        return .webKit
    }
}

/// The page's view of the rules, refreshed when the defaults change.
@MainActor
final class EngineRulesModel: ObservableObject {
    static let shared = EngineRulesModel()

    @Published private(set) var own: [SiteEngineSettings.OwnRule] = []
    @Published private(set) var standard: EngineDefault = .webKit
    @Published private(set) var builtIn: [String: PageEngineKind] = [:]
    private var watch: NSObjectProtocol?

    private init() {
        reload()
        watch = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: nil) { _ in
            // Never queue: .main: a writer on another thread would wait for the main thread.
            DispatchQueue.main.async { MainActor.assumeIsolated { EngineRulesModel.shared.reload() } }
        }
    }

    func reload() {
        let sites = SiteEngineSettings.shared
        let own = sites.ownRules
        if own != self.own { self.own = own }
        let standard = EngineRules.standard
        if standard != self.standard { self.standard = standard }
        let builtIn = Dictionary(uniqueKeysWithValues: EngineBuiltInRule.all.map { ($0.id, sites.engine(of: $0)) })
        if builtIn != self.builtIn { self.builtIn = builtIn }
    }
}

// MARK: - tabs

@MainActor
extension PageEngineFactory {
    func opening(_ tab: Tab) -> PageEngineKind { .webKit }
    func upcoming(_ tab: Tab, at url: URL?) -> PageEngineKind { .webKit }
}

@MainActor extension Tab {
    var engineDefaultBase: PageEngineKind { .webKit }
    var engineDecision: EngineDecision { EngineDecision(kind: .webKit, source: .standard) }
    var engineFoot: String? { nil }
    func spareFits(_ url: URL?) -> Bool { true }
    func leavesEngine(for url: URL) -> Bool { false }
    var engineActionPlan: (other: PageEngineKind, always: Bool)? { nil }
    var engineActionTitles: [String] { [] }
}
extension Browser {
    func engineActions(for tab: Tab) -> [FieldAction] { [] }
}
