import SwiftUI

struct WelcomeView: View {
    @Environment(AppState.self) private var app
    @State private var isPicking = false
    @State private var pickerError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("Readora").font(.system(size: 52, weight: .semibold, design: .serif))
            Text("Your books, notes and journal live as ordinary files in a folder you choose. "
                + "Pick a folder in iCloud Drive to share them between your Mac and iPhone.")
                .font(.title3)
                .foregroundStyle(Theme.secondaryText)
            if let error = pickerError ?? app.folderError {
                Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
            GlassEffectContainer(spacing: 12) {
                VStack(alignment: .leading, spacing: 12) {
                    Button { isPicking = true } label: { Label("Choose iCloud Drive Folder…", systemImage: "icloud").frame(minWidth: 260) }
                        .prominentGlass()
                    Button { Task { await app.useLocalFolder() } } label: { Label("Keep on This Device", systemImage: "internaldrive").frame(minWidth: 260) }
                        .buttonStyle(.glass)
                }
                .controlSize(.extraLarge)
            }
            Text("On your second device, choose the same folder.").font(.callout).foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: 480, alignment: .leading)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.obsidian.ignoresSafeArea())
        .fileImporter(isPresented: $isPicking, allowedContentTypes: [.folder]) { result in
            switch result {
            case .success(let url): Task { await app.chooseFolder(url) }
            case .failure(let error): pickerError = error.localizedDescription
            }
        }
    }
}
