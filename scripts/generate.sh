#!/usr/bin/env bash
# The only code generation entry point: developers, CI and editor tasks all
# run this. Generated files are committed; CI fails if they are stale.
# Localizations come from the ARB files (flutter gen-l10n, also run by
# `flutter pub get` and `flutter run`); the rest from build_runner.
#   ./scripts/generate.sh          one-off build
#   ./scripts/generate.sh --watch  regenerate on save while developing
#   ./scripts/generate.sh --clean  wipe the build cache, then build
set -euo pipefail
cd "$(dirname "$0")/.."
flutter gen-l10n
case "${1:-}" in
  --watch) dart run build_runner watch ;;
  --clean) dart run build_runner clean && dart run build_runner build ;;
  *) dart run build_runner build ;;
esac
