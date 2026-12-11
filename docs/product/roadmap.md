# Roadmap

The build order. Build incrementally; do not implement every feature at once.

## Recommended implementation order

iCloud Drive sync is the biggest technical uncertainty in the project, so it is validated in **Phase 0**, not only in Phase 4 ([ADR-0005](../decisions/0005-validate-sync-in-phase-0.md)). We must prove that a folder authorized separately on Mac and iPhone supports the sync experience we want before building the rest of the app around it.

### First five engineering milestones

1. Set up the native Xcode project with macOS and iOS targets.
2. Build a small iCloud Drive folder-access prototype on both devices. See [Sync prototype](../engineering/sync-prototype.md).
3. Implement a shared document model and local persistence.
4. Build the Readora dark glass design system and the Mac Library screen.
5. Implement PDF and Markdown reading, then bring the reader to iPhone.

We can develop and test with a free Apple Account, but the iCloud Drive folder workflow must be tested on real devices. We will not promise fully automatic background sync until the prototype proves it.

## Phases

### Phase 0 — Foundation

- Create the Xcode project.
- Create macOS and iOS targets.
- Configure shared code.
- Establish the architecture.
- **Build and run the iCloud Drive folder-access prototype on physical devices.**
- Implement design tokens.
- Build navigation foundations.
- Configure local persistence.
- Create the file storage abstraction.
- Establish automated testing.

**Deliverable:** a working native application on both platforms, and a written prototype result that confirms or changes the [storage and sync design](../architecture/storage-and-sync.md).

### Phase 1 — Library

- PDF import.
- Markdown import.
- TXT import.
- Library grid.
- Library list.
- Book metadata.
- Collections.
- Favorites.
- Reading status.
- Recently opened.

**Deliverable:** users can manage a personal digital library. → [Library](../features/library.md)

### Phase 2 — Reading experience

- PDFKit integration.
- Markdown renderer.
- Reader themes.
- Reading preferences.
- Bookmarks.
- Reading progress.
- Text search.
- Full-screen reading.

**Deliverable:** a polished reading experience on Mac and iPhone. → [Reader](../features/reader.md)

### Phase 3 — Writing workspace

- Create books.
- Create chapters.
- Markdown editor.
- Autosave.
- Chapter navigation.
- Daily journal.
- Quick notes.
- PDF and Markdown export.

**Deliverable:** Readora becomes a reading and writing workspace. → [Book Studio](../features/book-studio.md), [Journal](../features/journal.md), [Notes](../features/notes.md)

### Phase 4 — Synchronization

- User-selected iCloud Drive folder.
- Persistent authorization.
- File coordination.
- Local change tracking.
- Remote change detection.
- Conflict resolution.
- Offline operation.
- Sync status interface.
- Physical-device testing.

**Deliverable:** a reliable shared library between Mac and iPhone. → [Storage and sync](../architecture/storage-and-sync.md)

Validate this early enough that the storage architecture does not rest on assumptions about iCloud access.

### Phase 5 — Highlights and knowledge

- PDF annotations.
- Markdown annotations.
- Highlight categories.
- Notes attached to highlights.
- Knowledge collection.
- Cross-document search.
- Local search indexing.

**Deliverable:** users can build a searchable personal knowledge base. → [Highlights](../features/highlights.md), [Search](../architecture/search.md)

### Phase 6 — Readora Intelligence

- Provider settings.
- Keychain integration.
- Claude adapter.
- OpenAI adapter.
- Gemini adapter.
- Model selection.
- AI request routing.
- Streaming responses.
- Context extraction.
- Document summarization.
- AI chat.
- Usage tracking.

**Deliverable:** a functional BYOK AI assistant. → [Intelligence](../features/intelligence.md)

### Phase 7 — Advanced features

- Reading statistics.
- Flashcards.
- Spaced repetition.
- OCR.
- EPUB.
- Text-to-speech.
- Inbox enhancements.
- Advanced search.
- Widgets and Shortcuts.

**Deliverable:** a more complete reading ecosystem. → [Statistics](../features/statistics.md), [Inbox](../features/inbox.md)

### Phase 8 — Polish and beta

- Performance optimization.
- Accessibility.
- Error recovery.
- Sync testing.
- Data migration tests.
- UI refinements.
- Memory usage optimization.
- Battery usage testing.
- App packaging.
- Beta distribution.

**Deliverable:** a stable product ready for real-world testing.

## Related

- [Scope](scope.md): MVP tiers and definition of done.
- [Testing](../engineering/testing.md): what each phase must be tested against.
