# Platforms

What each platform's app does, and which native Apple integrations Readora uses.

## macOS — primary experience

The Mac app is the main workspace for reading, writing and managing the library.

It offers:

- Advanced library management.
- The full reading experience.
- PDF and Markdown support.
- Book and chapter creation.
- Journal and notes.
- Highlights and annotations.
- AI workspace.
- Keyboard shortcuts.
- Native macOS navigation and window management.

## iPhone — companion experience

The iPhone app is a focused, mobile-friendly experience. It supports:

- Browsing the personal library.
- Continuing reading.
- PDF and Markdown reading.
- Reading progress.
- Highlights and bookmarks.
- Quick notes.
- Daily journaling.
- AI assistance.
- Access to synchronized documents.

The iPhone interface must not be a compressed version of the Mac interface.

## iPad — planned

The shared SwiftUI architecture should let us add iPad support without rebuilding the application.

## Native Apple integrations

Use native platform capabilities where they genuinely improve the product.

### macOS

- Keyboard shortcuts.
- Native menus.
- Finder drag and drop.
- Quick Look.
- File associations.
- Share Sheet.
- Menu bar quick capture.
- Spotlight integration.
- Multiple windows.
- Native document handling.

### iOS

- Share Sheet.
- Files integration.
- Native document picker.
- Haptic feedback.
- Background file coordination where supported.
- Widgets in a future release.
- Siri and Shortcuts through App Intents.

### Future

- Apple Watch reading statistics.
- Handoff.
- WidgetKit.
- Advanced Shortcuts integration.

## Related

- [Architecture overview](../architecture/overview.md): how shared and platform-specific code are separated.
- [Storage and sync](../architecture/storage-and-sync.md): iOS and macOS differ in background file access.
