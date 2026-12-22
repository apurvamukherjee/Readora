import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    var body: some View {
        #if os(macOS)
        TabView {
            Tab("Library", systemImage: "folder") { Form { LibrarySettings() }.formStyle(.grouped) }
            Tab("AI", systemImage: "sparkles") { Form { AISettings() }.formStyle(.grouped) }
        }
        .frame(width: 560, height: 520)
        #else
        Form { LibrarySettings(); AISettings() }
            .navigationTitle("Settings")
            .inlineTitle()
        #endif
    }
}

private struct LibrarySettings: View {
    private enum Picking { case library, backup }

    @Environment(AppState.self) private var app
    @Environment(LibraryStore.self) private var store
    @State private var picking = Picking.library
    @State private var isPicking = false
    @State private var backup: ExportFile?
    @State private var isBackingUp = false
    @State private var conflict: SyncConflict?

    var body: some View {
        @Bindable var store = store
        Section {
            LabeledContent("Folder", value: app.usesLocalFolder ? "On this device only" : store.disk.root.lastPathComponent)
            if let date = store.lastScan { LabeledContent("Last checked") { Text(date, format: .dateTime.hour().minute().second()) } }
            if store.pendingDownloads > 0 { Label("\(store.pendingDownloads) files are downloading from iCloud", systemImage: "icloud.and.arrow.down") }
            Button("Check for Changes") { Task { await store.rescan() } }
            Button("Change Folder…") { pick(.library) }
        } header: {
            Text("Library")
        } footer: {
            Text("Choose the same iCloud Drive folder on your Mac and iPhone to share a library. "
                + "iCloud decides when files transfer, so changes can take a moment to appear. Changing folders doesn’t move your books.")
        }
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.folder]) { result in
            switch result {
            case .success(let url): Task { if picking == .library { await app.chooseFolder(url) } else { await store.restore(from: url) } }
            case .failure(let error): store.message = error.localizedDescription
            }
        }
        .alert("Readora", isPresented: Binding { store.message != nil } set: { if !$0 { store.message = nil } }, presenting: store.message) { _ in
        } message: { Text($0) }

        if !store.conflicts.isEmpty {
            Section("Edited in two places") {
                ForEach(store.conflicts) { item in
                    LabeledContent(name(item)) { Button("Compare…") { conflict = item } }
                }
            }
            .sheet(item: $conflict) { ConflictView(conflict: $0) }
        }
        if !store.problems.isEmpty {
            Section("Files that need attention") {
                ForEach(store.problems) { problem in
                    VStack(alignment: .leading) {
                        Text(problem.path).font(.callout.monospaced()).textSelection(.enabled)
                        Text(problem.message).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        Section {
            Button(isBackingUp ? "Preparing…" : "Export a Backup…", action: makeBackup).disabled(isBackingUp)
            Button("Restore from a Backup…") { pick(.backup) }
        } header: {
            Text("Backup")
        } footer: {
            Text("Syncing isn’t a backup: a deletion on one device reaches the other. "
                + "To restore, unzip a backup and choose its folder. Restoring only adds missing files.")
        }
        .fileExporter(
            isPresented: Binding { backup != nil } set: { if !$0 { backup = nil } },
            document: backup, contentType: .zip, defaultFilename: backup?.name
        ) { result in
            if case .failure(let error) = result { store.message = error.localizedDescription }
        }
        #if DEBUG
        Section("Development") { SyncTestButton() }
        #endif
    }

    private func name(_ conflict: SyncConflict) -> String {
        if let document = try? TextDocument(serialized: Data(conflict.currentText.utf8)), conflict.canCombine { return document.displayTitle }
        return conflict.original.lastPathComponent == "manifest.json" ? "Book details" : "Highlights and bookmarks"
    }

    // One importer for both uses: SwiftUI only honours a single fileImporter per view.
    private func pick(_ use: Picking) {
        picking = use
        isPicking = true
    }

    private func makeBackup() {
        isBackingUp = true
        Task {
            defer { isBackingUp = false }
            await EditorModel.flushAll()
            guard let zip = await store.makeBackup() else { return }
            backup = ExportFile(name: "Readora Backup \(JournalDay(.now).name)", type: .zip, contents: .file(zip))
        }
    }
}

#if DEBUG
private struct SyncTestButton: View {
    @State private var isShowing = false
    var body: some View {
        Button("iCloud Sync Test…") { isShowing = true }
            .sheet(isPresented: $isShowing) { SyncPrototypeView().sheetSize(width: 480, height: 560) }
    }
}
#endif

struct ConflictView: View {
    let conflict: SyncConflict
    @Environment(LibraryStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 16) { versions }.frame(minWidth: 560)
                    VStack(spacing: 16) { versions }
                }
                if conflict.canCombine { Button("Keep Both in One Document") { resolve(.combine) }.prominentGlass() }
            }
            .padding(20)
            .navigationTitle("Choose a version")
            .inlineTitle()
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Decide Later") { dismiss() } } }
        }
        .sheetSize(width: 560, height: 440)
    }

    @ViewBuilder private var versions: some View {
        version("Current version", conflict.currentText, .keepCurrent)
        version("Other version", conflict.otherText, .keepOther)
    }

    private func version(_ title: String, _ text: String, _ choice: SyncConflict.Choice) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            ScrollView { Text(readable(text)).font(.callout).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading) }
                .padding(12)
                .background(Theme.surface, in: .rect(cornerRadius: Theme.radius))
            Button("Keep Only This") { resolve(choice) }.buttonStyle(.glass)
        }
    }

    private func readable(_ text: String) -> String {
        guard conflict.canCombine, let document = try? TextDocument(serialized: Data(text.utf8)) else { return text }
        return document.body
    }

    private func resolve(_ choice: SyncConflict.Choice) {
        Task {
            await store.resolve(conflict, choice)
            dismiss()
        }
    }
}

