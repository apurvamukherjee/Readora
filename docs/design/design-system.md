# Readora Glass design system

The visual identity and the rules every screen follows.

## Visual identity

**Dark-first. Minimal. Editorial. Native Apple glass.**

The interface should feel like a refined macOS application, not a website inside a desktop window.

Inspiration:

- Native macOS dark appearance.
- Apple's translucent materials.
- The Apple Books reading experience.
- Editorial typography.
- Minimal productivity applications.

## Colour tokens

Initial values. They can be refined during implementation.

| Token | Value | Use |
|---|---|---|
| Obsidian | `#090A0D` | Deepest background |
| Background | `#12151B` | Window background |
| Secondary surface | `#1B2029` | Sidebars, grouped content |
| Elevated surface | `#272E39` | Raised controls, popovers |
| Accent | `#A5B4FC` | Selection, primary actions |
| Primary text | `#E8EAF0` | Body text, titles |
| Secondary text | `#969EAD` | Metadata, captions |
| Subtle border | White, ~8% opacity | Dividers, outlines |

Highlight colours are defined in [Highlights](../features/highlights.md#highlight-categories).

## Typography

- SF Pro for the application interface.
- SF Pro Display for interface headings.
- A refined serif typeface for reading.
- Monospaced type for code blocks.
- Reading typography the user can adjust (see [Reader preferences](../features/reader.md#reading-preferences)).

## Glass materials

Use native SwiftUI materials:

- `.ultraThinMaterial`
- `.thinMaterial`
- `.regularMaterial`

Use glass for:

- Navigation surfaces.
- Floating toolbars.
- Inspector panels.
- Popovers.
- Context menus.
- The floating AI assistant.
- Quick actions.

Avoid heavy transparency over long-form reading and writing content.

## Design rules

- No unnecessary gradients.
- No excessive shadows.
- No overload of generic dashboard cards.
- Consistent spacing and corner radii.
- Subtle animations.
- Accessible contrast.
- Respect Reduce Motion.
- Dark is the default; support a light appearance eventually.

> **Open proposal:** [ADR-0012](../decisions/0012-mvp-simplifications.md) would start with colour and font tokens only and add shared components as screens need them.

## Related

- [Architecture overview](../architecture/overview.md): design system code lives in `Shared/DesignSystem/`.
