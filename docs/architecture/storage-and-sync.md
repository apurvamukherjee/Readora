# Storage and sync

How Readora stores the library as files and keeps it in sync between Mac and iPhone. This is the most critical subsystem.

> **Status:** this design is unproven until the [Phase 0 sync prototype](../engineering/sync-prototype.md) runs on real devices. Update this document with its results.
>
> **Open proposals that change this document:**
> - [ADR-0006](../decisions/0006-one-file-per-entity.md): drop `library.json` and `collections.json`; one file per entity.
> - [ADR-0007](../decisions/0007-per-device-progress-files.md): reading progress in per-device files.
> - [ADR-0008](../decisions/0008-files-as-truth-sqlite-cache.md): no SwiftData in the MVP; files in memory, SQLite cache later.
> - [ADR-0013](../decisions/0013-minimal-sync-engine.md): iCloud Drive handles transfer; the sync engine only rescans, coordinates and surfaces conflicts.

## Strategy

Use the user's existing iCloud Drive through a folder the user authorizes ([ADR-0002](../decisions/0002-user-selected-icloud-folder.md)).

No CloudKit database, Readora cloud backend or Readora account is needed for the initial Apple-only design.

## Library folder structure

```
Readora/
│
├── Library/
│   ├── library.json
│   └── collections.json
│
├── Books/
│   ├── book-uuid-001/
│   │   ├── manifest.json
│   │   ├── original.pdf
│   │   └── content/
│   │
│   └── book-uuid-002/
│       ├── manifest.json
│       └── chapters/
│
├── Journal/
│   └── 2026/
│
├── Notes/
├── Highlights/
├── Attachments/
├── Covers/
└── Metadata/
```

## File format rules

- JSON for structured metadata.
- Markdown for editable text ([ADR-0004](../decisions/0004-markdown-portable-format.md)).
- Original PDF files kept without destructive modification.
- A stable UUID for every entity.
- An explicit format version in every document.
- Modification timestamps.
- Atomic file writes.
- File coordination.
- Local caching.

## Local persistence

SwiftData maintains the local database and index. The portable content stays in the file-based library.

**The local database must be rebuildable from the library files.** It is a cache, never the source of truth.

## Folder authorization

On first setup:

1. Explain how sync works.
2. Ask the user to choose their Readora folder in iCloud Drive.
3. Save a security-scoped bookmark where supported.
4. Verify folder access.
5. Create the Readora folder structure if needed.
6. Scan existing files.
7. Build the local index.

The same Readora folder must be authorized on the second device.

## Sync engine

A dedicated `SyncService`. Responsibilities:

- Detect local changes.
- Detect changes synced from other devices.
- Track pending uploads and downloads.
- Coordinate file access.
- Avoid partially written files.
- Detect conflicts.
- Recover interrupted operations.
- Reconcile renamed and deleted files.
- Rebuild indexes when needed.

## Conflict handling

Every editable document carries:

- Document UUID.
- Revision number.
- Last modification date.
- Device identifier.
- Content checksum.

If two devices edit the same document before syncing, Readora must detect the conflict instead of silently overwriting either version.

At first, keep both versions and let the user choose or merge.

## Offline behaviour

Reading and writing must work offline. Changes are saved locally and sync when iCloud Drive becomes available.

## Known limitations

A user-selected iCloud Drive folder is not the same as an app-managed iCloud ubiquity container.

- Background access, persistent authorization, file availability and sync timing differ between macOS and iOS.
- `NSMetadataQuery` only watches an app's own ubiquity container. On iOS, Readora gets no live notice when another device changes a file in a folder the user picked. It has to rescan, for example when the app returns to the foreground.
- A file appearing in the folder does not mean it is downloaded locally. Check download status and read through `NSFileCoordinator`.

Validate the real workflow on physical devices before promising seamless automatic sync.

## Related

- [Sync prototype](../engineering/sync-prototype.md)
- [Testing — synchronization tests](../engineering/testing.md#synchronization-tests)
- [Security and privacy — backup and recovery](security-privacy.md#backup-and-recovery)
