import Foundation

enum LibraryFormat {
    static let version = 1

    private struct Probe: Decodable { let version: Int }

    static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return encoder
    }()

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    // Refusing newer files matters: rewriting one here would drop fields this version does not know about.
    static func decode<Value: Decodable>(_ type: Value.Type, from data: Data) throws -> Value {
        guard try decoder.decode(Probe.self, from: data).version <= version else { throw LibraryError.newerFormat }
        return try decoder.decode(type, from: data)
    }
}

enum LibraryError: LocalizedError, Equatable {
    case newerFormat
    case missingBook
    case unsupportedFile(String)
    case duplicate(title: String)
    case unreadableText(String)
    case unreadablePDF(String)
    case downloadsPending(Int)
    case notABackup
    case folderUnavailable

    var errorDescription: String? {
        switch self {
        case .newerFormat: "This file was saved by a newer version of Readora. Update Readora on this device to open it."
        case .missingBook: "This book is no longer in the library."
        case .unsupportedFile(let name): "“\(name)” isn’t a PDF, Markdown or text file."
        case .duplicate(let title): "“\(title)” is already in your library."
        case .unreadableText(let name): "“\(name)” couldn’t be read as text."
        case .unreadablePDF(let name): "“\(name)” couldn’t be opened. It may be damaged or password-protected."
        case .downloadsPending(let count): "\(count) files are still in iCloud. Wait for them to download, then try again."
        case .notABackup: "That folder isn’t a Readora backup. If you have a .zip file, open it first, then choose the folder inside."
        case .folderUnavailable: "Readora can’t reach your library folder. It may have been moved or renamed."
        }
    }
}

struct BookManifest: Codable, Identifiable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        case pdf, markdown, text, authored

        var fileName: String? {
            switch self {
            case .pdf: "original.pdf"
            case .markdown: "original.md"
            case .text: "original.txt"
            case .authored: nil
            }
        }
    }

    enum Status: String, Codable, CaseIterable, Sendable {
        case unread, reading, finished, archived

        var label: String {
            switch self {
            case .unread: "Unread"
            case .reading: "Reading"
            case .finished: "Finished"
            case .archived: "Archived"
            }
        }
    }

    var version = LibraryFormat.version
    var id = UUID()
    var title: String
    var author = ""
    var kind: Kind
    var status = Status.unread
    var isFavorite = false
    var tags: [String] = []
    var collections: [String] = []
    var chapterOrder: [UUID] = []
    var checksum: String?
    var added = Date.now
    var modified = Date.now
}

struct ReadingPosition: Codable, Hashable, Sendable {
    var page: Int?
    var fraction: Double
}

struct ReadingProgress: Codable, Hashable, Sendable {
    var version = LibraryFormat.version
    var device: String
    var position: ReadingPosition
    var updated = Date.now
}
