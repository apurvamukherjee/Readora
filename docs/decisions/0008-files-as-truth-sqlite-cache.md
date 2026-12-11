# 0008. Files in memory for the MVP; one SQLite cache later, no SwiftData

- **Status:** Proposed
- **Date:** 2026-12-10

## Context

The spec has three stores: the files (source of truth), SwiftData (local database and index, rebuildable from the files), and SQLite FTS5 (search index, also rebuildable). Two rebuildable caches of the same files means two schemas to migrate and two sync paths from files to database, and two places where a cache can drift from the files. SwiftData has no full-text search, so it cannot replace FTS5.

## Decision

- **MVP:** files are the source of truth. On launch, scan the library folder and hold the model in memory. A personal library of hundreds of items is small.
- **When search arrives (Phase 5):** add one SQLite database containing metadata tables and FTS5 tables. It is a disposable cache, deleted and rebuilt from the files whenever it looks wrong.
- No SwiftData.

## Consequences

- One cache, one schema, one rebuild path.
- No database at all until it is needed.
- Launch time grows with library size. Measure it, and add the SQLite cache earlier if scanning becomes slow.
- Apple's system SQLite is expected to include FTS5. **Verify on both platforms before relying on it.**
- Using SQLite directly means writing SQL, or adding a wrapper such as GRDB. Adding GRDB needs its bundle cost stated and the alternative of writing the SQL directly considered.

## Docs to update if accepted

- [Architecture overview — stack](../architecture/overview.md#technology-stack)
- [Storage and sync — local persistence](../architecture/storage-and-sync.md#local-persistence)
- [Search](../architecture/search.md)

## Alternatives considered

- **SwiftData plus FTS5 (current spec):** two caches.
- **SwiftData only:** no full-text search.
