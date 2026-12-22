import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    enum Order: String, CaseIterable {
        case recent = "Recent", title = "Title", author = "Author", added = "Date Added"
    }

    let filter: LibraryFilter
    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store
    @AppStorage("library.order") private var order = Order.recent
    @AppStorage("library.asList") private var asList = false
    @State private var isDropTarget = false

    static let importTypes: [UTType] = [.pdf, .plainText] + [UTType(filenameExtension: "md")].compactMap { $0 }

    private var books: [BookManifest] {
        let matching = store.sortedBooks.filter(filter.includes)
        return switch order {
        case .recent: matching
        case .title: matching.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        case .author: matching.sorted { $0.author.localizedStandardCompare($1.author) == .orderedAscending }
        case .added: matching.sorted { $0.added > $1.added }
        }
    }

    var body: some View {
        Group {
            if books.isEmpty { empty } else { content }
        }
        .background(Theme.background)
        .navigationTitle(filter.title)
        .toolbar { toolbar }
        .dropDestination(for: URL.self) { urls, _ in
            let files = urls.filter(\.isFileURL)
            Task { await store.importFiles(files) }
            return !files.isEmpty
        } isTargeted: { isDropTarget = $0 }
        .overlay {
            if isDropTarget {
                RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(Theme.accent, lineWidth: 2).padding(8).allowsHitTesting(false)
            }
        }
    }

    private var content: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                if filter == .all, let current = store.currentlyReading { ContinueReading(book: current) }
                if asList { list } else { grid }
            }
            .padding(.bottom, 32)
        }
        .refreshable { await store.rescan() }
    }

    private var grid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: gridWidth, maximum: gridWidth * 1.4), spacing: 26, alignment: .top)], spacing: 32) {
            ForEach(books) { book in
                Button { app.open(book) } label: { BookTile(book: book) }
                    .buttonStyle(.plain)
                    .contextMenu { BookMenu(book: book) }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, filter == .all ? 0 : 16)
    }

    private var gridWidth: CGFloat {
        #if os(macOS)
        150
        #else
        140
        #endif
    }

    private var list: some View {
        LazyVStack(spacing: 0) {
            ForEach(books) { book in
                Button { app.open(book) } label: { BookRow(book: book) }
                    .buttonStyle(.plain)
                    .contextMenu { BookMenu(book: book) }
                Divider().padding(.leading, 82)
            }
        }
        .padding(.horizontal, 24)
    }

    @ViewBuilder private var empty: some View {
        if !store.hasLoaded {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filter == .all {
            ContentUnavailableView {
                Label("Your library is empty", systemImage: "books.vertical")
            } description: {
                Text("Add PDF, Markdown or text files, or start a book of your own.")
            } actions: {
                Button("Add Files…") { app.isImporting = true }.prominentGlass()
                Button("New Book…") { app.isNamingBook = true }.buttonStyle(.glass)
            }
            .frame(maxHeight: .infinity)
        } else {
            ContentUnavailableView("Nothing here yet", systemImage: "book.closed", description: Text(emptyHint)).frame(maxHeight: .infinity)
        }
    }

    private var emptyHint: String {
        switch filter {
        case .writing: "Books you write appear here."
        case .favorites: "Mark a book as a favorite from its menu."
        default: "Change a book’s status or collections from its menu."
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu("View options", systemImage: "line.3.horizontal.decrease") {
                Picker("Layout", selection: $asList) {
                    Label("Grid", systemImage: "square.grid.2x2").tag(false)
                    Label("List", systemImage: "list.bullet").tag(true)
                }
                Picker("Sort by", selection: $order) { ForEach(Order.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
            }
            .pickerStyle(.inline)
        }
        ToolbarItem(placement: .primaryAction) {
            Menu("Add", systemImage: "plus") {
                Button("Add Files…", systemImage: "square.and.arrow.down") { app.isImporting = true }
                Button("New Book…", systemImage: "book") { app.isNamingBook = true }
            }
        }
    }
}

struct ContinueReading: View {
    let book: BookManifest
    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var backdrop: CGImage?

    private var fraction: Double { store.progress[book.id]?.position.fraction ?? 0 }

    var body: some View {
        HStack(alignment: .center, spacing: 28) {
            BookCover(book: book).frame(width: sizeClass == .compact ? 104 : 150)
            VStack(alignment: .leading, spacing: 10) {
                Text(book.title)
                    .font(.system(sizeClass == .compact ? .title2 : .largeTitle, design: .serif, weight: .semibold))
                    .lineLimit(3)
                if !book.author.isEmpty { Text(book.author).foregroundStyle(.secondary) }
                ProgressView(value: fraction) { Text("\(Int((fraction * 100).rounded()))% read").font(.callout).foregroundStyle(.secondary) }
                    .frame(maxWidth: 260)
                Button("Continue Reading") { app.open(book) }
                    .prominentGlass()
                    .controlSize(.large)
                    .padding(.top, 6)
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .padding(.vertical, sizeClass == .compact ? 0 : 16)
        .background {
            Theme.obsidian.overlay {
                if let backdrop {
                    Image(decorative: backdrop, scale: 1).resizable().scaledToFill().blur(radius: 60, opaque: true).opacity(0.35)
                }
            }
            .clipped()
            .backgroundExtensionEffect()
            // Extends under the sidebar and toolbar, but fades out before the grid below.
            .mask(alignment: .bottom) {
                LinearGradient(stops: [.init(color: .black, location: 0.85), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom)
                    .padding(.horizontal, -400)
                    .padding(.top, -400)
            }
        }
        .task(id: book.id) {
            backdrop = nil
            guard book.kind == .pdf, let url = store.disk.originalURL(book) else { return }
            backdrop = await CoverRenderer.shared.cover(for: book.id, original: url)
        }
    }
}

struct BookTile: View {
    let book: BookManifest
    @Environment(LibraryStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            BookCover(book: book)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(book.title).font(.callout.weight(.medium)).lineLimit(2)
                    if book.isFavorite { Image(systemName: "heart.fill").font(.caption).foregroundStyle(Theme.accent).accessibilityLabel("Favorite") }
                }
                Text(store.subtitle(book)).font(.caption).foregroundStyle(Theme.secondaryText).lineLimit(1)
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

struct BookRow: View {
    let book: BookManifest
    @Environment(LibraryStore.self) private var store

    var body: some View {
        HStack(spacing: 16) {
            BookCover(book: book).frame(width: 42)
            VStack(alignment: .leading, spacing: 3) {
                Text(book.title).lineLimit(1)
                Text([book.author, store.subtitle(book)].filter { !$0.isEmpty }.joined(separator: ", "))
                    .font(.caption).foregroundStyle(Theme.secondaryText).lineLimit(1)
            }
            Spacer()
            if book.isFavorite { Image(systemName: "heart.fill").foregroundStyle(Theme.accent).accessibilityLabel("Favorite") }
        }
        .padding(.vertical, 10)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

extension LibraryStore {
    func subtitle(_ book: BookManifest) -> String {
        if book.kind == .authored, book.status == .reading {
            let count = chapters(of: book.id).count
            return count == 1 ? "1 chapter" : "\(count) chapters"
        }
        if book.status == .reading, let progress = progress[book.id] { return "\(Int((progress.position.fraction * 100).rounded()))% read" }
        return book.status.label
    }
}
