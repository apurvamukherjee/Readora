#if os(macOS)
import SwiftUI

struct ReadoraCommands: Commands {
    let app: AppState

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Group {
                Button("New Note") { Task { await app.newNote() } }.keyboardShortcut("n")
                Button("New Book…") { app.isNamingBook = true }.keyboardShortcut("n", modifiers: [.command, .shift])
                Button("Add Files…") { app.isImporting = true }.keyboardShortcut("o")
                Divider()
                Button("Check for Changes") { Task { await app.store?.rescan() } }.keyboardShortcut("r")
            }
            .disabled(app.store == nil)
        }
        CommandMenu("Go") {
            Group {
                Button("Library") { app.section = .library(.all) }.keyboardShortcut("1")
                Button("Notes") { app.section = .notes }.keyboardShortcut("2")
                Button("Journal") { app.section = .journal }.keyboardShortcut("3")
                Button("Highlights") { app.section = .highlights }.keyboardShortcut("4")
            }
            .disabled(app.store == nil)
        }
    }
}

/// Holds quitting until the last keystrokes are on disk.
final class QuitDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard EditorModel.hasUnsavedChanges else { return .terminateNow }
        Task {
            await EditorModel.flushAll()
            sender.reply(toApplicationShouldTerminate: !EditorModel.hasUnsavedChanges || Self.confirmsLosingChanges())
        }
        return .terminateLater
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    @MainActor private static func confirmsLosingChanges() -> Bool {
        let alert = NSAlert()
        alert.messageText = "Some writing couldn’t be saved"
        alert.informativeText = "Readora couldn’t reach your library folder. If you quit now, your latest changes are lost."
        alert.addButton(withTitle: "Go Back")
        alert.addButton(withTitle: "Quit Anyway")
        return alert.runModal() == .alertSecondButtonReturn
    }
}
#endif
