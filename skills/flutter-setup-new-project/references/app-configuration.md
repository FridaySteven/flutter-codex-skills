# App configuration for a new Flutter project

## Carry the base configuration through startup

Flutter Base creates `config/app.json` from the generator settings. The new app's `AppConfig.fromEnvironment()` reads the compile-time defines at startup and passes the resulting typed config to dependency setup. Keep this path when generating from the base. If porting manually, bring over the applicable loader, configuration keys, and bootstrap wiring, and create a config file for the new app.

- Use the new app's display name, API base URL, default locale, and any other settings its code consumes. Keep names and types aligned between the JSON and `AppConfig`, and set optional features only where the new app uses them. Configure the product app outside the demo folder.
- Keep API, connectivity, and other service dependencies tied to the config passed in at bootstrap. Give tests their own config and injected dependencies where applicable.
- Use these files for public client settings. Values supplied by `--dart-define-from-file` are compiled into the client. Keep server secrets, signing material, and private credentials outside these files.

From the project root, use the matching define file in Flutter CLI runs, IDE launch configurations, and build scripts. For a single environment:

```sh
fvm flutter run --dart-define-from-file=config/app.json
```

## Add staging and production when the app uses both

The generator creates one environment and one native identity per platform. Apply flavor setup after generation, following the current base `NEW_PROJECT_SETUP.md` for native details. Use the iBelanja pattern for pairing app configuration and native identity:

| Environment | Android flavor and iOS shared scheme | Dart config file |
| --- | --- | --- |
| Staging | `staging` | `config/staging.json` |
| Production | `production` | `config/production.json` |

1. Start each file from the generated config schema. Use the intended environment's API URL, display name, and enabled features. Add a stable selector such as `APP_ENV` to both files and read it in the app. Use the new project's values. If a config declares an app ID, account for different Android and iOS IDs rather than assuming a shared ID.
2. Give Android product flavors and iOS shared schemes corresponding native application and bundle IDs and display names. Wire iOS Debug, Profile, and Release configurations to their scheme and update the Podfile mapping if applicable. [Flutter Android flavors](https://docs.flutter.dev/deployment/flavors) · [Flutter iOS flavors](https://docs.flutter.dev/deployment/flavors-ios)
3. Keep the same Dart entry point unless the project needs a distinct one. Pass each flavor and its matching JSON together everywhere the app is launched or built, including debug, profile, and release IDE launches and any CI or build scripts in scope. For a demo running against an app environment, use the same pair with the demo target.
4. At startup, check the selected native flavor against the configured environment so a mismatched pairing is reported before the app starts feature services. If Firebase is in scope, configure the new app's Firebase client for each native identity and verify the bundled client matches the selected environment. For a direct native IDE launch, either pass the equivalent defines or use an intentional native default that preserves the same pairing.

```sh
fvm flutter run --flavor staging --dart-define-from-file=config/staging.json
fvm flutter run --flavor production --dart-define-from-file=config/production.json
```

Verify the config paths and parsed settings, then check that each supported flavor starts with its own backend and intended native identity when the toolchain and environment are available. Verify Firebase client selection when Firebase is enabled. Check that a mismatched flavor and config is caught when an environment guard is configured.
