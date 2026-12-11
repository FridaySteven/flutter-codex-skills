# Flutter Base porting guide

## Scaffold with the selected SDK

Read the current base `AGENTS.md`, `NEW_PROJECT_SETUP.md`, and `tool/new_project.example.json` before running its generator. Keep the configuration file outside the base source and the new project's public files. Set its destination, Dart project name, display name, organization, Android application ID, and iOS bundle ID as applicable. Use the new app's settings. Leave store IDs unset until the app has its own. After generation, wire the [app configuration](app-configuration.md) for the environments the project uses.

Run from the base checkout using its FVM pin if selected:

```sh
fvm dart run tool/create_project.dart --config /path/to/project-settings.json --dry-run
fvm dart run tool/create_project.dart --config /path/to/project-settings.json
```

The generator creates fresh Android and iOS scaffolds before copying reusable code. Use a destination outside the base with an existing parent and no directory at the destination path. For an existing empty destination, use the direct scaffold and port workflow. If generation stops partway, inspect the partial destination before retrying.

For a supported direct scaffold, adapt this command to the requested parameters and selected Flutter launcher:

```sh
flutter create --empty --no-pub --project-name shop_app --org com.example --platforms android,ios /path/to/shop_app
```

Run the base generator or direct scaffold once. In a manual port, merge only the relevant dependencies, FVM and analyzer configuration, the app and core source, selected features, localization inputs, used assets and their licenses. Adapt Dart package imports and regenerate code in the new project. Keep generated Flutter outputs and platform scaffolds owned by the destination. Set native display names and any explicit IDs per platform when the `--org` default is insufficient. Use the current base guide for native integrations that are in scope. Keep other apps' signing, Firebase files, private config, and build outputs out of the new project.

## Extract the base gallery into the demo

The base may copy its example gallery into product folders. Confirm actual paths in the selected checkout.

| Base source | New project |
| --- | --- |
| `lib/features/component_gallery/` | Move the gallery's screens, widgets, demo profile domain model, and in-memory repository under `lib/demo/`. |
| `lib/features/home/` and `lib/app/router/` | Remove gallery links, imports, generated route dependencies, and sample copy from product startup. Give the demo its own routes or navigator. Keep the new app's real home and route structure in product code. |
| `lib/l10n/` and generated product localization | Move all demo-only translations and labels into `lib/demo/`. Keep localization used by shared product widgets, such as media picker labels, in product catalogs. Regenerate product outputs after editing the source catalogs. |

For demo-only translation, keep a dedicated Dart catalog and delegate under `lib/demo/l10n/`. If using generated demo catalogs, keep their inputs and outputs under `lib/demo/` and use a separate generation step invoked for the demo. Keep the product generation configuration independent of the demo. For the default Dart-only runner, use shared product assets or keep sample visuals in Dart under `lib/demo/`. When the demo needs its own bundled assets or native setup, keep the entire demo in a standalone Flutter package under a single top-level `demo/` folder instead. Give it its own manifest and platform hosts as needed, add a path dependency on the product for shared code, and run it from `demo/`. A required demo asset declared in the product manifest makes removing the demo break the product build.

Use the target entry point and its matching app config when launching. A Dart-only demo and normal app in an FVM project can be checked with these commands when the config is in use:

```sh
fvm flutter run --dart-define-from-file=config/app.json
fvm flutter run --target lib/demo/main_demo.dart --dart-define-from-file=config/app.json
```

Run commands from the new project's root. Check the effective route table, product l10n generation, and manifests without demo sources in the disposable copy. A runtime flag on a product route is insufficient because static imports and generated code still require the demo.
