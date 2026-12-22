# Readora

**Your personal world of reading.**

Readora is a native macOS and iOS app for reading, writing, journaling and note-taking. It keeps the user's files local and in the user's control, syncs them through iCloud Drive, and connects to AI providers with the user's own API keys.

| | |
|---|---|
| Status | MVP built. iCloud sync is unverified until the [device test](docs/engineering/sync-prototype.md) is run. |
| Spec version | 1.0, December 2026 |
| Platforms | macOS 26+ (primary), iPhone on iOS 26+ (companion), iPad (planned) |
| Stack | Swift, SwiftUI, PDFKit, iCloud Drive files |
| Price | Free during development, testing and beta |

## Build and run

Needs Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
xcodegen generate
open Readora.xcodeproj
```

Pick your Personal Team under Signing & Capabilities, then run the `Readora` scheme on My Mac or your iPhone.

## Documentation map

### Product

| Document | Covers |
|---|---|
| [Vision and principles](docs/product/vision.md) | What Readora is, who it is for, the rules every decision follows |
| [Platforms](docs/product/platforms.md) | What the Mac and iPhone apps each do; native Apple integrations |
| [Scope](docs/product/scope.md) | MVP tiers, non-goals, definition of done |
| [Roadmap](docs/product/roadmap.md) | Build order, phases 0–8 and their deliverables |
| [Distribution](docs/product/distribution.md) | Free-during-beta policy, development installation |

### Design

| Document | Covers |
|---|---|
| [Readora Glass design system](docs/design/design-system.md) | Colour tokens, typography, materials, design rules |

### Architecture

| Document | Covers |
|---|---|
| [Overview](docs/architecture/overview.md) | Technology stack, project structure, architectural rules |
| [Storage and sync](docs/architecture/storage-and-sync.md) | File-based library, iCloud Drive folder, sync engine, conflicts |
| [Search](docs/architecture/search.md) | Local full-text index |
| [Security and privacy](docs/architecture/security-privacy.md) | Data ownership, API keys, backup and recovery |

### Features

| Document | Module | Roadmap phase |
|---|---|---|
| [Library](docs/features/library.md) | Home and library | 1 |
| [Reader](docs/features/reader.md) | PDF and Markdown reading | 2 |
| [Highlights](docs/features/highlights.md) | Highlights and annotation studio | 5 |
| [Book Studio](docs/features/book-studio.md) | Writing personal books | 3 |
| [Journal](docs/features/journal.md) | Daily journal | 3 |
| [Notes](docs/features/notes.md) | Quick notes | 3 |
| [Inbox](docs/features/inbox.md) | Read-later inbox | 7 |
| [Intelligence](docs/features/intelligence.md) | Bring-your-own-key AI | 6 |
| [Statistics](docs/features/statistics.md) | Reading statistics and retention | 7 |

### Engineering

| Document | Covers |
|---|---|
| [Sync prototype](docs/engineering/sync-prototype.md) | The Phase 0 iCloud Drive experiment and its pass/fail criteria |
| [Testing](docs/engineering/testing.md) | Test strategy per subsystem |

### Decisions

[Architecture decision records](docs/decisions/README.md): every significant decision, accepted or proposed, with its reasoning.

## How these docs work

- This folder is the master specification. Code follows the docs. If they disagree, fix one of them in the same change.
- Product docs say *what* and *why*. Architecture docs say *how*. Each feature doc covers one module.
- A change to an architectural decision gets a new record in [docs/decisions](docs/decisions/README.md). A record marked **Proposed** does not change the spec until it is accepted. When it is, update the affected docs in the same change.
- Keep each file to one subject. Link to other docs instead of copying from them.
