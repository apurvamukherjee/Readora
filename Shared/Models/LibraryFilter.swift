import Foundation

enum LibraryFilter: Hashable, Sendable {
    case all, favorites, writing
    case status(BookManifest.Status)
    case collection(String)

    var title: String {
        switch self {
        case .all: "Library"
        case .favorites: "Favorites"
        case .writing: "My Books"
        case .status(let status): status.label
        case .collection(let name): name
        }
    }

    func includes(_ book: BookManifest) -> Bool {
        switch self {
        case .status(let status): return book.status == status
        case .collection(let name): return book.collections.contains(name)
        case .all: return book.status != .archived
        case .favorites: return book.isFavorite && book.status != .archived
        case .writing: return book.kind == .authored && book.status != .archived
        }
    }
}
