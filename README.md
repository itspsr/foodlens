# FoodLens · Android

Photograph a meal, check the portions and see how each dish contributes to your calories, protein, carbohydrates and fat. Designed for Indian meals, including mixed plates.

[Website](https://itspsr.github.io/foodlens/) · [Privacy](https://itspsr.github.io/foodlens/privacy.html) · [Support](https://github.com/itspsr/foodlens/issues)

**Coming soon.** Estimates only, not medical advice. Hidden ingredients and portion sizes can change the result.

## Features and roadmap
1. Publish this static site and privacy notice.
2. Build the Flutter Android client with camera and gallery input, editable portions, macro charts, local history, deletion and PDF sharing.
3. Connect a FastAPI service for image analysis, reports and user feedback.
4. Verify on Android devices, review privacy disclosures and sign a Play release.

## Setup
Run `python3 -m http.server 8000 --directory docs` and visit http://localhost:8000. GitHub Pages serves main /docs. The site is informational. The nutrition tool runs on Android.

MIT license

## Android development
Install stable Flutter and the Android SDK. On a clean checkout run `bash prepare.sh` once to generate the Android runner and install packages. Then run `flutter analyze --no-fatal-infos`, `flutter test` and `flutter run --dart-define=API_URL="$API_URL"`. Set API_URL to your HTTPS backend origin without a trailing slash. Without it only local features are available. The default CI release build uses a test signature and is for verification only.

## AI service
[Deploy FastAPI](server/DEPLOY.md). GPT-6.3 Astra reads a compressed image. Muse Spark 1.3 receives reviewed nutrient amounts for the separate written report. Offline mode supports manual nutrition labels, local calculations, meal history and PDF exports. Recognition and feedback require a connection.

[Play listing and signing](play/README.md) · [Android and API checks](https://github.com/itspsr/foodlens/actions/workflows/android.yml)

Use JDK 21 for Android builds. Scanning, generated reports and moderation require a configured service. A successful CI run does not certify AI accuracy or Play acceptance.
