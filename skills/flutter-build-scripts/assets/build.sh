#!/usr/bin/env bash
set -eu

usage() {
  cat <<'HELP'
Usage: build.sh [staging|production] [all|store|ipa|aab|apk]
       build.sh -h|--help

Selectors can appear in either order. The defaults are production and all.
  all    Build the IPA, AAB, and APK.
  store  Build the App Store IPA and the Google Play AAB.
  ipa    Build the App Store IPA (requires macOS).
  aab    Build the Android App Bundle.
  apk    Build the Android APK.

All builds use release mode. Artifacts stay in the local build directory.
HELP
}

usage_error() {
  printf 'Error: %s\n\n' "$1" >&2
  usage >&2
  exit 2
}

if [[ $# == 1 && ( "${1-}" == -h || "${1-}" == --help ) ]]; then
  usage
  exit 0
fi

flavor=
action=
for selector in "$@"; do
  case "$selector" in
    staging|production)
      [[ -z "$flavor" ]] || usage_error "Specify only one flavor."
      flavor=$selector
      ;;
    all|store|ipa|aab|apk)
      [[ -z "$action" ]] || usage_error "Specify only one build action."
      action=$selector
      ;;
    *)
      usage_error "Unknown selector '$selector'."
      ;;
  esac
done
flavor=${flavor:-production}
action=${action:-all}

case "$action" in
  all) targets=(ipa aab apk) ;;
  store) targets=(ipa aab) ;;
  *) targets=("$action") ;;
esac

fail() {
  printf 'Error: %s\n' "$1" >&2
  exit 1
}

project_root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cd -- "$project_root"
[[ -f pubspec.yaml ]] || fail "Save this script in the Flutter project root."

if [[ ${targets[0]} == ipa && $(uname -s) != Darwin ]]; then
  fail "Building an IPA requires macOS and Xcode."
fi

if [[ -f .fvmrc || -f .fvm/fvm_config.json ]]; then
  flutter_command=(fvm flutter)
else
  flutter_command=(flutter)
fi
if ! command -v "${flutter_command[0]}" >/dev/null 2>&1; then
  fail "${flutter_command[0]} is required for this project."
fi

# Match the project's native flavors, Dart targets, and flavor-specific defines.
flutter_args=(--release --flavor "$flavor")
case "$flavor" in
  staging)
    # flutter_args+=(--target lib/main_staging.dart --dart-define-from-file config/staging.json)
    ;;
  production)
    # flutter_args+=(--target lib/main_production.dart --dart-define-from-file config/production.json)
    ;;
esac

ipa_args=(--export-method app-store)
# Use the project's checked-in export options when signing requires them.
# ipa_args=(--export-options-plist ios/ExportOptions.plist)

# Update these paths if the project customizes its Android artifact names.
aab_path="build/app/outputs/bundle/${flavor}Release/app-$flavor-release.aab"
apk_path="build/app/outputs/flutter-apk/app-$flavor-release.apk"

build_ipa() (
  # Flutter may succeed on the archive even when export fails.
  marker=$(mktemp "${TMPDIR:-/tmp}/flutter-release.XXXXXXXX")
  trap 'rm -f -- "$marker"' EXIT
  "${flutter_command[@]}" build ipa "${flutter_args[@]}" "${ipa_args[@]}"

  found=false
  for artifact in build/ios/ipa/*.ipa; do
    if [[ -f "$artifact" && -s "$artifact" ]] &&
      [[ -n $(find "$artifact" -prune -newer "$marker" -print) ]]; then
      printf 'Built %s\n' "$project_root/$artifact"
      found=true
    fi
  done
  [[ "$found" == true ]] || fail "Flutter did not export a fresh, nonempty IPA."
)

build_android() {
  local command=$1
  local artifact=$2
  "${flutter_command[@]}" build "$command" "${flutter_args[@]}"
  [[ -f "$artifact" && -s "$artifact" ]] || fail "Missing or empty artifact: $artifact"
  printf 'Built %s\n' "$project_root/$artifact"
}

for target in "${targets[@]}"; do
  case "$target" in
    ipa) build_ipa ;;
    aab) build_android appbundle "$aab_path" ;;
    apk) build_android apk "$apk_path" ;;
  esac
done
