import SwiftUI
import UniformTypeIdentifiers

struct BookStudio: View {
    let bookID: UUID
    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store
    @State private var chapter: UUID?
    @State private var deletion: DocumentLocation?
    @State private var export: ExportFile?
    @State private var isExportingPDF = false

    private var chapters: [(id: UUID, document: TextDocument)] { store.chapters(of: bookID) }

    var body: some View {
        layout
            .background(Theme.background)
            .navigationTitle(store.books[bookID]?.title ?? "")
            .inlineTitle()
            .toolbar { toolbar }
            .deletesDocument($deletion)
            .fileExporter(
                isPresented: Binding { export != nil } set: { if !$0 { export = nil } },
                document: export, contentType: export?.type ?? .data, defaultFilename: export?.name
            ) { result in
                if case .failure(let error) = result { store.message = error.localizedDescription }
            }
    }

    @ViewBuilder private var layout: some View {
        #if os(macOS)
        HStack(spacing: 0) {
            chapterList.frame(width: 240).background(Theme.surface.opacity(0.5))
            Divider()
            if let id = chapter ?? chapters.first?.id, chapters.contains(where: { $0.id == id }) {
                DocumentEditor(location: .chapter(book: bookID, id: id), titlePrompt: "Chapter title")
            } else {
                noChapters.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        #else
        if chapters.isEmpty { noChapters } else { chapterList }
        #endif
    }

    private var noChapters: some View {
        ContentUnavailableView {
            Label("No chapters", systemImage: "text.book.closed")
        } actions: {
            Button("Add Chapter", action: addChapter).prominentGlass()
        }
    }

    private var chapterList: some View {
        List {
            ForEach(chapters, id: \.id) { item in
                Button { select(item.id) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.document.displayTitle).lineLimit(2)
                        Text("\(item.document.wordCount) words").font(.caption).foregroundStyle(Theme.secondaryText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .listRowBackground(rowBackground(item.id))
                .deletable { deletion = .chapter(book: bookID, id: item.id) }
            }
            .onMove { source, destination in Task { await store.moveChapters(of: bookID, from: source, to: destination) } }
        }
        .clearList()
    }

    @ViewBuilder private func rowBackground(_ id: UUID) -> some View {
        #if os(macOS)
        if id == (chapter ?? chapters.first?.id) { RoundedRectangle(cornerRadius: 8).fill(Theme.elevated).padding(.horizontal, 6) } else { Color.clear }
        #else
        Color.clear
        #endif
    }

    private func select(_ id: UUID) {
        #if os(macOS)
        chapter = id
        #else
        app.path.append(.document(.chapter(book: bookID, id: id)))
        #endif
    }

    private func addChapter() { Task { if let id = await store.addChapter(to: bookID) { select(id) } } }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            Button("Add Chapter", systemImage: "plus", action: addChapter)
            Button("Read", systemImage: "book") { Task { await EditorModel.flushAll(); app.path.append(.reader(bookID, nil)) } }
            if isExportingPDF {
                ProgressView().controlSize(.small)
            } else {
                Menu("Export", systemImage: "square.and.arrow.up") {
                    Button("Markdown…") { exportBook(asPDF: false) }
                    Button("PDF…") { exportBook(asPDF: true) }
                }
                .disabled(chapters.isEmpty)
            }
        }
    }

    private func exportBook(asPDF: Bool) {
        Task {
            await EditorModel.flushAll()
            guard let book = store.books[bookID] else { return }
            let markdown = BookExporter.markdown(title: book.title, author: book.author, chapters: chapters.map(\.document))
            let name = BookExporter.fileName(book.title)
            isExportingPDF = asPDF
            defer { isExportingPDF = false }
            do {
                export = asPDF
                    ? ExportFile(name: name, type: .pdf, contents: .data(try await PDFExporter.export(markdown: markdown)))
                    : ExportFile(name: name, type: UTType(filenameExtension: "md") ?? .plainText, contents: .data(Data(markdown.utf8)))
            } catch {
                store.message = error.localizedDescription
            }
        }
    }
}

struct ExportFile: FileDocument {
    static let readableContentTypes: [UTType] = [.data]
    static let writableContentTypes: [UTType] = [.pdf, .zip, .plainText] + [UTType(filenameExtension: "md")].compactMap { $0 }

    enum Contents: Sendable { case data(Data), file(URL) }

    let name: String
    let type: UTType
    let contents: Contents

    init(name: String, type: UTType, contents: Contents) {
        (self.name, self.type, self.contents) = (name, type, contents)
    }

    init(configuration: ReadConfiguration) throws { throw CocoaError(.featureUnsupported) }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        switch contents {
        case .data(let data): FileWrapper(regularFileWithContents: data)
        case .file(let url): try FileWrapper(url: url)
        }
    }
}
