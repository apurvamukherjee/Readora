import PDFKit
import SwiftUI

struct ReaderPanel: View {
    enum Tab: String, CaseIterable {
        case contents, bookmarks, highlights, search

        var symbol: String {
            switch self {
            case .contents: "list.bullet"
            case .bookmarks: "bookmark"
            case .highlights: "highlighter"
            case .search: "magnifyingglass"
            }
        }
    }

    let bookID: UUID
    let engine: any ReaderEngine
    @Binding var tab: Tab
    let edit: (Highlight) -> Void

    @Environment(LibraryStore.self) private var store
    @State private var query = ""

    private var annotations: Annotations { store.annotations[bookID] ?? Annotations() }
    private var tabs: [Tab] { engine is PDFEngine ? Tab.allCases : [.contents, .bookmarks, .highlights] }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Section", selection: $tab) {
                ForEach(tabs, id: \.self) { Label($0.rawValue.capitalized, systemImage: $0.symbol).labelStyle(.iconOnly).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding()
            switch tab {
            case .contents: contents
            case .bookmarks: bookmarks
            case .highlights: highlights
            case .search: search
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    @ViewBuilder private var contents: some View {
        if engine.contents.isEmpty {
            ContentUnavailableView("No table of contents", systemImage: "list.bullet", description: Text("This document doesn’t include one."))
        } else {
            List(engine.contents) { item in
                Button { engine.go(to: item.position) } label: {
                    HStack {
                        Text(item.title).lineLimit(2).font(item.level == 1 ? .body.weight(.semibold) : .body)
                        Spacer()
                        if let page = item.position.page { Text("\(page + 1)").foregroundStyle(.secondary).monospacedDigit() }
                    }
                    .padding(.leading, CGFloat(item.level - 1) * 14)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            .clearList()
        }
    }

    @ViewBuilder private var bookmarks: some View {
        if annotations.bookmarks.isEmpty {
            ContentUnavailableView("No bookmarks", systemImage: "bookmark", description: Text("Use the bookmark button to save your place."))
        } else {
            List(annotations.bookmarks.sorted { $0.position.fraction < $1.position.fraction }) { mark in
                Button { engine.go(to: mark.position) } label: {
                    LabeledContent(mark.label) { Text(mark.created, format: .dateTime.day().month()) }.contentShape(.rect)
                }
                .buttonStyle(.plain)
                .deletable { remove(bookmark: mark.id) }
            }
            .clearList()
        }
    }

    @ViewBuilder private var highlights: some View {
        if annotations.highlights.isEmpty {
            ContentUnavailableView("No highlights", systemImage: "highlighter", description: Text("Select text, then choose a colour."))
        } else {
            List(annotations.highlights.sorted { $0.created > $1.created }) { highlight in
                Button { engine.go(to: highlight) } label: { HighlightRow(highlight: highlight, source: nil) }
                    .buttonStyle(.plain)
                    .contextMenu { Button("Edit…", systemImage: "pencil") { edit(highlight) } }
            }
            .clearList()
        }
    }

    @ViewBuilder private var search: some View {
        if let engine = engine as? PDFEngine {
            TextField("Find in this PDF", text: $query)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal)
                .onSubmit { engine.search(query) }
            if engine.results.isEmpty {
                ContentUnavailableView("Find text", systemImage: "magnifyingglass", description: Text("Type a word or phrase, then press Return."))
            } else {
                List(Array(engine.results.enumerated()), id: \.offset) { _, result in
                    Button { engine.show(result: result) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Self.context(result)).lineLimit(2)
                            Text("Page \(result.pages.first?.label ?? "")").font(.caption).foregroundStyle(.secondary)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
                .clearList()
            }
        }
    }

    private static func context(_ result: PDFSelection) -> String {
        guard let wider = result.copy() as? PDFSelection else { return result.string ?? "" }
        wider.extendForLineBoundaries()
        return wider.string ?? ""
    }

    private func remove(bookmark id: UUID) {
        Task { await store.updateAnnotations(bookID) { $0.bookmarks.removeAll { $0.id == id } } }
    }
}
