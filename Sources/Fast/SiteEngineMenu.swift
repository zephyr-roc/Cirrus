// Modified for Cirrus. WebKit-only macOS fork.
import SwiftUI

/// "Opens in" for Site Controls (mockup B, picked 2026-10-27): the choice lives
/// in the foot's "..." menu, and the panel gets a row in "This site" only
/// while the page's engine differs from what the window would use.
@MainActor
extension Tab {
    /// Whether the panel offers the choice at all: the build runs Chromium
    /// pages and this is an HTTP(S) page.
    var offersSiteEngine: Bool { false }
    var recommendedSiteEngine: PageEngineKind { .webKit }
    var effectiveSiteEngine: PageEngineKind { .webKit }
    var chosenSiteEngine: PageEngineKind { .webKit }
}

enum SiteEngineWords {
    static func name(_ kind: PageEngineKind) -> String { "WebKit" }
}

/// The three choices, the persisted one checked.
struct OpensInChoices: View {
    @ObservedObject var tab: Tab
    var done: () -> Void = {}

    var body: some View { EmptyView() }
}

/// "Opens in ›" in the foot menu.
struct OpensInMenu: View {
    @ObservedObject var tab: Tab
    var done: () -> Void = {}

    var body: some View { EmptyView() }
}

/// What the panel's "Opens in" row says, when it has anything to say.
struct SiteEngineRowFacts: Equatable {
    let kind: PageEngineKind
    let said: String
    /// A choice made here (a cross goes back to Auto), not a move Yab made.
    let chosen: Bool
    var title: String { "Opens in \(SiteEngineWords.name(kind))" }
}

@MainActor
extension Tab {
    var siteEngineRowFacts: SiteEngineRowFacts? { nil }
}

extension SiteControlsView {
    /// The row in "This site": the exception, or the move Yab made.
    func opensInRow(done: @escaping () -> Void) -> Setting? { nil }
}
