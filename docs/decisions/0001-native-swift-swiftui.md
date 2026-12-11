# 0001. Native Swift and SwiftUI

- **Status:** Accepted
- **Date:** 2026-12-10

## Context

Readora targets macOS first, then iPhone, with iPad later. It must feel like a refined native Apple app, and it relies on platform frameworks: PDFKit, Vision, AVFoundation, Keychain, file coordination and iCloud Drive.

## Decision

Build with Swift and SwiftUI, dropping to AppKit and UIKit where SwiftUI falls short. Use an MVVM + Services architecture with shared business logic and platform-specific navigation.

## Consequences

- Direct access to every Apple framework Readora needs, with no bridge layer.
- iPad support comes from the shared SwiftUI code.
- No Android, Windows or web version without a rewrite. This is an explicit [non-goal](../product/scope.md#non-goals-for-the-initial-release).

## Alternatives considered

- **Cross-platform frameworks (Flutter, React Native, Electron):** rejected by the "native first" principle. They would make PDFKit, file coordination and native glass materials harder to use and would not feel native.
