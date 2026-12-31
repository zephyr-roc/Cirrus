import Foundation

/// Reads metadata only. A host app or its native plug-in is never launched.
enum SafariExtensionCatalog {
    struct Entry: Identifiable, Sendable {
        let app: String
        let name: String
        let version: String
        let resources: URL
        let reason: String?
        var id: String { resources.standardizedFileURL.path }
    }

    static func scan(roots: [URL] = FileManager.default.urls(
        for: .applicationDirectory, in: [.localDomainMask, .userDomainMask]
    )) -> [Entry] {
        var result: [Entry] = []
        var seen = Set<String>()
        let files = FileManager.default
        for root in roots {
            guard let entries = files.enumerator(at: root, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey],
                                                 options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { continue }
            for case let path as URL in entries {
                if entries.level >= 3 { entries.skipDescendants() }
                guard path.pathExtension.lowercased() == "app" else { continue }
                entries.skipDescendants()
                for entry in inspect(path) where seen.insert(entry.id).inserted { result.append(entry) }
            }
        }
        return result.sorted { ($0.app, $0.name, $0.id) < ($1.app, $1.name, $1.id) }
    }

    static func inspect(_ app: URL) -> [Entry] {
        let plugins = app.appendingPathComponent("Contents/PlugIns")
        let paths = app.pathExtension.lowercased() == "appex" ? [app] :
            ((try? FileManager.default.contentsOfDirectory(at: plugins, includingPropertiesForKeys: nil)) ?? [])
        let root = app.standardizedFileURL
        guard root.resolvingSymlinksInPath().path == root.path else { return [] }
        return paths.sorted(by: { $0.path < $1.path }).compactMap { bundle -> Entry? in
            guard bundle.pathExtension.lowercased() == "appex" else { return nil }
            let contents = bundle.appendingPathComponent("Contents")
            let plist = contents.appendingPathComponent("Info.plist")
            let resources = contents.appendingPathComponent("Resources", isDirectory: true)
            let manifest = resources.appendingPathComponent("manifest.json")
            guard [plist,manifest].allSatisfy({ $0.resolvingSymlinksInPath().path == $0.standardizedFileURL.path }),
                  let info = dictionary(plist, plist: true), let point = info["NSExtension"] as? [String:Any],
                  let kind = point["NSExtensionPointIdentifier"] as? String,
                  ["com.apple.Safari.web-extension", "com.apple.Safari.extension", "com.apple.Safari.content-blocker"].contains(kind)
            else { return nil }
            let json = dictionary(manifest, plist: false)
            let reason: String?
            switch kind {
            case "com.apple.Safari.extension": reason = "Safari app extension · native code"
            case "com.apple.Safari.content-blocker": reason = "Safari content blocker"
            default:
                if (point["SFSafariAssociatedContentBlockers"] as? [Any])?.isEmpty == false {
                    reason = "Requires a companion content blocker"
                } else if json?["name"] as? String == nil || json?["version"] as? String == nil || json?["manifest_version"] as? Int == nil {
                    reason = "Missing or invalid manifest"
                } else if (json?["permissions"] as? [String])?.contains("nativeMessaging") == true {
                    reason = "Requires its Safari companion app"
                } else {
                    reason = nil
                }
            }
            let name = (json?["name"] as? String).flatMap { $0.hasPrefix("__MSG_") ? nil : $0 }
                ?? (info["CFBundleDisplayName"] as? String) ?? bundle.deletingPathExtension().lastPathComponent
            return Entry(app: app.lastPathComponent, name: name,
                         version: json?["version"] as? String ?? info["CFBundleShortVersionString"] as? String ?? "",
                         resources: resources, reason: reason)
        }
    }

    private static func dictionary(_ url: URL, plist: Bool) -> [String: Any]? {
        guard let meta = try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
              meta.isRegularFile == true, let bytes = meta.fileSize, bytes <= 1_000_000,
              let data = try? Data(contentsOf: url) else { return nil }
        if plist { return (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: Any] }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    /// Reject links before asking WebKit to read a staged package.
    static func validate(_ folder: URL) throws {
        let keys: Set<URLResourceKey> = [.isSymbolicLinkKey, .isRegularFileKey, .isDirectoryKey]
        let refused = CocoaError(.fileReadCorruptFile)
        var unreadable = false
        guard try folder.resourceValues(forKeys: keys).isSymbolicLink != true,
              let iterator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: Array(keys),
                errorHandler: { _,_ in unreadable = true; return false }) else { throw refused }
        for case let url as URL in iterator {
            let state = try url.resourceValues(forKeys: keys)
            guard state.isSymbolicLink != true, state.isRegularFile == true || state.isDirectory == true else { throw refused }
        }
        guard !unreadable, let json = dictionary(folder.appendingPathComponent("manifest.json"), plist: false),
              (json["permissions"] as? [String])?.contains("nativeMessaging") != true else { throw refused }
    }
}
