import Foundation

enum CoordinatedFiles {
    static func write(_ data: Data, to url: URL, presenter: (any NSFilePresenter)? = nil) throws {
        try coordinateWrite(url, .forReplacing, presenter) { try data.write(to: $0, options: .atomic) }
    }

    static func create(_ data: Data, at url: URL, presenter: (any NSFilePresenter)? = nil) throws {
        try coordinateWrite(url, [], presenter) { try data.write(to: $0, options: .withoutOverwriting) }
    }

    // forMerging makes iCloud fetch the newest contents first, so the transform never starts from a stale copy.
    static func update(
        _ url: URL,
        presenter: (any NSFilePresenter)? = nil,
        _ transform: (Data?) throws -> Data
    ) throws {
        try coordinateWrite(url, .forMerging, presenter) { target in
            let existing: Data?
            do {
                existing = try Data(contentsOf: target)
            } catch CocoaError.fileReadNoSuchFile {
                existing = nil
            }
            try transform(existing).write(to: target, options: .atomic)
        }
    }

    static func delete(_ url: URL, presenter: (any NSFilePresenter)? = nil) throws {
        try coordinateWrite(url, .forDeleting, presenter) { target in
            do {
                try FileManager.default.removeItem(at: target)
            } catch CocoaError.fileNoSuchFile {
                return
            }
        }
    }

    // Coordinated read also triggers download of evicted iCloud files (prototype test 4).
    static func read(_ url: URL, presenter: (any NSFilePresenter)? = nil) throws -> Data {
        var coordError: NSError?
        var result: Result<Data, Error> = .failure(CocoaError(.fileReadUnknown))
        NSFileCoordinator(filePresenter: presenter).coordinate(readingItemAt: url, options: [], error: &coordError) { target in
            result = Result { try Data(contentsOf: target) }
        }
        if let coordError { throw coordError }
        return try result.get()
    }

    private static func coordinateWrite(
        _ url: URL,
        _ options: NSFileCoordinator.WritingOptions,
        _ presenter: (any NSFilePresenter)?,
        _ body: (URL) throws -> Void
    ) throws {
        var coordError: NSError?
        var bodyError: Error?
        NSFileCoordinator(filePresenter: presenter).coordinate(writingItemAt: url, options: options, error: &coordError) { target in
            do { try body(target) } catch { bodyError = error }
        }
        if let error = coordError ?? bodyError { throw error }
    }
}
