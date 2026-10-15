#!/usr/bin/env bash
#
# Builds the smallest release artifacts Artha can ship.
#
# The size wins applied here are build flags, not source changes:
#
#   --split-per-abi     one APK per CPU architecture instead of a "fat" APK
#                       carrying all of them (each device only needs one).
#   --split-debug-info  stores the Dart debug information in build/symbols
#                       instead of inside the binary. Keep that directory: it
#                       is required to symbolicate crash reports.
#   --obfuscate         shortens Dart symbol names in the shipped snapshot.
#
# Usage:
#   tool/build_android.sh apk      # split APKs in build/app/outputs/flutter-apk
#   tool/build_android.sh bundle   # AAB for Google Play
#
set -euo pipefail

cd "$(dirname "$0")/.."

TARGET="${1:-bundle}"
SYMBOLS_DIR="build/symbols"

case "$TARGET" in
  apk)
    flutter build apk \
      --release \
      --split-per-abi \
      --obfuscate \
      --split-debug-info="$SYMBOLS_DIR"

    echo
    echo "APKs:"
    ls -lh build/app/outputs/flutter-apk/*.apk 2>/dev/null || true
    ;;
  bundle)
    flutter build appbundle \
      --release \
      --obfuscate \
      --split-debug-info="$SYMBOLS_DIR"

    echo
    echo "Bundle:"
    ls -lh build/app/outputs/bundle/release/*.aab 2>/dev/null || true
    ;;
  *)
    echo "Unknown target '$TARGET'. Use 'apk' or 'bundle'." >&2
    exit 2
    ;;
esac
