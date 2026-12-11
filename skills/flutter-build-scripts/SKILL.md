---
name: flutter-build-scripts
description: Create or update Flutter shell build scripts for staging and production release IPAs, Android App Bundles (AABs), and APKs. Use when a Flutter project needs a combined store build or commands to build individual release artifacts.
---

# Flutter build scripts

Generate one executable Bash entry point, normally `./build.sh` at the Flutter app root. Use the project's existing script location if it already has one. Keep `production` and `all` as independent defaults unless the user requests different defaults.

| Example | Release artifacts |
| --- | --- |
| `./build.sh` | Production IPA, AAB, and APK |
| `./build.sh staging` | Staging IPA, AAB, and APK |
| `./build.sh store` | Production IPA and AAB |
| `./build.sh staging store` | Staging IPA and AAB |
| `./build.sh ipa` | Production IPA |
| `./build.sh staging aab` | Staging AAB |
| `./build.sh staging apk` | Staging APK |

Every action accepts either flavor. Allow either order for the optional selectors and expose the defaults through `--help`.

## Adapt the script to the project

1. Locate the Flutter app root and inspect its release README or CI commands, existing build scripts, SDK pin, Android product flavors, and shared iOS schemes. Check how the project selects each flavor's Dart entry point and compile-time defines. A repo may use only a native flavor, a Dart define, an environment file, or a combination.
2. Reuse existing release builders, signing checks, and artifact handling when they support this interface. Pass flavor and artifact explicitly when wrapping commands with different defaults. For a project without a build script, copy [the Bash template](assets/build.sh) and set its app-root path, flavor arguments, and expected output paths to match the checkout. Use the project's Flutter launcher and SDK pin.
3. Keep `--release` explicit. Map IPA to `flutter build ipa`, AAB to `flutter build appbundle`, and APK to `flutter build apk`. Use the selected flavor's existing configuration on both platforms. If a flavor requires a specific config file, check that it exists before invoking Flutter. Report any missing flavors, schemes, or local signing prerequisites that prevent the requested build.
4. For `store`, use the App Store IPA export and the project's Android release upload signing. Use an existing flavor-specific export options plist when configured. Flutter accepts either `--export-method` or `--export-options-plist` in one invocation. Preserve the project's signing setup and use existing credentials. Keep Android-only actions independent of macOS and Xcode.
5. Print the paths of nonempty artifacts for the requested flavor after a successful build. An iOS archive alone does not establish that an IPA was exported. Verify the IPA belongs to the current build before reporting success. Preserve any existing flavor-specific output retention.

## Verify and hand off

Run `bash -n` and `--help`. Exercise the default and each selector with a fake Flutter or project builder in a temporary project. Check that flavor arguments reach every build, Android-only actions run without Xcode, and a failed build or missing IPA returns a nonzero status. If you run a native build, report the actual artifacts and whether signing was verified. Include the commands and the artifact locations in the handoff. The scripts generate local artifacts for manual upload to App Store Connect and Google Play.

For toolchain-specific options, see [Flutter's iOS release guide](https://docs.flutter.dev/deployment/ios) and [Flutter's Android release guide](https://docs.flutter.dev/deployment/android).
