# 0009. One multiplatform Xcode target

- **Status:** Proposed
- **Date:** 2026-12-10

## Context

The spec calls for separate macOS and iOS targets with a shared module. Xcode's Multiplatform App template builds one target for both platforms, and SwiftUI code is mostly shared.

## Decision

Start with one multiplatform target. Platform-specific code lives under `Platforms/macOS/` and `Platforms/iOS/`, wrapped in `#if os(macOS)` / `#if os(iOS)`. Shared logic stays in `Shared/` as planned.

## Consequences

- Less build configuration: one set of build settings, one entitlements file, one place for dependencies.
- The folder structure in the [architecture overview](../architecture/overview.md#project-structure) stays the same.
- If the platforms diverge sharply (for example different extensions or entitlements), split into two targets then. That split is mechanical.

## Docs to update if accepted

- [Architecture overview — project structure](../architecture/overview.md#project-structure)
- [Roadmap — milestone 1](../product/roadmap.md#first-five-engineering-milestones)

## Alternatives considered

- **Separate targets with a shared framework (current spec):** more setup now, for separation the app does not need yet.
