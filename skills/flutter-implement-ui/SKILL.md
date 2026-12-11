---
name: flutter-implement-ui
description: Implement Flutter screens and reusable widgets from a design, screenshot, or brief, and establish a shared theme for a new Flutter app. Use when translating visuals into Flutter or extending an existing Flutter design system.
---

# Implement Flutter UI

## Inspect the design and the app

- Read the project's implementation instructions and identify the affected route or widget. Inspect the app theme, shared components, neighboring screens, and any existing previews before choosing how to build the UI.
- Map the supplied design to styles, components, assets, and states. Read the relevant variants and interactions where the design provides them. For a Figma source, use the installed Figma design-to-code skill to retrieve the relevant frames and assets.
- Reuse a shared component when its role and interaction fit. Extend an existing variant when the change belongs in that component's public API. Keep one-off compositions in the owning feature and share widgets when multiple screens need the same behavior.

## Use or establish the shared theme

- Read the receiving project's semantic colors, typography, spacing, shapes, and component defaults. Apply its existing theme for the scope it owns, including supported theme modes. When an approved design introduces a reusable style, add it through the project's existing theme or token mechanism. Keep screen-specific dimensions with the layout that owns them.
- For a new app, define the theme at the app entry point using its chosen Flutter widgets and approved brand. In Material apps, start with `ThemeData`, `ColorScheme`, `TextTheme`, and the relevant component themes. Add custom tokens or a `ThemeExtension` when shared styles need roles beyond those APIs. Derive values and artwork from the new project's design.
- Share primitives across features when their behavior and visual roles match. Use native Flutter controls where they fit so interaction states, focus, semantics, and text scaling stay consistent with the rest of the app.

## Implement and verify

- Translate design constraints into Flutter layout behavior. Check scrolling, safe areas, keyboard clearance, and long text where the screen needs them. Keep copy in the app's localization system where applicable. Connect the UI to the existing navigation and state owner and account for the states the feature supports.
- Keep sample data in test fixtures or previews and connect normal routes to runtime data. Compare the rendered UI against the supplied design at its reference size and check the other sizes and theme modes supported by the affected screen. Exercise the affected controls and relevant loading, empty, error, or populated states through the normal entry point when available.
- Run the project's analyzer and relevant existing tests. Add or update coverage when the change introduces an interaction or layout regression that existing tests would miss. Use the relevant Flutter layout, preview, or testing skill when the work calls for it.
