// Modified for Cirrus. WebKit-only macOS fork.
import AppKit

/// A factory advertises only engines it can actually construct. A restored
/// choice unavailable in this build falls back to WebKit without starting it.
@MainActor
struct PageEngineFactory {
    let kinds: Set<PageEngineKind>
    let make: @MainActor (Tab, PageEngineKind) -> any PageHandle
    let sites: SiteEngineSettings
    let followsGlobalSelection: Bool

    init(kinds: Set<PageEngineKind>, sites: SiteEngineSettings? = nil, followsGlobalSelection: Bool = false,
         make: @escaping @MainActor (Tab, PageEngineKind) -> any PageHandle) {
        self.kinds = [.webKit]
        self.sites = sites ?? .shared
        self.followsGlobalSelection = followsGlobalSelection
        self.make = make
    }

    static var requestedEngine: PageEngineKind? { .webKit }
    static var chromiumEnabled: Bool { false }
    static var chromiumAvailable: Bool { false }

    static var standard: PageEngineFactory { .webKitOnly }
    func resolved(_ kind: PageEngineKind) -> PageEngineKind { .webKit }
}

/// The current committed entry, independent of an engine's back-stack token.
struct PageHistoryEntry: Equatable, Codable, Sendable {
    var url: URL
    var title: String
}

/// Copied colors can travel with an out-of-process engine's state events.
struct PageColor: Equatable, Codable, Sendable {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double
}

/// State reads are local mirrors. An engine never waits on its process to
/// answer a UI read, and neither WebKit values nor engine objects cross here.
enum PageStateChange: Equatable, Codable, Sendable {
    case title(String?)
    case url(URL?)
    case loading(Bool)
    case back(Bool)
    case forward(Bool)
    case theme(PageColor?)
    case underPage(PageColor?)
    case camera(PageMediaState)
    case microphone(PageMediaState)
    case screen(PageMediaState)
    case fullscreen(Bool)
}

@MainActor
protocol PageStateEvents: AnyObject {
    func page(_ page: any PageHandle, changed state: PageStateChange)
}
