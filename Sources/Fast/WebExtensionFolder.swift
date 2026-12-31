// Adapted from Yab for WebKit extension folders in Cirrus.
import Foundation
import CryptoKit

enum WebExtensionFolder {
    static func unpackedKey(_ source: URL) throws -> Data {
        let manifest = try manifest(in: source)
        if let encoded = manifest["key"] as? String,
           let key = Data(base64Encoded: encoded, options: .ignoreUnknownCharacters), !key.isEmpty { return key }
        return Data(source.standardizedFileURL.path.utf8)
    }

    static func unpackedID(_ source: URL) throws -> String {
        let digest = SHA256.hash(data: try unpackedKey(source))
        return String(digest.prefix(16).flatMap { [$0 >> 4, $0 & 15] }.map { Character(UnicodeScalar(97 + $0)) })
    }
    static func manifest(in folder: URL) throws -> [String: Any] {
        let data = try Data(contentsOf: folder.appendingPathComponent("manifest.json"))
        guard data.count <= 1_000_000, let manifest = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw Crx.Refused.unpack
        }
        return manifest
    }
}
