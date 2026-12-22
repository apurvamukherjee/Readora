# Sync prototype

A throwaway experiment for Phase 0 ([ADR-0005](../decisions/0005-validate-sync-in-phase-0.md)). It answers one question before any feature is built:

> Can a folder in iCloud Drive, authorized separately on Mac and on iPhone, support the sync experience Readora needs?

| | |
|---|---|
| Status | Built, not yet run on devices. Debug builds: Settings → iCloud Sync Test. |
| Needs | Xcode project signed with a Personal Team; one Mac and one iPhone on the same Apple Account with iCloud Drive on |
| Size | One screen, roughly 150 lines. Deleted afterwards. |

## What the prototype does

1. A button to pick a folder (`fileImporter` with folder content type on iOS, `NSOpenPanel` on macOS).
2. Saves a bookmark to the folder and restores it on launch.
3. Lists the folder's files with their iCloud download status (`URLResourceValues.ubiquitousItemDownloadingStatus`).
4. A button to write a small timestamped file through `NSFileCoordinator`.
5. Tap a file to read it through `NSFileCoordinator`.
6. Rescans when the app returns to the foreground, and on pull-to-refresh.
7. Logs each event with a timestamp, so latency can be measured.

## Pass/fail criteria

Run each test on physical devices and record the result in the table below.

| # | Test | Pass when |
|---|---|---|
| 1 | Bookmark persistence | The folder is still accessible after killing the app, relaunching, rebooting the iPhone, and the 7-day Personal Team re-sign and reinstall. |
| 2 | Mac → iPhone | A file written on the Mac appears on the iPhone after a foreground rescan. Record the delay. |
| 3 | iPhone → Mac | A file written on the iPhone, with the app backgrounded immediately afterwards, still arrives on the Mac. |
| 4 | Evicted files | After "Remove Download" on a file, a coordinated read downloads it and returns its contents. |
| 5 | Conflict | Editing the same file offline on both devices, then reconnecting: record exactly what iCloud does (a duplicate such as `name 2.md`, `NSFileVersion` conflict versions, or a silent overwrite). |
| 6 | Large file | A 200 MB PDF makes the round trip, and the reader can tell while it is still downloading. |

## Results

| # | Result | Notes |
|---|---|---|
| 1 | — | |
| 2 | — | |
| 3 | — | |
| 4 | — | |
| 5 | — | |
| 6 | — | |

## What the results decide

- **Tests 1–4 pass:** proceed with [ADR-0002](../decisions/0002-user-selected-icloud-folder.md).
- **Test 1 fails:** the user-selected folder is not viable on iOS with free signing. Re-evaluate a paid Developer membership and an app ubiquity container.
- **Test 5:** decides the conflict design in [Storage and sync](../architecture/storage-and-sync.md#conflict-handling) and [ADR-0013](../decisions/0013-minimal-sync-engine.md).
- **Test 2 delay:** decides what the sync status interface must tell the user.

## Related

- [Storage and sync](../architecture/storage-and-sync.md)
- [Testing — synchronization tests](testing.md#synchronization-tests)
