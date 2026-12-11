import Foundation

enum CoordinatedFiles {
    static func write(_ data: Data, to url: URL) throws {
        var coordError: NSError?
        var writeError: Error?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forReplacing, error: &coordError) { target in
            do { try data.write(to: target, options: .atomic) } catch { writeError = error }
        }
        if let error = coordError ?? writeError { throw error }
    }

    // Coordinated read also triggers download of evicted iCloud files (prototype test 4).
    static func read(_ url: URL) throws -> Data {
        var coordError: NSError?
        var result: Result<Data, Error> = .failure(CocoaError(.fileReadUnknown))
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordError) { target in
            result = Result { try Data(contentsOf: target) }
        }
        if let coordError { throw coordError }
        return try result.get()
    }
}
