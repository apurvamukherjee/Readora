# Vision and principles

What Readora is, and the principles every product, design and architecture decision must follow.

## Product vision

Readora is a personal digital library, reading workspace and writing environment.

It brings books, documents, personal writing, journals, notes, highlights and AI-powered knowledge management into one beautifully designed application.

Readora should not feel like another PDF reader or a generic productivity dashboard. It should feel like a personal space where users can:

- Collect and organize their books.
- Read without distractions.
- Create their own books and documents.
- Write daily journal entries.
- Capture and organize ideas.
- Highlight and remember important information.
- Use their preferred AI providers to understand and explore their library.
- Continue their work across Mac and iPhone.

### Core philosophy

**Read → Understand → Remember → Create**

Every feature should contribute to this connected experience.

### Positioning

Your personal world of reading.

## Product principles

1. **Native first.** Build with Apple's native development frameworks.
2. **Local first.** Core reading and writing must work without an internet connection.
3. **User ownership.** Users keep control of their documents and can export their data.
4. **No unnecessary accounts.** No Readora account for the initial Apple-only experience.
5. **BYOK AI.** Users provide their own AI provider API keys.
6. **Privacy first.** Never send document contents to external AI providers without user action.
7. **Cross-device continuity.** Reading progress, notes and documents move between Mac and iPhone.
8. **Premium simplicity.** Feature-rich internally, intuitive and uncluttered externally.
9. **No premature monetization.** No subscriptions, payment systems or artificial feature restrictions during development and beta.

## Final product direction

Readora is a native Apple reading and writing ecosystem built around user-owned documents, local-first functionality and personal AI.

Its foundation:

- Swift and SwiftUI.
- macOS and iOS.
- Dark-first, Apple-inspired glass design.
- Local persistence.
- User-authorized iCloud Drive synchronization.
- PDF and Markdown reading.
- Personal book creation.
- Journaling and quick notes.
- Searchable highlights and knowledge.
- BYOK AI integrations.
- Privacy and portability.

The priority is not the largest possible feature set. It is a reliable, beautiful and genuinely useful application that users enjoy opening every day.

## Related

- [Scope](scope.md): what ships first, and what is deliberately left out.
- [Decisions](../decisions/README.md): [ADR-0001](../decisions/0001-native-swift-swiftui.md) (native), [ADR-0003](../decisions/0003-byok-ai.md) (BYOK).