private struct AISettings: View {
    @AppStorage("ai.enabled") private var isEnabled = true
    @AppStorage("ai.model") private var model = ClaudeProvider.defaultModel.id
    @State private var key = ""
    @State private var hasKey = false
    @State private var models = [ClaudeProvider.defaultModel]
    @State private var status: String?
    @State private var isTesting = false

    var body: some View {
        Section {
            Toggle("Use AI features", isOn: $isEnabled)
            if isEnabled {
                if hasKey {
                    LabeledContent("Claude API key", value: "Saved in Keychain")
                    Picker("Model", selection: $model) {
                        ForEach(models.contains { $0.id == model } ? models : models + [AIModel(id: model, name: model)]) { Text($0.name).tag($0.id) }
                    }
                    Button(isTesting ? "Testing…" : "Test Connection") { Task { await test() } }.disabled(isTesting)
                    Button("Remove Key", role: .destructive, action: remove)
                } else {
                    SecureField("Claude API key", text: $key, prompt: Text("sk-ant-…")).onSubmit(save)
                    Button("Save Key", action: save).disabled(key.allSatisfy(\.isWhitespace))
                }
                if let status { Text(status).font(.callout).foregroundStyle(.secondary) }
            }
        } header: {
            Text("AI")
        } footer: {
            Text("You need an Anthropic API account with billing. A Claude Pro or Max subscription doesn’t include API access. "
                + "Readora sends text only when you press Send, straight to Anthropic, and shows you exactly what will be sent.")
        }
        .onAppear(perform: loadKey)
    }

    private func loadKey() { attempt { hasKey = try APIKeychain.read("anthropic") != nil } }

    private func save() {
        attempt {
            try APIKeychain.save(key.trimmingCharacters(in: .whitespacesAndNewlines), for: "anthropic")
            key = ""
            hasKey = true
            Task { await test() }
        }
    }

    private func remove() {
        attempt {
            try APIKeychain.delete("anthropic")
            hasKey = false
            status = nil
        }
    }

    private func attempt(_ work: () throws -> Void) {
        do { try work() } catch { status = error.localizedDescription }
    }

    private func test() async {
        isTesting = true
        defer { isTesting = false }
        do {
            guard let key = try APIKeychain.read("anthropic") else { throw AIError.noKey }
            models = try await ClaudeProvider(key: key).models()
            status = "Connected. \(models.count) models available."
        } catch {
            status = error.localizedDescription
        }
    }
}
