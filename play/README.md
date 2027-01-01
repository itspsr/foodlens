# FoodLens • Google Play submission

**Title** — FoodLens: Calories & Macros

**Short description** — Photograph a meal, adjust portions and track calories, protein, carbs and fat.

**Full description**

How much of your lunch came from rice, dal or paneer? FoodLens turns a photo into a list of dishes you can check. Review each estimated portion in grams and see your meal totals change as you edit.

- Take a photo or choose one from your gallery.
- Review estimates for Indian dishes and other meals, including confidence for each AI result.
- Correct the name and nutrition values using a food label. Compare protein, carbohydrates and fat in a chart.
- Save meals on your phone, revisit them offline and share a PDF when you choose.
- Request a written AI report or flag inaccurate or offensive results.

Photo analysis and written reports need internet access. Manual entry works offline. Ingredients, preparation and portion sizes can change the estimates. FoodLens is not a medical device and does not diagnose, treat, cure or prevent any condition. Consult a qualified healthcare professional for medical advice.

**Search terms in context** — calorie counter, Indian food, macro tracker, meal journal, nutrition, protein. Health & Fitness category. No ads, accounts, purchases or Health Connect access.

## App content review

- Health apps declaration: Health and fitness → Nutrition and weight management. General food logging and estimated nutrient intake only. No medical functions or clinical research.
- Data safety: Yes, data leaves the device. Optional photos (Photos and videos → Photos) for recognition and optional nutrition information (Health and fitness → Health info) for reports and moderation. Purpose is app functionality. User feedback also includes Other user-generated content for app quality and safety. Declare it as collected, optional and non-ephemeral. No sale, ads or tracking.
- Assume non-ephemeral collection for photos and nutrition until provider retention settings are verified. Select sharing for external disclosures unless signed provider terms qualify for the service-provider exception. Confirm provider and host IP logging and any device identifiers before submitting. Rate limiting briefly uses connection IPs. User-directed PDF exports use the system share sheet.
- Transport encryption: yes for a verified HTTPS deployment. No account creation. Local meal deletion is in the app. Feedback expires automatically. Do not claim a server deletion request facility until a private support channel is staffed. No independent security audit claimed.
- Privacy URL https://itspsr.github.io/foodlens/privacy.html. Add an actively monitored developer support email in Play Console. Validate answers against the final deployed service and SDK versions.

## Release
Run bash prepare.sh on a clean checkout. Use JDK 21 and Android SDK 36 or later. For first enrollment generate the upload key privately and back it up outside the repository:

    keytool -genkeypair -keystore "$HOME/foodlens-upload.jks" -storetype JKS -alias foodlens -keyalg RSA -keysize 4096 -validity 10000

Set UPLOAD_STORE to the absolute path, UPLOAD_ALIAS to foodlens, and inject STORE_PASSWORD and KEY_PASSWORD privately. Set API_URL to the deployed HTTPS origin. Run bash play/sign.sh. Keep passwords out of shell history. Never upload the internal CI verification bundle to Play. Use Play App Signing and upload the verified app-release.aab to internal testing. Increment the build number before subsequent uploads.

Use icon.png and feature.jpg. Download phone-screens from a successful emulator run and review both captures. Test camera permission denial, gallery cancellation, non-food, unclear photos, Indian meals with known portions, reporting, deletion after restart, offline mode and PDF rendering on real phones before rollout. Check Play pre-launch reports and all account-specific testing requirements.
