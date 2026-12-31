// Modified for Cirrus. WebKit-only macOS fork.
import AppKit

/// What a Chromium page can ask for beyond the camera, the microphone, where
/// you are and notifications, each named as Chromium's settings name it.
/// Yab's card asks, as a Chromium browser's bubble would, and the answer is kept for the
/// site like a notification's (docs/site-permissions.md). WebKit asks only
/// for pointer lock (WebKitPageEvents.requestPointerLock); its pages either
/// don't have the rest or don't ask.
enum SitePermission: String, CaseIterable {
    case clipboard, storage, topStorage = "top-storage", fonts, windows, idle, midi, pointer, keyboard, surface
    case protocolLinks = "protocol", files, quota

    /// What Site Controls calls it.
    var title: String {
        switch self {
        case .clipboard: return "Clipboard"
        case .storage, .topStorage: return "Cookies on other sites"
        case .fonts: return "Fonts"
        case .windows: return "Window management"
        case .idle: return "Device use"
        case .midi: return "MIDI devices"
        case .pointer: return "Pointer lock"
        case .keyboard: return "Keyboard lock"
        case .surface: return "Scrolling and zooming a shared tab"
        case .protocolLinks: return "Link types"
        case .files: return "Files"
        case .quota: return "Storage"
        }
    }

    /// What the card says it wants, after the site's name.
    var words: String {
        switch self {
        case .clipboard: return "see what you copied"
        case .storage, .topStorage: return "use its cookies and data on this site"
        case .fonts: return "use the fonts on this Mac"
        case .windows: return "manage windows on all your screens"
        case .idle: return "know when you’re using this Mac"
        case .midi: return "control your MIDI devices"
        case .pointer: return "lock and hide your pointer"
        case .keyboard: return "take over your keyboard"
        case .surface: return "scroll and zoom the tab you shared"
        case .protocolLinks: return "open a kind of link"
        case .files: return "see or change a file or folder you picked"
        case .quota: return "store more on this Mac"
        }
    }

    var symbol: String {
        switch self {
        case .clipboard: return "clipboard"
        case .storage, .topStorage: return "lock.open"
        case .fonts: return "textformat.abc"
        case .windows: return "macwindow"
        case .idle: return "clock"
        case .midi: return "music.note"
        case .pointer: return "cursor"
        case .keyboard: return "keyboard"
        case .surface: return "cursor.click"
        case .protocolLinks: return "link"
        case .files: return "folder"
        case .quota: return "archivebox"
        }
    }

    /// These last only as long as what asked: a handler lives in Chromium's
    /// own list, a file's grant with its handle, and Yab asks each time.
    var remembered: Bool { ![.protocolLinks, .files, .quota].contains(self) }

    nonisolated static func key(_ origin: String, _ kind: SitePermission) -> String { "permission.\(kind.rawValue).\(origin)" }

    /// Said for the site, by Browser.origin's spelling.
    @MainActor static func said(_ origin: String, _ kind: SitePermission) -> Bool? {
        Store.settings.object(forKey: key(origin, kind)) as? Bool
    }

    @MainActor static func remember(_ origin: String, _ kind: SitePermission, _ yes: Bool) {
        guard kind.remembered else { return }
        Store.settings.set(yes, forKey: key(origin, kind))
    }

    @MainActor static func forget(_ origin: String, _ kind: SitePermission) {
        Store.settings.removeObject(forKey: key(origin, kind))
    }

}

@MainActor
extension Browser {
    /// A question Chromium asks, and WebKit for pointer lock. Kept for the
    /// site whichever way it is answered, with no box, as a notification's is.
    func page(_ page: any PageHandle, permission kind: SitePermission, origin: PageOrigin,
              reply: @escaping @MainActor (Bool) -> Void) {
        guard let tab = self.tab(owning: page) else { return reply(false) }
        let site = Self.origin(scheme: origin.scheme, host: origin.host, port: origin.port)
        // A private window neither uses what was said nor leaves anything said.
        if !tab.shy, let said = SitePermission.said(site, kind) { return reply(said) }
        let host = origin.host.isEmpty ? (tab.address?.host() ?? "This page") : origin.host
        let question = PageAsk(kind: .site(kind), host: host)
        ask(question, on: tab) { answer, question in

            var yes = false
            if case .yes = answer { yes = true }
            if question.ticked, !tab.shy { SitePermission.remember(site, kind, yes) }
            reply(yes)
        }
    }

    /// Chrome's own two local network questions on a Chromium page: its check
    /// is the real one, so the card is all that's left to WebKit's rule.
    func page(_ page: any PageHandle, localNetwork kind: LocalNetwork.Kind, origin: PageOrigin,
              reply: @escaping @MainActor (Bool) -> Void) {
        guard let tab = self.tab(owning: page) else { return reply(false) }
        let site = Self.origin(scheme: origin.scheme, host: origin.host, port: origin.port)
        if let said = LocalNetwork.said(site, kind) { return reply(said) }
        let question = PageAsk(kind: .localNetwork(kind == .loopback), host: origin.host)
        ask(question, on: tab) { answer, _ in

            var yes = false
            if case .yes = answer { yes = true }
            LocalNetwork.remember(site, kind, yes)
            reply(yes)
        }
    }
}
