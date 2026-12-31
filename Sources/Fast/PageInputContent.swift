// Modified for Cirrus. WebKit-only macOS fork.
import AppKit

/// Input hints belong to the page that owns the authenticated focus relay.
/// Updating one must never construct or substitute a different engine.
@MainActor
protocol PageInputContent: AnyObject {
    func updateInputContent(_ kind: String?)
}

extension PageView: PageInputContent {}
