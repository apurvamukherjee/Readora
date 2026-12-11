# 0006. One file per entity; no shared library index files

- **Status:** Proposed
- **Date:** 2026-12-10

## Context

The [planned folder structure](../architecture/storage-and-sync.md#library-folder-structure) includes `Library/library.json` and `Library/collections.json`. Both devices write these files whenever any book is added, removed or recategorized. With iCloud Drive syncing whole files, two devices editing the library around the same time produce a conflict on the same file. That happens far more often than two devices editing the same note.

## Decision

- No shared index files. Build the library list by scanning `Books/*/manifest.json`.
- Store a book's collections, tags, status and favorite flag in its own manifest.
- One file per note, per journal day, per chapter, and per book's highlights.

## Consequences

- A conflict affects only one book or document, never the whole library.
- Launch needs a folder scan. Manifests are small, but on iOS a manifest not yet downloaded must be fetched before it can be read.
- Renaming a collection means updating every manifest that names it. Acceptable for a personal library. Alternatively, collections can use one file each, `Collections/<uuid>.json`, holding member book IDs.

## Docs to update if accepted

- [Storage and sync — folder structure](../architecture/storage-and-sync.md#library-folder-structure)
- [Library](../features/library.md)

## Alternatives considered

- **Keep `library.json` with conflict merging:** needs a merge algorithm for a file that is not essential, since its data can be derived from the manifests.
