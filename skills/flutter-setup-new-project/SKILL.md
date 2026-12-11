---
name: flutter-setup-new-project
description: Bootstrap a new Flutter app from supplied project details and designs. Run Flutter create, port the Flutter Base foundation, initialize CodeGraph, set up backend networking when needed, and isolate the component gallery in a removable demo folder.
---

# Set up a new Flutter project

## Resolve inputs and sources

- Use the supplied Dart project name, display name, organization, native identifiers where applicable, target platforms, destination, and design. Honor the requested Flutter version or use the base's FVM pin. Resolve missing identity or destination details only when they cannot be inferred safely. Branding can follow when the design arrives.
- Use an existing checkout of [Flutter Base](https://github.com/FridaySteven/flutter-base.git) first. Check the path given by the user, nearby checkouts, and `~/Desktop/Workspace/Flutter base` when present. Confirm the checkout by its documentation and generator. If absent, clone the indicated repository into a separate working directory. Treat the base as a read-only source for this task.
- Load applicable skills from the target repo, then the user's installed skills. If a needed skill is absent, read its folder and referenced files from a local checkout of [Flutter Codex Skills](https://github.com/FridaySteven/flutter-codex-skills.git), or clone that repo when no checkout exists. Use `flutter-bloc-clean-architecture` for feature boundaries and `flutter-implement-ui` for the supplied design. Apply specialist skills, such as responsive layouts, app icons, or release scripts, when their work is in scope.

## Create the project and apply the base

1. Create a fresh destination with Flutter's app generator from the supplied details. For Android and iOS, prefer the base's maintained generator if it matches the request. It runs `flutter create` first, then ports the foundation. For platforms or options the base generator cannot express, run `flutter create` directly with the selected SDK and port compatible foundation files. See the [base porting guide](references/flutter-base.md) for commands and the copy boundary.
2. Preserve the new scaffold's package name, native identities, and selected platforms. Reuse the base's applicable composition, routing, state management, shared infrastructure, styles, and widgets. Carry the source and asset licenses. Follow the [app configuration guide](references/app-configuration.md) to carry the base settings through startup. Pair the Dart config and native identity for each requested environment. Configure optional services only when requested.
3. From the new app's root, run `codegraph init -y .` to build its first index. If the CLI is missing, follow the [official CLI installation instructions](https://colbymchenry.github.io/codegraph/getting-started/quickstart/#1-install-the-cli). If CodeGraph cannot be installed or run in the current environment, finish the Flutter setup and report that the index is pending.
   - Add or update the app's `AGENTS.md` to use CodeGraph for navigation and impact analysis. Include `codegraph init -y .` for fresh checkouts, `codegraph sync .` after edits, and `codegraph query <symbol>` to find definitions. Preserve existing project instructions and CodeGraph's ignore rules for generated index data.
4. Build the actual theme from the supplied design. Set shared color, typography, spacing, shape, and component states in the app theme and shared UI. Adapt the existing base widgets where they fit and showcase those same widgets in the demo. Keep approved product text and locales in the app's product localization catalogs.
5. For an app that calls a REST backend, load `flutter-setup-api-networking` using the skill lookup above. Reuse the base's existing config, Dio and connectivity wiring where suitable, then add the typed Retrofit APIs, repository adapters and session behavior required by the backend contract. Generate the client and prove one endpoint through the product app's DI with an injected test transport. If the API contract is pending, carry the known environment configuration and add endpoint wiring when the contract is available.

## Isolate the demo

- Keep the runnable gallery and everything exclusive to it in one removable folder. Use `lib/demo/` for the default Dart-only runner. This includes pages, routes, locale resources and delegates, labels, sample data, sample data models, mock repositories, and demo-owned assets. Use a dedicated entry point such as `lib/demo/main_demo.dart`; give it its own navigation and wire the shared theme, needed providers and services, and both the product and demo localization delegates.
- Keep dependencies one-way. The demo may use the product theme, components, and domain API. The normal app and its generated files, tests, and build settings must work with the entire demo folder absent. Move demo-only catalog entries out of product localization and attach a demo localization delegate only to the demo app. See the [base porting guide](references/flutter-base.md) for handling routes and demo assets.

## Verify and hand off

- Run dependency resolution and regenerate localization and routes from the new project. Run the project's analyzer and focused tests where applicable. Verify the regular and demo entry points separately. Open the gallery, navigate example screens, and check sample data and localized labels when a runtime is available. In a disposable copy, omit the demo folder, regenerate, and check the regular app again, including an applicable build when the toolchain is available. Keep the gallery in the actual project for design review.
- If CodeGraph initialized successfully, run `codegraph sync .` after the final edits and code generation. Confirm that `codegraph query <symbol>` finds the expected file for a known Dart declaration.
- Hand off the project location, retained foundation features, normal and demo run commands, CodeGraph status, and what was verified.
