# FoodLens 2.0.0 • Android preview

1 January 2027 · com.itspsr.foodlens · version code 2 · Android 8+ · target API 36

[Build and tests](https://github.com/itspsr/foodlens/actions/runs/53170437713) · [Website verification](https://github.com/itspsr/foodlens/actions/runs/53171074931) · [Signed file hashes](SHA256SUMS)

## Verified

- Flutter analysis completed with informational notices, including deprecation of the legacy Material import. Eleven Flutter tests cover onboarding, reading saved meals, manual entry UI, portion math, date boundaries, adult BMI math, the food catalog, provider request validation with simulated responses, discovery and backup authentication.
- Nine FastAPI tests passed. Model calls used test fixtures. The actual service also rejected a scan when provider credentials were missing.
- Android API 35 emulator opened the debug app and navigated onboarding, journal, manual entry, connection settings and progress. Android protected the credential screen from capture.
- Release APK and bundle compiled. The separately delivered APK verified with APK signing schemes v2 and v3. The AAB signature and archive integrity passed. Both certificates matched the private FoodLens upload key. The APK’s 14 arm64 and x86_64 libraries passed 16 KB ELF segment and uncompressed ZIP offset alignment checks.
- The three website pages passed layout checks at 320, 390, 768, 880, 1280 and 1600 CSS pixels. Deployed pages, images and stylesheet matched source bytes.

## Before production

- Install the signed APK and Play-delivered split APKs on physical devices. Check lock transitions, hardware cameras, permission denial, gallery cancellation, barcode lookup, speech, OCR and classifier quality. Check Health Connect and alarms on real devices.
- Test provider billing and output on a consented Indian meal set. Test unclear images, non-food, adversarial text, hidden ingredients and network interruptions. No calorie-accuracy benchmark is claimed.
- Test exported PDFs, cross-device backup restore and deletion after restart. Main controls have four language options. Secondary dialogs and reports still include English.
- Provision a private feedback service and verify in-app moderation before public release. The standalone preview opens a GitHub draft. Complete developer contact details, Health Connect declarations, SDK privacy review and Play internal testing. No Play submission has been made.

The files in CI use a test signature. Use the separately signed distribution files matching SHA256SUMS. Do not distribute temporary CI artifacts as updates.
