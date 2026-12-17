---
name: flutter-setup-declarative-routing
description: Set up, extend or review Flutter routing with AutoRoute (auto_route), including typed navigation, nested tabs, guards, deep links and Back behavior.
metadata:
  model: models/gemini-3.1-pro-preview
  last_modified: Tue, 21 Apr 2026 21:08:03 GMT
---
# AutoRoute navigation and deep links

Use AutoRoute as the only routing package for new Flutter projects and routes. Reuse the app's existing router, dependency injection and navigation helpers. Keep existing app-specific behavior intact. A request for a screen or a review does not authorize a router migration.

## Set up or extend routing

- For a new setup, use `auto_route` with compatible `auto_route_generator` and `build_runner` dev dependencies. Configure a single `@AutoRouterConfig()` root extending `RootStackRouter` and supply its configuration to `MaterialApp.router`. Reuse this setup when Flutter Base already provides it.
- Annotate the page with `@RoutePage()`, register the generated route in the owning route tree and navigate with typed arguments. Preserve existing URLs, guards, redirects and native link handling.
- Trace the active stack before changing navigation. Keep tab selection separate from pushing a detail page. Preserve nested history, modal dismissal and swipe-back gestures.
- After source changes, run the project's generator, normally `fvm dart run build_runner build` for an FVM app. Leave generated route files to the generator.

## Verify

Run project analysis and focused routing tests. Check the affected entry paths, deep links and guarded redirects where relevant. From a nested detail, verify Back returns to the expected parent with the correct tab and state. Report any runtime checks that could not run.
