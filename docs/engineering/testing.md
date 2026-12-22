# Testing

Every major subsystem has tests. Framework: XCTest.

`Tests/` is compiled together with `Shared/`, so tests run without launching the app: `xcodegen generate`, then `xcodebuild -scheme Readora -destination platform=macOS test`.

## Unit tests

- Models.
- Markdown parsing.
- Reading progress.
- Document serialization.
- File management.
- Search indexing.
- AI request construction.
- Conflict detection.

## Integration tests

- PDF import.
- Markdown import.
- Rebuilding the library from files.
- Local database recovery.
- Export and restore.
- AI provider connections.

## Synchronization tests

- Mac to iPhone.
- iPhone to Mac.
- Offline changes.
- Reconnection.
- Simultaneous editing.
- File deletion.
- File renaming.
- Large document transfers.
- Interrupted transfers.
- Missing files.

**Sync is never complete until it has been tested on real physical devices.** Simulators do not reproduce iCloud Drive download, eviction or timing behaviour.

## UI tests

- Navigation.
- Reader interactions.
- Editor autosave.
- Import flows.
- Settings.
- Accessibility.

## Test layout

Tests live under `Tests/UnitTests/`, `Tests/IntegrationTests/` and `Tests/SyncTests/` (see [Architecture overview](../architecture/overview.md#project-structure)).

## Related

- [Sync prototype](sync-prototype.md): the first real-device sync test.
- [Roadmap — Phase 8](../product/roadmap.md#phase-8--polish-and-beta)
