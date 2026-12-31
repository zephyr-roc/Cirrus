// Modified for Cirrus. WebKit-only macOS fork.
import Foundation

enum PageEngineSelection {
    static let key = "YabPageEngine"
    static let supportsChromium = false
    static let bundledChromium = false

    // Old preferences, a restored session and command-line overrides all
    // converge here. There is no external engine loader in this target.
    static func requested(defaults: String?, environment: String?, permitted: Bool,
                          bundledChromium: Bool = false, supportsChromium: Bool = false) -> PageEngineKind? {
        .webKit
    }
}
