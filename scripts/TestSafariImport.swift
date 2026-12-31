import Foundation
#if canImport(WebKit)
import AppKit
import WebKit
#endif

/// Run against a disposable Applications directory, without touching Safari.
@main
struct TestSafariImport {
    @MainActor static func main() async throws {
        let files = FileManager.default
        let root = files.temporaryDirectory.resolvingSymlinksInPath()
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        defer { try? files.removeItem(at: root) }
        let app = root.appendingPathComponent("Applications/Sample.app")
        func fixture(_ name: String, _ point: String = "web-extension",
                     _ permissions: [String] = [], companion: Bool = false) throws -> URL {
            let contents = app.appendingPathComponent("Contents/PlugIns/\(name).appex/Contents")
            let resources = contents.appendingPathComponent("Resources", isDirectory: true)
            try files.createDirectory(at: resources, withIntermediateDirectories: true)
            var attributes: [String: Any] = ["NSExtensionPointIdentifier": "com.apple.Safari.\(point)"]
            if companion { attributes["SFSafariAssociatedContentBlockers"] = ["example.blocker"] }
            let info: [String: Any] = ["CFBundleDisplayName": name, "NSExtension": attributes]
            try PropertyListSerialization.data(fromPropertyList: info, format: .binary, options: 0)
                .write(to: contents.appendingPathComponent("Info.plist"))
            if point == "web-extension" {
                let manifest: [String: Any] = [
                    "name": name, "manifest_version": 3, "version": "1.2",
                    "description": "WebKit fixture", "permissions": permissions,
                    "host_permissions": ["https://example.com/*"],
                    "content_scripts": [["matches": ["https://example.com/*"], "js": ["mark.js"]]]
                ]
                try JSONSerialization.data(withJSONObject: manifest)
                    .write(to: resources.appendingPathComponent("manifest.json"))
                try Data("document.documentElement.dataset.cirrus = 'ok'".utf8)
                    .write(to: resources.appendingPathComponent("mark.js"))
            }
            return resources
        }

        let first = try fixture("Cloud")
        _ = try fixture("Sky")
        _ = try fixture("Native", "extension")
        _ = try fixture("Block", "content-blocker")
        _ = try fixture("Combined", companion: true)
        _ = try fixture("Unrelated", "other")
        let companion = try fixture("Bridge", "web-extension", ["nativeMessaging"])
        let corrupt = try fixture("Broken")
        try Data("{".utf8).write(to: corrupt.appendingPathComponent("manifest.json"))
        let list = SafariExtensionCatalog.scan(roots: [root, root])
        precondition(list.count == 7, "Unexpected entries \(list)")
        precondition(list.allSatisfy { $0.app == "Sample.app" })
        precondition(list.filter { $0.reason == nil }.map(\.name) == ["Cloud", "Sky"])
        precondition(list.first { $0.name == "Cloud" }?.version == "1.2")
        precondition(SafariExtensionCatalog.inspect(first.deletingLastPathComponent().deletingLastPathComponent()).count == 1)
        try SafariExtensionCatalog.validate(first)
        for invalid in [companion, corrupt] {
            precondition((try? SafariExtensionCatalog.validate(invalid)) == nil)
        }
        let copy = root.appendingPathComponent("review", isDirectory: true)
        try files.copyItem(at: first, to: copy)
        let link = first.appendingPathComponent("outside")
        try files.createSymbolicLink(at: link, withDestinationURL: root)
        precondition((try? SafariExtensionCatalog.validate(first)) == nil)
        try SafariExtensionCatalog.validate(copy)
        print("Safari catalog, independent selection, duplicate roots, native dependencies, links and staged copy passed.")
        #if canImport(WebKit)
        _ = NSApplication.shared
        let web = try await WKWebExtension(resourceBaseURL: copy)
        precondition(web.displayName == "Cloud")
        let context = WKWebExtensionContext(for: web)
        let example = URL(string: "https://example.com/")!
        precondition(!context.hasAccess(to: example))
        for pattern in web.allRequestedMatchPatterns.union(web.requestedPermissionMatchPatterns) {
            context.setPermissionStatus(.grantedExplicitly, for: pattern)
        }
        let controller = WKWebExtensionController()
        try controller.load(context)
        precondition(context.isLoaded && context.hasAccess(to: example))
        precondition(!context.hasAccess(to: URL(string: "https://example.org/")!))
        try controller.unload(context)
        precondition(!context.isLoaded)
        print("WebKit loaded and unloaded the selected copy. Only the reviewed origin received access.")
        #endif
    }
}
