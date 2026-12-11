# Highlights

**Module 3 — Highlights and annotation studio.** Users build a personal knowledge collection from their reading.

| | |
|---|---|
| Roadmap | [Phase 5](../product/roadmap.md#phase-5--highlights-and-knowledge) |
| MVP | Should have: highlights. |
| Code | `Features/Highlights/` |

## Selection toolbar

When text is selected in the [reader](reader.md):

- Highlight.
- Underline.
- Add note.
- Copy.
- Define word.
- Search selection.
- Ask AI.
- Create flashcard.

## Highlight categories

| Category | Colour |
|---|---|
| Important | Yellow |
| Idea | Blue |
| Question | Purple |
| Action item | Green |
| Reference | Orange |

## Knowledge collection

A dedicated section containing:

- All highlights.
- Personal annotations.
- Quotes.
- Related books.
- Linked notes.
- AI-generated explanations.

Users can search their saved knowledge separately from the original documents. Example query:

> "Show everything I highlighted about distributed systems."

**Every highlight links back to its original document and location.**

Highlights are stored outside the original PDF so it is never modified destructively (see the `Highlights/` folder in [Storage and sync](../architecture/storage-and-sync.md#library-folder-structure)).

## Related

- [Search](../architecture/search.md): highlights and annotations are indexed.
- [Notes](notes.md): highlights can be converted into notes.
- [Statistics — retention](statistics.md#retention-features): resurfacing highlights, flashcards.
