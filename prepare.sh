#!/bin/bash
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
flutter create --no-pub --platforms android --org com.itspsr --project-name foodlens "$work/foodlens"
mkdir -p android
cp -rn "$work/foodlens/android/." android/
sed -i -e 's/android:label="foodlens"/android:label="FoodLens" android:allowBackup="false" android:usesCleartextTraffic="false"/' -e '/<manifest /a\    <uses-permission android:name="android.permission.INTERNET" />' android/app/src/main/AndroidManifest.xml
sed -i 's/targetSdk = flutter.targetSdkVersion/targetSdk = 36/' android/app/build.gradle.kts
grep -q 'targetSdk = 36' android/app/build.gradle.kts
flutter pub get
