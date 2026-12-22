# Storage and sync

How Readora stores the library as files and keeps it in sync between Mac and iPhone. This is the most critical subsystem.

> **Status:** this design is unproven until the [Phase 0 sync prototype](../engineering/sync-prototype.md) runs on real devices. Update this document with its results.

## Strategy

Use the user's existing iCloud Drive through a folder the user authorizes ([ADR-0002](../decisions/0002-user-selected-icloud-folder.md)).

No CloudKit database, Readora cloud backend or Readora account is needed for the initial Apple-only design.

## Library folder structure

```
Readora/
├── Books/<uuid>/
│   ├── manifest.json            title, status, tags, collections, chapter order
│   ├── original.pdf|md|txt      imported file, never changed
│   ├── progress-<device>.json   one per device; the newest wins
│   └── chapters/<uuid>.md       books written in Readora
├── Highlights/<book uuid>.json  highlights and bookmarks
├── Journal/<year>/<yyyy-mm-dd>.md
└── Notes/<uuid>.md
```

## File format rules

- JSON for structured metadata.
- Markdown for editable text ([ADR-0004](../decisions/0004-markdown-portable-format.md)).
- Original PDF files kept without destructive modification.
- A stable UUID for every entity.
- An explicit format version in every document.
- Modification timestamps.
- Text documents keep their metadata in front matter; keys Readora does not know are preserved.
- Atomic file writes.
- File coordination.
- Local caching.

## Local persistence

Files are the source of truth. On launch Readora scans the folder and holds the library in memory. There is no database. PDF covers are cached outside the library and can always be drawn again.

A file that can't be read, or that a newer version of Readora wrote, is reported in Settings and never rewritten.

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

iCloud Drive moves the files ([ADR-0013](../decisions/0013-minimal-sync-engine.md)). `LibraryDisk` and `LibraryStore` do the rest:

- Rescan on launch, on return to the foreground, on pull-to-refresh, and when the system reports a change to the folder.
- Coordinate every read and write, and write atomically.
- Re-read a manifest or annotation file inside the same coordinated write that changes it, so an edit never starts from a stale copy.
- Request missing metadata files from iCloud and show how many are still downloading.

## Conflict handling

- **iCloud's own conflicts** (`name 2.md`, or `NSFileVersion` conflict versions) are listed in Settings. The user compares both and keeps one, or combines two documents.
- **A file that changed while it was open here:** the editor remembers the text it started from. If the file differs when saving, the other version is kept beside it as `<name> conflict-<time>.md` and listed the same way.

There are no revision numbers or checksums unless the prototype shows iCloud overwriting silently.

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
