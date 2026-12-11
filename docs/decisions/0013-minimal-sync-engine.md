# 0013. iCloud Drive handles transfer; minimal sync engine

- **Status:** Proposed, depends on [sync prototype](../engineering/sync-prototype.md) test 5
- **Date:** 2026-12-10

## Context

The [planned sync engine](../architecture/storage-and-sync.md#sync-engine) tracks pending uploads and downloads, revision numbers, device IDs and checksums. But iCloud Drive already moves the files: Readora writes to the folder and the system uploads, downloads and retries. Rebuilding that tracking duplicates the system and can disagree with it.

## Decision

`SyncService` does only what iCloud Drive does not:

1. **Rescan** the library folder on launch, on return to the foreground, and on pull-to-refresh. On macOS, also watch the folder for changes.
2. **Coordinate** every read and write with `NSFileCoordinator`, using atomic writes.
3. **Check availability:** read `ubiquitousItemDownloadingStatus`, request downloads, and show a placeholder until a file arrives.
4. **Surface conflicts** in whatever form the prototype shows iCloud producing them: duplicate files such as `name 2.md`, or `NSFileVersion` conflict versions. Show both versions and let the user keep one or merge.

No revision numbers, checksums or upload queue unless the prototype shows iCloud silently overwriting.

## Consequences

- Much smaller sync engine, with one source of truth about transfer state (the system).
- Together with [ADR-0006](0006-one-file-per-entity.md) and [ADR-0007](0007-per-device-progress-files.md), conflicts are rare and affect one document at a time.
- If test 5 shows a silent overwrite, this record is rejected and the revision and checksum design comes back.

## Docs to update if accepted

- [Storage and sync — sync engine and conflict handling](../architecture/storage-and-sync.md#sync-engine)

## Alternatives considered

- **Full custom sync engine (current spec):** needed for a custom backend, but redundant on top of iCloud Drive.
