# Architecture overview

The technology stack, the project layout, and the rules the code must follow.

## Technology stack

| Area | Technology |
|---|---|
| Language | Swift |
| UI framework | SwiftUI |
| Native integration | AppKit / UIKit |
| Application architecture | MVVM + Services |
| Local persistence | SwiftData |
| PDF rendering | PDFKit |
| Markdown parsing | swift-markdown |
| Text editing | TextKit 2 / NSTextView integration |
| File management | FileManager |
| File synchronization | User-authorized iCloud Drive folders |
| File coordination | NSFileCoordinator |
| Search | SQLite FTS5 |
| API key storage | Keychain Services |
| AI integration | Native Swift networking |
| OCR | Vision |
| Text-to-speech | AVFoundation |
| Automated testing | XCTest |
| Development | Xcode |
| Source control | Git + GitHub |

> **Open proposals:**
> - [ADR-0008](../decisions/0008-files-as-truth-sqlite-cache.md): no SwiftData in the MVP. Files are the source of truth, held in memory; one SQLite database (FTS5) is added as a rebuildable cache when search arrives.
> - [ADR-0010](../decisions/0010-markdown-html-webview.md): render Markdown as HTML in `WKWebView`.
> - [ADR-0012](../decisions/0012-mvp-simplifications.md): a plain `TextEditor` before TextKit 2.

### Cloud services we are not using

We are deliberately **not** using CloudKit, Supabase or Firebase.

Sync starts with files stored in a user-selected iCloud Drive folder, which the user authorizes separately on Mac and on iPhone. This avoids needing a CloudKit container or a paid Apple Developer membership for the initial sync design. It does mean file access, sync, conflict detection and background availability must be implemented carefully. See [ADR-0002](../decisions/0002-user-selected-icloud-folder.md) and [Storage and sync](storage-and-sync.md).

## Project structure

One Xcode project with separate macOS and iOS targets. Shared business logic lives in a common module. Platform-specific navigation and UI stay separate.

> **Open proposal:** [ADR-0009](../decisions/0009-single-multiplatform-target.md) would use one multiplatform target instead of two.

```
Readora/
│
├── App/
│   ├── ReadoraApp.swift
│   ├── AppState.swift
│   └── AppConfiguration.swift
│
├── Shared/
│   ├── Models/
│   ├── Database/
│   ├── Storage/
│   ├── Sync/
│   ├── Services/
│   ├── AI/
│   ├── Search/
│   ├── Utilities/
│   └── DesignSystem/
│
├── Features/
│   ├── Library/
│   ├── Reader/
│   ├── BookEditor/
│   ├── Journal/
│   ├── Notes/
│   ├── Highlights/
│   ├── Inbox/
│   ├── Intelligence/
│   ├── Statistics/
│   └── Settings/
│
├── Platforms/
│   ├── macOS/
│   │   ├── Navigation/
│   │   ├── Windows/
│   │   ├── Components/
│   │   └── Commands/
│   │
│   └── iOS/
│       ├── Navigation/
│       ├── Screens/
│       └── Components/
│
├── Resources/
│
└── Tests/
    ├── UnitTests/
    ├── IntegrationTests/
    └── SyncTests/
```

Each `Features/<Module>/` folder corresponds to a doc in [docs/features](../features/).

## Architectural rules

- Keep views separate from business logic.
- Avoid huge SwiftUI view files.
- Use reusable design-system components.
- Keep document rendering separate from document parsing.
- Keep AI providers independent of individual features.
- Keep file sync separate from local persistence.
- UI components must not write files directly.
- Use dependency injection for major services.
- Write testable, modular code.

## Related

- [Storage and sync](storage-and-sync.md)
- [Search](search.md)
- [Security and privacy](security-privacy.md)
- [Design system](../design/design-system.md)
