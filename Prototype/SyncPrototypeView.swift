#if DEBUG
import SwiftUI
import UniformTypeIdentifiers

// shortcut: throwaway Phase 0 sync prototype (docs/engineering/sync-prototype.md), delete once results are recorded.
struct FileRow: Identifiable {
    let url: URL
    let status: String
    var id: URL { url }
}

@MainActor @Observable
final class SyncPrototype {
    private static let bookmarkKey = "syncPrototype.folderBookmark"
    var folder: URL?
    var files: [FileRow] = []
    var log: [String] = []
    var preview = ""

    func record(_ message: String) {
        log.insert("\(Date().formatted(.iso8601.time(includingFractionalSeconds: true))) \(message)", at: 0)
    }

    func restore() {
        guard let data = UserDefaults.standard.data(forKey: Self.bookmarkKey) else { return }
        do {
            var stale = false
            let url = try URL(resolvingBookmarkData: data, options: Self.resolveOptions, bookmarkDataIsStale: &stale)
            record("bookmark restored\(stale ? " (stale, re-saving)" : "")")
            adopt(url)
        } catch {
            record("bookmark restore FAILED: \(error.localizedDescription)")
        }
    }

    func adopt(_ url: URL) {
        folder?.stopAccessingSecurityScopedResource()
        guard url.startAccessingSecurityScopedResource() else { return record("access DENIED: \(url.path)") }
        folder = url
        do {
            let data = try url.bookmarkData(options: Self.createOptions, includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(data, forKey: Self.bookmarkKey)
            record("folder: \(url.lastPathComponent)")
        } catch {
            record("bookmark save FAILED: \(error.localizedDescription)")
        }
        rescan(reason: "adopt")
    }

    func rescan(reason: String) {
        guard let folder else { return }
        let keys: [URLResourceKey] = [.ubiquitousItemDownloadingStatusKey, .isUbiquitousItemKey]
        do {
            let urls = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: keys)
            files = urls.sorted { $0.lastPathComponent < $1.lastPathComponent }.map { url in
                let values = try? url.resourceValues(forKeys: Set(keys))
                let status = values?.isUbiquitousItem == true
                    ? values?.ubiquitousItemDownloadingStatus?.rawValue ?? "unknown"
                    : "local"
                return FileRow(url: url, status: status)
            }
            record("rescan (\(reason)): \(files.count) files")
        } catch {
            record("rescan FAILED: \(error.localizedDescription)")
        }
    }

    func writeTimestamped() {
        guard let folder else { return }
        #if os(macOS)
        let device = "mac"
        #else
        let device = "iphone"
        #endif
        let stamp = Date().formatted(.iso8601)
        let url = folder.appending(path: "proto-\(device)-\(stamp.replacingOccurrences(of: ":", with: "-")).md")
        do {
            try CoordinatedFiles.write(Data("written \(stamp) on \(device)\n".utf8), to: url)
            record("wrote \(url.lastPathComponent)")
        } catch {
            record("write FAILED: \(error.localizedDescription)")
        }
        rescan(reason: "write")
    }

    func read(_ url: URL) {
        let start = Date()
        do {
            let data = try CoordinatedFiles.read(url)
            preview = String(decoding: data.prefix(2_000), as: UTF8.self)
            record("read \(url.lastPathComponent): \(data.count) bytes in \(Int(Date().timeIntervalSince(start) * 1000)) ms")
        } catch {
            record("read FAILED \(url.lastPathComponent): \(error.localizedDescription)")
        }
        rescan(reason: "read")
    }

    #if os(macOS)
    private static let createOptions: URL.BookmarkCreationOptions = .withSecurityScope
    private static let resolveOptions: URL.BookmarkResolutionOptions = .withSecurityScope
    #else
    private static let createOptions: URL.BookmarkCreationOptions = []
    private static let resolveOptions: URL.BookmarkResolutionOptions = []
    #endif
}

struct SyncPrototypeView: View {
    @State private var model = SyncPrototype()
    @State private var picking = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                Section(model.folder?.lastPathComponent ?? "No folder") {
                    Button("Pick folder") { picking = true }
                    Button("Write timestamped file") { model.writeTimestamped() }.disabled(model.folder == nil)
                    Button("Rescan") { model.rescan(reason: "manual") }.disabled(model.folder == nil)
                }
                Section("Files") {
                    ForEach(model.files) { file in
                        Button { model.read(file.url) } label: {
                            LabeledContent(file.url.lastPathComponent, value: file.status)
                        }
                    }
                }
                if !model.preview.isEmpty {
                    Section("Last read") { Text(model.preview).font(.caption.monospaced()) }
                }
                Section("Log") {
                    ForEach(Array(model.log.enumerated()), id: \.offset) { Text($0.element).font(.caption.monospaced()) }
                }
            }
            .navigationTitle("Sync prototype")
            .refreshable { model.rescan(reason: "pull") }
        }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.folder]) { result in
            switch result {
            case .success(let url): model.adopt(url)
            case .failure(let error): model.record("picker FAILED: \(error.localizedDescription)")
            }
        }
        .task { model.restore() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.rescan(reason: "foreground") }
        }
    }
}
#endif
