<h1>
  <img align="right" src="docs/media/logo.svg" width="132" alt="Readora logo, by Apurva">
  <br>Readora<br>
  <sub>Your personal world of reading.</sub>
  <br clear="right">
</h1>

A private library for Mac and iPhone. Read PDFs and Markdown, keep what you highlight, and write notes, a journal and your own books. Everything stays in plain files that you own.

[**Download for Mac**](https://github.com/apurvamukherjee/Readora/releases/latest) · [Build for iPhone](#build-from-source) · [Documentation](#documentation)

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/media/tour-still.webp">
  <img src="docs/media/tour.webp" width="100%" alt="Readora on Mac and iPhone: opening Walden from the library, highlighting a passage, changing the reading theme, then opening the journal">
</picture>

## One glass control, two jobs

<img align="right" src="docs/media/glass.webp" width="52%" alt="The page control turning into highlight colours when text is selected">

While you read, a single control floats over the page and turns pages. Select some text and it becomes the highlighter: five colours, a note, copy, or ask Claude.

It is Apple's own Liquid Glass, used only for controls that float. Pages, notes and lists stay solid, so text is easy to read.

PDFs are never modified. Highlights are saved beside them.

<br clear="right">

## Look around

| Library | PDF reader |
|---|---|
| <img src="docs/media/library.webp" alt="Mac library with book covers and a Continue Reading panel"> | <img src="docs/media/pdf-reader.webp" alt="Moby-Dick open in the dark theme with highlights listed at the side"> |
| **Journal** | **Book Studio** |
| <img src="docs/media/journal.webp" alt="Journal entry beside a month calendar"> | <img src="docs/media/book-studio.webp" alt="Writing a book, with its chapters listed on the left"> |

<p align="center">
  <img src="docs/media/iphone-sepia.webp" width="23%" alt="Reading Walden on iPhone in the sepia theme">
  <img src="docs/media/iphone-highlights.webp" width="23%" alt="All highlights on iPhone, coloured by category">
  <img src="docs/media/iphone-ai.webp" width="23%" alt="The Explain screen, stating how many characters will be sent to Anthropic">
  <img src="docs/media/iphone-note.webp" width="23%" alt="A note on iPhone">
</p>

## Your files stay yours

<img src="docs/media/files.svg" width="100%" alt="Files move both ways between your Mac, a Readora folder in your iCloud Drive, and your iPhone">

- **No account and no server.** Your library is a folder you choose: Markdown, JSON and your original files.
- **Edits aren't overwritten.** If the same text changes in two places, both versions are kept and you choose.
- **AI is optional.** Summaries and explanations use your own Claude API key, kept in the Keychain. You can see exactly what will be sent before you send it.

> [!NOTE]
> iCloud sync has not been tested between real devices yet, and the Claude features have not been tested against the live API. Keep backups of anything important (Settings → Export a Backup).

## Install on Mac

Needs macOS 26 or later.

1. Download the DMG from the [latest release](https://github.com/apurvamukherjee/Readora/releases/latest), open it, and drag Readora to Applications.
2. Open Readora. macOS blocks it the first time, because the app is not notarized by Apple.
3. Go to **System Settings → Privacy & Security** and choose **Open Anyway**.

## Build from source

Needs Xcode 27 and [XcodeGen](https://github.com/yonaskolb/XcodeGen). This is also how to install on an iPhone with iOS 26 or later.

```sh
git clone https://github.com/apurvamukherjee/Readora.git
cd Readora
xcodegen generate
open Readora.xcodeproj
```

Pick your Personal Team under Signing & Capabilities, then run the `Readora` scheme on My Mac or your iPhone.

Built with Swift 6, SwiftUI, PDFKit and [swift-markdown](https://github.com/swiftlang/swift-markdown).

## Documentation

The [`docs`](docs) folder is the full specification: what Readora is, how it works, and why each decision was made.

<details>
<summary><b>All documents</b></summary>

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

### How these docs work

- This folder is the master specification. Code follows the docs. If they disagree, fix one of them in the same change.
- Product docs say *what* and *why*. Architecture docs say *how*. Each feature doc covers one module.
- A change to an architectural decision gets a new record in [docs/decisions](docs/decisions/README.md). A record marked **Proposed** does not change the spec until it is accepted. When it is, update the affected docs in the same change.
- Keep each file to one subject. Link to other docs instead of copying from them.

</details>

---

<sub>The sample books in these screenshots are public-domain works, with covers drawn for this page.</sub>
