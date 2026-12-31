// Modified for Cirrus. WebKit-only macOS fork.
import Foundation

enum Crx {
    enum Refused: LocalizedError {
        case notAnID, download(Int), empty, notCrx, unsignedOrWrong, unpack

        var errorDescription: String? {
            switch self {
            case .notAnID: return "Not a Web Store link or ID"
            case .download(let code): return "The Web Store said error \(code)"
            case .empty: return "No extension with that ID"
            case .notCrx: return "Choose an unpacked WebKit extension"
            case .unsignedOrWrong: return "Its signature doesn't check out"
            case .unpack: return "Couldn't open the package"
            }
        }
    }
    static let chromeVersion = "140.0.0.0"

    /// Thirty-two letters from a to p, wherever they are, a bare id, a store
    /// link, an old chrome.google.com/webstore link. Matched in the text
    /// itself, case aside: a lowercased copy's places aren't the text's own
    /// once a letter lowercases longer, "İ" to "i̇".
    static func id(in text: String) -> String? {
        let pattern = try! NSRegularExpression(pattern: "(?<![a-z])([a-p]{32})(?![a-z])", options: .caseInsensitive)
        let range = NSRange(text.startIndex..., in: text)
        guard let match = pattern.firstMatch(in: text, range: range),
              let found = Range(match.range(at: 1), in: text)
        else { return nil }
        return text[found].lowercased()
    }

    // Remote CRX packages are not a source of executable code in Cirrus.
    static func fetch(_ id: String) async throws -> Data { throw Refused.notCrx }
    static func verifiedZip(_ crx: Data, id: String) throws -> Data { throw Refused.notCrx }
    static func unpack(_ zip: Data, into folder: URL) throws { throw Refused.notCrx }

    static func letters(_ bytes: [UInt8]) -> String {
        String(bytes.flatMap { [$0 >> 4, $0 & 0x0f] }.map { Character(UnicodeScalar(UInt8(97) + $0)) })
    }

    /// Length-delimited fields only, which is all a CRX header holds.
}
