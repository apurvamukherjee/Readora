# Scope

What the first release contains, what it deliberately excludes, and how we know the first milestone is done.

## MVP scope

The first usable version is intentionally smaller than the complete vision. **The first release prioritizes reliability over feature count.**

### Must have

- Native Mac and iPhone applications.
- Dark-first design system.
- PDF import and reading.
- Markdown import and reading.
- Local library.
- Reading progress.
- Bookmarks.
- Quick notes.
- Basic journal.
- Basic book creation.
- User-selected iCloud Drive library.
- Reliable local persistence.

### Should have

- Highlights.
- Collections.
- Markdown editor.
- Cross-device synchronization.
- AI provider configuration.
- Book summaries.
- Export and backup.

### Later

- EPUB.
- OCR.
- Advanced RAG.
- Flashcards.
- Spaced repetition.
- Widgets.
- Semantic search.
- Advanced reading analytics.

> **Open proposal:** [ADR-0012](../decisions/0012-mvp-simplifications.md) would cut the MVP further: plain editor, no Inbox module, one AI provider, tokens-only design system.

## Non-goals for the initial release

Avoid these until the core product works reliably:

- A custom cloud backend.
- A Readora account system.
- Payments.
- A web application.
- Android and Windows support.
- A social reading network.
- Complex collaborative editing.
- Sending entire libraries to AI providers.
- An overly complicated plugin ecosystem.

## Definition of done — first major milestone

1. The same project runs natively on Mac and iPhone.
2. Users can import and read PDF and Markdown documents.
3. Users can create their own books, notes and journal entries.
4. All core features work offline.
5. Users can authorize their iCloud Drive Readora folder on both devices.
6. Changes can synchronize without silently losing user data.
7. Reading progress and annotations remain associated with the correct documents.
8. AI providers can be configured securely using BYOK.
9. The interface feels polished and native on both platforms.
10. Users can export and back up their library.

## Related

- [Roadmap](roadmap.md): the order in which this scope gets built.
- [Distribution](distribution.md): pricing and installation during beta.
