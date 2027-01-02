<div align="center">
  <img src="play/icon.png" width="94" alt="FoodLens plate and camera logo">
  <h1>FoodLens for Android</h1>
  <p>Track a thali, a snack or a full day of meals. Start offline and choose your own AI.</p>

[![Android build](https://github.com/itspsr/foodlens/actions/workflows/android.yml/badge.svg?branch=main)](https://github.com/itspsr/foodlens/actions/workflows/android.yml)
[![Feedback checks](https://github.com/itspsr/foodlens/actions/workflows/feedback-check.yml/badge.svg)](https://github.com/itspsr/foodlens/actions/workflows/feedback-check.yml)
[![Site checks](https://github.com/itspsr/foodlens/actions/workflows/pages-check.yml/badge.svg)](https://github.com/itspsr/foodlens/actions/workflows/pages-check.yml)
[![Android 8+](https://img.shields.io/badge/Android-8%2B-155542?logo=android)](https://itspsr.github.io/foodlens/)
[![Flutter](https://img.shields.io/badge/Flutter-Dart-086CAD?logo=flutter)](https://flutter.dev/)
[![FastAPI](https://img.shields.io/badge/FastAPI-optional-007768?logo=fastapi)](server/DEPLOY.md)
[![MIT](https://img.shields.io/badge/license-MIT-203B31)](LICENSE)
[![Stars](https://img.shields.io/github/stars/itspsr/foodlens?style=flat)](https://github.com/itspsr/foodlens/stargazers)

[Website](https://itspsr.github.io/foodlens/) · [Privacy](https://itspsr.github.io/foodlens/privacy.html) · [Support](https://itspsr.github.io/foodlens/contact.html) · [Play checklist](play/README.md)
</div>

## Android 2.1 preview

<img src="play/feature.jpg" alt="FoodLens with an Indian thali" width="100%">

**Coming soon on Google Play.** This repository contains an Android app. The website hosts the tour, privacy notice and support pages. Food estimates vary by serving and recipe. Estimates only, not medical advice.

## What you can do

| Mode | Workflow | What you need |
|---|---|---|
| Offline journal | Search 7,813 entries, enter grams, edit nutrients, save meals and export PDFs | Android 8+ |
| On-device tools | Image label suggestions, menu search, package text recognition and barcode scanning | Camera or selected photo. Product lookup needs internet |
| Personal AI | Estimate items and portions from a photo, review results, request a report | Your compatible HTTPS endpoint, model and any required key |
| Hosted AI | OpenAI photo analysis and Meta summaries | A configured [FastAPI service](server/DEPLOY.md) |
| Report an AI result | Tap Wrong or Offensive to increment a private category counter | Internet access. No account or provider key needed to report |

The 28 Indian entries include staple foods and estimated recipes. See [ingredient weights and USDA sources](assets/SOURCES.md). Review oil, sauces and grams manually. The bundled classifier provides possible labels, not automatic portion measurements. Product data is from [Open Food Facts](https://world.openfoodfacts.org/) under [ODbL](https://opendatacommons.org/licenses/odbl/1-0/).

## Inside the app

<img src="play/screenshots/welcome.png" alt="Welcome" width="23%"> <img src="play/screenshots/home.png" alt="Android food journal" width="23%"> <img src="play/screenshots/editor.png" alt="Edit per-100 g values" width="23%"> <img src="play/screenshots/progress.png" alt="Progress and goal settings" width="23%">

[Android 2.1 release emulator captures and verification](https://github.com/itspsr/foodlens/actions/runs/53267645621). The connection screen is excluded to protect credentials.

## First meal

1. Tap **Get started** and **Search offline foods**. Search for roti or khichdi. Select a match and change the grams. Use the swap icon to replace a food with its nutrient values.
2. Review kcal, grams of each macro and energy share. Save the meal to include it in the dashboard. Use **Progress** for daily, 7-day and 30-day reports, goals, weight, adult BMI and water tracking.
3. Use **Settings** to configure light, dark or AMOLED appearance, main control translations, a reminder, device unlock, local thumbnails or an encrypted backup. Keep the passphrase safe. Restore replaces saved meals and goals. Provider credentials are excluded.
4. The optional home widget shows daily energy and protein when enabled and the app lock is off. Reading steps requires Android 14+, Health Connect, data and permission. Voice search depends on your Android speech service.

## Connect your own AI

Choose OpenAI, Meta, Gemini, OpenRouter, Groq, Ollama or Custom in **Connect your AI**. Check the host before entering a restricted key. Ollama needs a trusted HTTPS proxy with an OpenAI-compatible base URL ending in /v1. The app appends /models or /chat/completions. Do not put secrets in URLs.

**Test connection** requests the model list. Models differ in vision and JSON support. Select a compatible ID or type it manually. The same model handles scans and reports in direct mode. Costs use token counts returned by the provider and rates you enter. Check provider billing. Session mode is the default. Optional encrypted connections use Android Keystore. Disconnect closes the active connection and the bin removes a saved entry.

To try a different on-device classifier, use a trusted ML Kit compatible TFLite model with embedded labels, a direct HTTPS URL and an independently verified SHA-256 checksum. The size limit is 32 MB. Select the bundled model again if inference fails.

## Android development

Use Linux, Flutter stable, JDK 21, Python 3 and the Android SDK. On a clean checkout run:

```bash
bash prepare.sh
flutter analyze --no-fatal-infos
flutter test
flutter run
```

The script generates the Flutter Android runner, applies the native integration under native/ and installs dependencies. For hosted mode set API_URL to your own HTTPS origin without a trailing slash, then run:

```bash
flutter run --dart-define=API_URL="$API_URL"
```

Never pass server credentials as Dart defines. Run the backend tests with the [deployment guide](server/DEPLOY.md). Build verification artifacts use a temporary Android signature. Production upload keys belong outside the repository. See [signing and Play review](play/README.md).

## Verification and roadmap

[2.1 validation report](play/VERIFICATION.md) · [Signed APK and AAB checksums](play/SHA256SUMS) · [Phone acceptance tests](play/DEVICE-TESTS.md)

The CI workflow runs Dart analysis, Flutter tests, API tests, Android builds and emulator captures. Check the individual job results. The [release checklist](play/README.md) covers hardware, live model accuracy, feedback moderation, privacy and Play review. Upcoming work includes broader regional language coverage and measured portion accuracy on Indian dishes. Report issues without credentials, private photos or health information.

MIT for project code. Data, models and dependencies follow their respective terms.
