---
name: flutter-app-icons
description: Apply a supplied app logo to a Flutter project's Android and iOS launcher icons and Android monochrome notification small icon. Use when setting up branding for a new app, replacing existing app icons, fixing a blank Android notification glyph, or exporting the same logo for splash screens, app stores, and in-app placements.
---

# Flutter App Icons

## Prepare the artwork

- Find the supplied original and any approved variants. Prefer vector masters or the highest-resolution raster, ideally at least 1024 × 1024 for a square launcher master. Preserve the original, aspect ratio, and brand colors. Compose a wide wordmark on a square background or use its standalone mark. Record any decisions about padding, background color, or simplification so exports can be reproduced.
- Use supplied platform-specific layers and small marks when available. From a flattened logo, isolate or redraw the approved symbol before making an adaptive foreground or a notification mask. View the artwork at actual icon size. If a detail disappears, retain the recognizable symbol and simplify fine lettering only as needed.
- Inspect the project's icon generator configuration, Android manifest and resource overlays, iOS targets and AppIcon settings, and notification posting paths. Reuse existing tools and asset locations. For a new project without a generator, Android Studio Image Asset Studio and Xcode can create the native assets without adding a Flutter dependency.

## Apply the branding

- For a full setup, update the iOS AppIcon, Android launcher resources, and Android notification small icon. Match the app's real targets and flavors. Apply a narrower fix when the request names a single asset or platform.
- Generate a **white mark on transparency** for Android's notification small icon. Preserve interior cutouts as alpha and let Android apply its own tint. Use this treatment across supported Android versions, including current releases. Wire the drawable into every notification path the project uses. A project without notifications can ship the drawable for later use.
- Use the iOS AppIcon for the system notification identity. Prepare additional splash, store, or in-app assets where the project uses the logo or the request calls for them. Use a separate sized composition for each surface.
- Follow [native launcher and notification guidance](references/native-icons.md) for sizes, resource selection, and notification wiring. Read [other logo placements](references/other-placements.md) when the project needs splash, store, or in-app branding.

## Verify the result

- Check output dimensions, aspect ratio, corners, and opacity or alpha as required. Preview Android launcher masks and the notification icon at status-bar size against light and dark backgrounds.
- Build the affected Android and iOS variants with the project's normal tooling. Verify that the merged Android manifest and packaged resources select the intended icons and that Xcode compiles the icon set selected by each affected target. Check release resource retention when an icon is looked up by name.
- Install and inspect the launcher icons on available devices or simulators. On Android, post a test notification through each affected path and check the status bar and notification shade. Cover the oldest supported Android version available and a recent version. If splash was changed, cold-launch from the launcher and check the handoff.
- Report the assets and references changed, any artwork decisions, and what was verified by asset inspection, build, or on a device. Call out any notification path or OS version that could not be exercised.
