# Architecture decision records

Each record captures one significant decision: its context, the choice, and its consequences.

## Statuses

| Status | Meaning |
|---|---|
| **Accepted** | In force. The spec reflects it. |
| **Proposed** | Under consideration. The spec does **not** reflect it yet. Docs it would change carry an "Open proposal" note. |
| **Rejected** | Considered and declined. Kept for the reasoning. |
| **Superseded** | Replaced by a later record, which it links to. |

## Process

1. Copy [template.md](template.md) to the next number: `NNNN-short-title.md`.
2. Add it to the index below.
3. When a proposal is accepted, update every affected doc in the same change and remove their "Open proposal" notes. When rejected, remove the notes and mark the record Rejected.
4. Never rewrite an accepted record's decision. Write a new record that supersedes it.

## Index

| # | Decision | Status |
|---|---|---|
| [0001](0001-native-swift-swiftui.md) | Native Swift and SwiftUI | Accepted |
| [0002](0002-user-selected-icloud-folder.md) | Sync through a user-selected iCloud Drive folder; no CloudKit or backend | Accepted |
| [0003](0003-byok-ai.md) | Bring-your-own-key AI | Accepted |
| [0004](0004-markdown-portable-format.md) | Markdown as the portable content format | Accepted |
| [0005](0005-validate-sync-in-phase-0.md) | Validate iCloud folder sync in Phase 0 | Accepted |
| [0006](0006-one-file-per-entity.md) | One file per entity; no shared library index files | Accepted |
| [0007](0007-per-device-progress-files.md) | Reading progress in per-device files | Accepted |
| [0008](0008-files-as-truth-sqlite-cache.md) | Files in memory for the MVP; one SQLite cache later, no SwiftData | Accepted |
| [0009](0009-single-multiplatform-target.md) | One multiplatform Xcode target | Accepted |
| [0010](0010-markdown-html-webview.md) | Render Markdown as HTML in WKWebView | Accepted |
| [0011](0011-unified-document-type.md) | Notes, journal entries and chapters share one document type | Accepted |
| [0012](0012-mvp-simplifications.md) | MVP simplifications: editor, inbox, AI, design system | Accepted |
| [0013](0013-minimal-sync-engine.md) | iCloud Drive handles transfer; minimal sync engine | Accepted |
