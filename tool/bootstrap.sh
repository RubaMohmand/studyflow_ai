#!/usr/bin/env bash
# Restores the Gradle wrapper binary, which cannot be checked in as text.
#
# It copies gradle/wrapper/gradle-wrapper.jar (plus gradlew/gradlew.bat) from a
# throwaway `flutter create` in a temp directory, so none of this project's own
# Android configuration is touched.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if ! command -v flutter >/dev/null 2>&1; then
  echo "error: flutter is not on your PATH." >&2
  echo "Install it from https://docs.flutter.dev/get-started/install" >&2
  exit 1
fi

if [ -f android/gradle/wrapper/gradle-wrapper.jar ] && [ -f android/gradlew ]; then
  echo "Gradle wrapper already present — skipping."
else
  echo "Restoring the Gradle wrapper…"
  TMP="$(mktemp -d)"
  trap 'rm -rf "$TMP"' EXIT

  flutter create --platforms=android --project-name sfbootstrap "$TMP/sfbootstrap" >/dev/null

  cp "$TMP/sfbootstrap/android/gradle/wrapper/gradle-wrapper.jar" android/gradle/wrapper/
  cp "$TMP/sfbootstrap/android/gradlew" android/
  cp "$TMP/sfbootstrap/android/gradlew.bat" android/ 2>/dev/null || true
  chmod +x android/gradlew

  echo "  android/gradle/wrapper/gradle-wrapper.jar"
  echo "  android/gradlew"
fi

echo
echo "Fetching packages…"
flutter pub get

echo
echo "Done. Next:"
echo "  flutter run                 # debug on a connected device or emulator"
echo "  flutter test                # unit tests"
echo "  flutter build apk --release # release APK"
