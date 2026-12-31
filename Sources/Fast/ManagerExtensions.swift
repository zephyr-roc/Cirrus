// Modified for Cirrus. WebKit-only macOS fork.
import AppKit
import Combine
@MainActor
final class ManagerExtensions: ObservableObject {
    static let shared = ManagerExtensions()

    private var following: [ObjectIdentifier: AnyCancellable] = [:]
    var installed: [Installed] { Extensions.here.installed }
    func base(_ id: String) -> URL? { Extensions.here.contexts[id]?.baseURL }
    var origins: [String] { Extensions.shared.contexts.values.map(\.baseURL.absoluteString) }
    func icon(_ id: String, side: CGFloat) -> NSImage? { Extensions.here.icon(for: id, side: side) }
    func refresh() {}
    func setEnabled(_ id: String, _ on: Bool) { Extensions.here.setEnabled(id, on) }
    func add(_ id: String, confirm: Bool = true) {
        if !ApplePasswordExtensionRoute.intercept(id) { Extensions.here.installFolder() }
    }
    var adding: String? { Extensions.here.busy }
    func addFailed(_ id: String) -> Bool { Extensions.here.installErrors[PasswordManagers.canonical(id)] != nil }
    func press(_ id: String, on tab: Tab?) { Extensions.here.press(id) }
}
