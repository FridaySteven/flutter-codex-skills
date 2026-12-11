---
name: flutter-iphone-duo-dock
description: Diagnose and fix Flutter iPhone Duo dock Back or Close buttons that drift into page content during nested navigation or overlap the clock or camera after rotation.
---

# Fix iPhone Duo dock button drift in Flutter

Find the shared code that computes the dock bounds and the widget that places the action. Some projects render route actions in an overlay and draw the main navigation Back button directly in the dock. Both consume dock geometry. Only the overlay needs a window-to-overlay coordinate conversion. Follow the project's posture rules, including where Back belongs in open portrait.

## Back moves sideways when a page opens

Push the affected page through its actual nested navigator with the slide animation enabled. Supply fixed, known-good dock bounds in a widget test. Compare the rendered button's top center in window coordinates with the intended dock anchor after the transition settles. A mismatch here isolates the placement bug from the foldable package.

If the action uses a moving navigator overlay, mount its shared `OverlayPortal` on `OverlayChildLocation.rootOverlay`. Obtain that same overlay with `Overlay.of(context, rootOverlay: true)` and call `globalToLocal` on its render box to convert the window anchor. This also accounts for a banner above the navigator. Keep the action tied to the current route and its original Back or Close callback, tooltip and pop guards. Check that a modal above a nested route receives taps. [Flutter overlay locations](https://api.flutter.dev/flutter/widgets/OverlayChildLocation.html)

## Back moves under the clock or camera after rotation

On the same open page, compare the new window size and physical `viewPadding` with the active native occlusion rectangles from the same frame. Compare the event stream with a fresh native snapshot after rotation settles. In one Duo simulator reproduction, `foldable` 1.0.5 reported a 144 × 82 portrait strip at the new landscape edge. The settled side region was 84 × 124, placing the intended button 42 logical pixels lower. Use these as reproduction fixtures and calculate production positions from the device's measurements.

Correct a confirmed stale strip in the shared geometry provider so every dock action receives the same bounds.

- Validate the side status rectangle against the physical dock edge and side inset. In this case, the geometry check validated the top and side edges within one physical pixel and expected the settled strip to be as tall as it is wide or taller.
- While the event still has the portrait shape, reuse the last validated clearance for the same window size and insets. On the first rotation, the reproduction reserved the strip's longer dimension until a side measurement arrives. Preserve the clearance from other active occlusions, the hinge, and the keyboard.
- Re-read the native geometry once after rotation settles. The example used `Foldable.snapshot`. Apply a result only while its request, window and posture are still current. A newer valid event takes precedence.

## Verify the fix

- Push a nested route, open and dismiss a modal over it, then tap the visible dock action and confirm the destination. Exercise both Back and full-screen Close if the project uses both.
- Rotate the same route through portrait and both supported landscape sides. Check the button's bounds and tap target on return. Cover a first rotation without cached clearance, a stale event followed by a valid snapshot, and a late snapshot arriving after another rotation.
