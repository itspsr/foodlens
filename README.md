![FoodLens](play/feature.jpg)

# FoodLens · Android

Photograph a meal, check the portions and see how each dish contributes to your calories, protein, carbohydrates and fat. Designed for Indian meals, including mixed plates.

[Website](https://itspsr.github.io/foodlens/) · [Privacy](https://itspsr.github.io/foodlens/privacy.html) · [Support](https://github.com/itspsr/foodlens/issues)

**Coming soon.** Estimates only, not medical advice. Hidden ingredients and portion sizes can change the result.

## Android preview
<img src="play/screenshots/home.png" alt="Home screen" width="30%"> <img src="play/screenshots/editor.png" alt="Nutrition editor" width="30%"> <img src="play/screenshots/connection.png" alt="AI connection settings" width="30%">

Captured on an Android emulator. [Build and test run](https://github.com/itspsr/foodlens/actions/runs/53166971444).

- Use the camera or gallery, check the estimated dishes and correct grams to update the macro chart. Changing the food name alone does not fetch new nutrition values. Edit the per-100 g values when replacing a dish.
- Enter nutrition labels offline, save or delete meals and share PDF reports.
- Connect your own AI for photo recognition and written summaries, or deploy the optional backend.

**Roadmap** — Verify live provider behavior and portion accuracy on Indian meals, test physical cameras, deletion and PDF sharing, review feedback handling and complete Play internal testing.

## Setup
Run `python3 -m http.server 8000 --directory docs` and visit http://localhost:8000. GitHub Pages serves main /docs. The site is informational. The nutrition tool runs on Android.

MIT license

## Android development
Install stable Flutter and the Android SDK. On a clean checkout run `bash prepare.sh` once to generate the Android runner and install packages. Then run `flutter analyze --no-fatal-infos`, `flutter test` and `flutter run --dart-define=API_URL="$API_URL"`. Set API_URL to your HTTPS backend origin without a trailing slash. Without API_URL use Connect your AI to select your own provider or use manual entry. The default CI release build uses a test signature and is for verification only.

## AI service
[Deploy FastAPI](server/DEPLOY.md). GPT-6.3 Astra reads a compressed image. Muse Spark 1.3 receives reviewed nutrient amounts for the separate written report. Offline mode supports manual nutrition labels, local calculations, meal history and PDF exports. Recognition and feedback require a connection.

[Play listing and signing](play/README.md) · [Android and API checks](https://github.com/itspsr/foodlens/actions/workflows/android.yml)

Use JDK 21 for Android builds. Scanning, generated reports and moderation require a configured service. A successful CI run does not certify AI accuracy or Play acceptance.

### Connect your own AI
Open **Connect your AI**, select OpenAI, Meta or Custom, check the HTTPS base URL and model ID, then enter a restricted provider key if required. Select **Use for session**. The direct path sends requests straight to that host over Chat Completions. It needs image and JSON support for scans. Direct mode uses the same selected model for the report. Reopen settings to disconnect. No developer account or FoodLens API subscription is required. Providers may charge separately.

The optional server deployment instead uses OpenAI for images and Meta for reports. The default standalone build opens a GitHub issue form for feedback with the category only. Submission needs GitHub sign-in. The configured backend accepts private feedback in the app.
