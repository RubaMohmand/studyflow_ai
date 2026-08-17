#!/bin/bash
# Generates the Android scaffold with `flutter create` (so the AGP / Gradle /
# Kotlin versions always match the installed Flutter), then applies the
# StudyFlow-specific customisations on top.
#
# Idempotent: safe to re-run after a Flutter upgrade.
set -euo pipefail

PROJECT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT"

echo "==> 1. Generating Android platform files"
# IMPORTANT: `flutter create .` on an existing project overwrites lib/main.dart
# with the counter template. So the scaffold is generated in a throwaway
# directory and only the android/ folder is copied across — lib/ is never
# touched.
SCAFFOLD="$(mktemp -d)"
trap 'rm -rf "$SCAFFOLD"' EXIT
flutter create --platforms=android \
  --org com.studyflow --project-name studyflow_ai "$SCAFFOLD/app" >/dev/null
rm -rf android
cp -R "$SCAFFOLD/app/android" ./android

MANIFEST=android/app/src/main/AndroidManifest.xml
GRADLE=android/app/build.gradle
[ -f android/app/build.gradle.kts ] && GRADLE=android/app/build.gradle.kts

echo "==> 2. Setting the launcher label"
# Flutter defaults android:label to the project name ("studyflow_ai").
/usr/bin/sed -i '' 's/android:label="studyflow_ai"/android:label="StudyFlow AI"/' "$MANIFEST"

echo "==> 3. Ensuring INTERNET permission (AI backend + ads)"
if ! grep -q 'android.permission.INTERNET' "$MANIFEST"; then
  /usr/bin/sed -i '' 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\
\
    <application|' "$MANIFEST"
fi

echo "==> 4. Verifying minSdk"
# StudyFlow needs API 23+ (Firebase Auth and current AdMob both require it).
# Flutter's own floor is already 24 and its Gradle plugin enforces that even if
# a lower value is written here, so we track `flutter.minSdkVersion` and simply
# assert the result rather than pinning a number that would be overridden.
REQUIRED_MIN_SDK=23
if grep -qE 'minSdk\s*=?\s*flutter\.minSdkVersion' "$GRADLE"; then
  FLUTTER_MIN=$(grep -oE 'val minSdkVersion: Int = [0-9]+' \
    "$(dirname "$(command -v flutter)")/../packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt" \
    2>/dev/null | grep -oE '[0-9]+$')
  FLUTTER_MIN=${FLUTTER_MIN:-24}
  if [ "$FLUTTER_MIN" -lt "$REQUIRED_MIN_SDK" ]; then
    echo "    Flutter default minSdk ($FLUTTER_MIN) is below $REQUIRED_MIN_SDK — pinning it"
    /usr/bin/sed -i '' "s/minSdk = flutter.minSdkVersion/minSdk = $REQUIRED_MIN_SDK/" "$GRADLE"
  else
    echo "    OK: tracking flutter.minSdkVersion (= $FLUTTER_MIN, >= $REQUIRED_MIN_SDK)"
  fi
else
  echo "    WARNING: could not find a minSdk declaration in $GRADLE" >&2
fi

echo "==> 5. Writing adaptive icon resources"
mkdir -p android/app/src/main/res/mipmap-anydpi-v26 android/app/src/main/res/values
cat > android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
XML
cat > android/app/src/main/res/values/ic_launcher_background.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- Matches AppPalette.background (#0B0B10). -->
    <color name="ic_launcher_background">#0B0B10</color>
</resources>
XML

echo "==> 6. Dark splash background (matches the app's first frame)"
cat > android/app/src/main/res/values/styles.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- Shown while the Android launch animation runs. Painting it the same
         charcoal as the app avoids the white flash before the splash screen. -->
    <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
XML
mkdir -p android/app/src/main/res/values-night android/app/src/main/res/drawable android/app/src/main/res/drawable-v21
cp android/app/src/main/res/values/styles.xml android/app/src/main/res/values-night/styles.xml
for d in drawable drawable-v21; do
cat > "android/app/src/main/res/$d/launch_background.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/ic_launcher_background" />
</layer-list>
XML
done

echo "==> 7. Regenerating launcher icons (overwrites Flutter's defaults)"
python3 tool/make_icons.py

echo "==> Done. Android scaffold ready."
