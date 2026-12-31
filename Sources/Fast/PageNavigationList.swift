// WebKit history actions extracted from the shared navigation list in Yab.
import AppKit

@MainActor
struct PageNavigationList {
    let stops: [Stop]
    let address: (Stop) -> URL?
    let take: (Stop) -> Void
    let history: () -> TabHistory

    init(web: PageView, back: Bool) {
        let (rows, pages) = web.stops(back: back)
        stops = rows
        address = { [weak web] in web?.address(of: $0, pages: pages) }
        take = { [weak web] in web?.take($0, back: back, pages: pages) }
        history = { [weak web] in web?.history() ?? TabHistory(entries: [], pick: { _ in }) }
    }
}
