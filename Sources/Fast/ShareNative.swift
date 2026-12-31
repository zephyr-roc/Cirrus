// Modified for Cirrus. WebKit-only macOS fork.
import AppKit
import ScreenCaptureKit

/// macOS's own picker for a Chromium page, where Screen Recording is off: it
/// hands back a filter that needs no permission, and ShareFeed takes that.
/// WebKit goes through its own getDisplayMedia instead; Chromium's would open
/// Chrome's picker, which a page in Yab never gets.
///
/// Watched once and for good. macOS tells its watchers what was picked on a
/// queue of its own, walking its list of them as it goes; taking this one
/// off that list from the main thread while it walked it threw "Collection
/// was mutated while being enumerated" inside ScreenCaptureKit and took the
/// whole app down the moment a window or screen was picked (crash reports
/// 3129, 3586, 3974, 4542: Meet's share, and every call with it). WebKit's
/// own picker answers the same watchers: an answer nobody here asked for is
/// left alone.
final class ShareSystemPicker: NSObject, SCContentSharingPickerObserver, @unchecked Sendable {
    static let shared = ShareSystemPicker(picker: SCContentSharingPicker.shared)
    private let picker: any ShareSystemPicking
    private var answer: (@MainActor (SCContentFilter?) -> Void)?
    private var watching = false
    private var quitting: NSObjectProtocol?

    init(picker: any ShareSystemPicking) {
        self.picker = picker
    }

    @MainActor
    func present(windows: Bool, done: @escaping @MainActor (SCContentFilter?) -> Void) {
        answer?(nil)
        answer = done
        var look = SCContentSharingPickerConfiguration()
        look.allowedPickerModes = windows ? [.singleWindow, .singleApplication] : [.singleDisplay]
        picker.defaultConfiguration = look
        if !watching {
            watching = true
            picker.add(self)
        }
        picker.isActive = true
        // Left up by an app that quits, macOS's picker stays over every screen.
        quitting = quitting ?? NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: nil) { _ in
            SCContentSharingPicker.shared.isActive = false
        }
        picker.present()
    }

    /// What macOS said, on the main thread. Only an answer to Yab's own ask
    /// puts the picker away: WebKit's may still be up.
    func finish(_ filter: SCContentFilter?) {
        DispatchQueue.main.async { [self] in
            MainActor.assumeIsolated { settle(filter) }
        }
    }

    @MainActor
    func settle(_ filter: SCContentFilter?) {
        guard let done = answer else { return }
        answer = nil
        picker.isActive = false
        done(filter)
    }

    func contentSharingPicker(_ picker: SCContentSharingPicker, didCancelFor stream: SCStream?) { finish(nil) }
    func contentSharingPicker(_ picker: SCContentSharingPicker, didUpdateWith filter: SCContentFilter, for stream: SCStream?) { finish(filter) }
    func contentSharingPickerStartDidFailWithError(_ error: any Error) { finish(nil) }
}

/// What ShareSystemPicker asks of macOS's picker, so a test can stand in for it.
protocol ShareSystemPicking: AnyObject {
    var defaultConfiguration: SCContentSharingPickerConfiguration { get set }
    var isActive: Bool { get set }
    func add(_ observer: any SCContentSharingPickerObserver)
    func remove(_ observer: any SCContentSharingPickerObserver)
    func present()
}

extension SCContentSharingPicker: ShareSystemPicking {}

extension Browser {
    /// macOS's picker for a Chromium page: its answer goes through ShareFeed.
    func sharePicked(_ tab: Tab, frame: PageFrame, token: String, most: CGSize?, windows: Bool) {
        ShareSystemPicker.shared.present(windows: windows) { [weak self, weak tab] filter in
            guard let self, let tab else { return }
            guard let filter else { return self.shareRefused(tab, frame, token) }
            let id = UUID().uuidString
            let session = Share.Session(id: id, caller: tab, browser: self, frame: frame, source: .window(0), token: token)
            session.most = most
            let scale = CGFloat(filter.pointPixelScale), size = filter.contentRect.size
            let pixels = ShareFeed.pixels(size, scale: scale, most: most)
            Share.shared.add(session)
            self.shareAccepted(tab, frame, token, ["choice": "own", "id": id, "surface": filter.style == .window ? "window" : "monitor",
                                                   "label": "", "width": pixels.width, "height": pixels.height]) { ready in
                guard ready else { return Share.shared.end(id, tellPage: false) }
                guard Share.shared.sessions[id] === session else { return }
                Share.shared.start(session, filter, rect: nil, points: size, scale: scale, cursor: true)
            }
        }
    }
}
