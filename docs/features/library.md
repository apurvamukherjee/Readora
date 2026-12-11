# Library

**Module 1 — Home and Library.** The central place for all user content.

| | |
|---|---|
| Roadmap | [Phase 1](../product/roadmap.md#phase-1--library) |
| MVP | Must have: local library. Should have: collections. |
| Code | `Features/Library/` |

## Features

- Cover grid.
- List view.
- Recently opened.
- Recently added.
- Continue reading.
- Favorites.
- Custom collections.
- Tags.
- Reading status.
- Author and document metadata.
- Bulk import.
- Drag and drop.
- Duplicate detection.
- Custom covers.
- Sorting and filtering.

Initial import formats: PDF, Markdown, TXT.

## Reading status

| Status | Meaning |
|---|---|
| Unread | Added, never opened |
| Currently reading | Opened and in progress |
| Finished | Marked complete |
| Archived | Hidden from the main library |

## Smart collections

Collections defined by a rule rather than by hand. Examples:

- Recently added.
- All unread PDFs.
- Technical books.
- Books with highlights.
- Finished books.
- Books not opened recently.

> **Open proposal:** [ADR-0006](../decisions/0006-one-file-per-entity.md) would store a book's collections and tags in its own `manifest.json` rather than in a shared `collections.json`.

## Related

- [Storage and sync](../architecture/storage-and-sync.md): where books and metadata live on disk.
- [Reader](reader.md): what opens when a book is selected.
- [Inbox](inbox.md): items waiting to move into the library.
