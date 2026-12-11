# 0011. Notes, journal entries and chapters share one document type

- **Status:** Proposed
- **Date:** 2026-12-10

## Context

[Book Studio](../features/book-studio.md), [Journal](../features/journal.md) and [Notes](../features/notes.md) are specified as three modules. All three store a Markdown file with some metadata, edit it in a Markdown editor, autosave it and index it. Several planned features move content between them: a note becomes a chapter, notes merge into a book, a highlight becomes a note.

## Decision

One document type: a Markdown file with front matter (UUID, format version, title, tags, links, created and modified dates). One editor view. The three modules differ only in where the file lives and how it is listed:

| Module | File location | Listing |
|---|---|---|
| Notes | `Notes/<uuid>.md` | Pinned first, then most recent |
| Journal | `Journal/<year>/<yyyy-mm-dd>.md` | Calendar |
| Book chapter | `Books/<uuid>/chapters/<uuid>.md` | Order from the book's manifest |

## Consequences

- One editor, one model, one serializer and one set of tests instead of three.
- Turning a note into a chapter means moving the file and adding it to the book's chapter order.
- Module-specific features (writing streaks, chapter word goals) sit on top of the shared type.

## Docs to update if accepted

- [Book Studio](../features/book-studio.md), [Journal](../features/journal.md), [Notes](../features/notes.md)
- [Storage and sync — folder structure](../architecture/storage-and-sync.md#library-folder-structure)

## Alternatives considered

- **Three separate models (current spec):** duplicated editor, storage and test code, plus conversion logic between them.
