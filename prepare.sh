#!/bin/bash
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
flutter create --no-pub --platforms android --org com.itspsr --project-name foodlens "$work/foodlens"
mkdir -p android
cp -rn "$work/foodlens/android/." android/
if ! grep -q android.permission.INTERNET android/app/src/main/AndroidManifest.xml; then
sed -i -e 's/android:label="foodlens"/android:label="FoodLens" android:allowBackup="false" android:usesCleartextTraffic="false"/' -e '/<manifest /a\    <uses-permission android:name="android.permission.INTERNET" />' android/app/src/main/AndroidManifest.xml
fi
sed -i 's/targetSdk = flutter.targetSdkVersion/targetSdk = 36/' android/app/build.gradle.kts
grep -q 'targetSdk = 36' android/app/build.gradle.kts
sed -i "s/minSdk = flutter.minSdkVersion/minSdk = 26/" android/app/build.gradle.kts
flutter pub get
python3 - <<'PY'
from pathlib import Path
for f in Path('android/app/src/main/res').glob('mipmap-*/ic_launcher.png'):
    f.write_bytes(Path('play/icon.png').read_bytes())
PY
python3 native/setup.py
