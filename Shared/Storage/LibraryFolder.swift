import Foundation

enum LibraryFolder {
    private static let bookmarkKey = "library.folderBookmark"
    private static let localKey = "library.usesLocalFolder"

    static let folders = ["Books", "Journal", "Notes", "Highlights"]
    static let localRoot = URL.documentsDirectory.appending(path: "Readora", directoryHint: .isDirectory)

    static func restore() throws -> URL? {
        if UserDefaults.standard.bool(forKey: localKey) { return try prepare(localRoot) }
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return nil }
        var stale = false
        let folder = try URL(resolvingBookmarkData: data, options: resolveOptions, bookmarkDataIsStale: &stale)
        guard folder.startAccessingSecurityScopedResource() else { throw LibraryError.folderUnavailable }
        if stale { try saveBookmark(folder) }
        return try prepare(root(in: folder))
    }

    static func adopt(_ folder: URL) throws -> URL {
        guard folder.startAccessingSecurityScopedResource() else { throw LibraryError.folderUnavailable }
        let root = try prepare(root(in: folder))
        try saveBookmark(folder)
        UserDefaults.standard.set(false, forKey: localKey)
        return root
    }

    static func adoptLocal() throws -> URL {
        let root = try prepare(localRoot)
        UserDefaults.standard.set(true, forKey: localKey)
        return root
    }

    // Picking either "iCloud Drive" or the Readora folder inside it must lead both devices to the same library.
    static func root(in folder: URL) -> URL {
        let isLibrary = folder.lastPathComponent == "Readora"
            || FileManager.default.fileExists(atPath: folder.appending(path: "Books").path)
        return isLibrary ? folder : folder.appending(path: "Readora", directoryHint: .isDirectory)
    }

    static func prepare(_ root: URL) throws -> URL {
        for name in folders {
            try FileManager.default.createDirectory(at: root.appending(path: name), withIntermediateDirectories: true)
        }
        return root
    }

    private static func saveBookmark(_ folder: URL) throws {
        let data = try folder.bookmarkData(options: createOptions, includingResourceValuesForKeys: nil, relativeTo: nil)
        UserDefaults.standard.set(data, forKey: bookmarkKey)
    }

    #if os(macOS)
    private static let createOptions: URL.BookmarkCreationOptions = .withSecurityScope
    private static let resolveOptions: URL.BookmarkResolutionOptions = .withSecurityScope
    #else
    private static let createOptions: URL.BookmarkCreationOptions = []
    private static let resolveOptions: URL.BookmarkResolutionOptions = []
    #endif
}
