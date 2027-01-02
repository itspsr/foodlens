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

Connect a compatible AI model with your own provider key for photo analysis and written reports. Internet access is required and provider charges may apply. Manual entry works offline. Ingredients, preparation and portion sizes can change the estimates. FoodLens is not a medical device and does not diagnose, treat, cure or prevent any condition. Consult a qualified healthcare professional for medical advice.

**Search terms in context** — calorie counter, Indian food, macro tracker, meal journal, nutrition, protein. Health & Fitness category. No FoodLens accounts, ads or in-app purchases. Optional read-only Health Connect steps on Android 14+.

## App content review

Standalone release: declare optional authentication credentials under Personal info → Other info as appropriate to the current form, used for app functionality and authentication. By default keys are session only. Optionally saved provider entries use encrypted Android storage. Users choose the third-party endpoint. Disclose photos and meal health information conservatively and review provider-specific sharing and retention. Do not assume a service-provider contract for personal endpoints. In both modes the optional feedback request contains a category only. Review Other user-generated content and App interactions for user-initiated safety reports. Disclose collection for functionality and safety conservatively. Only aggregate counts persist. Verify infrastructure metadata and provider agreements before final answers.

Version 2.1 review items for both variants

- Health apps: Nutrition and weight management plus activity/fitness tracking for the steps feature. Explain READ_STEPS as user-initiated display of today’s aggregate only. No writes, sharing, advertising use, background access or upload of steps. Submit the Health Connect use-case declaration and any required demonstration. Confirm accessible permission rationale on target devices.
- Check [ML Kit disclosure guidance](https://developers.google.com/ml-kit/android-data-disclosure) for device data, diagnostics, installation IDs and usage metrics triggered by each SDK. The bundled models process image pixels locally. Do not mark the whole app as collecting no data. Voice search uses the device speech service. Product lookup transmits a barcode after confirmation. Custom model downloads expose network metadata to the selected host.
- Explain on-device water and weight records, optional photo thumbnails, notifications, biometric/device authentication and user-directed encrypted backups. Backup files contain health information. The app never receives fingerprint templates. Match privacy disclosures to the exact provider and deployment.
- AI feedback: [Google policy](https://support.google.com/googleplay/android-developer/answer/13985936) requires in-app flagging for covered generative features. In 2.1 test both options from a real AI result and check delivery privately. The owner can inspect feedback_totals in the FoodLens anonymous feedback Site database. Monitor changes regularly, investigate increases with independent test meals and document remediation. No individual report can be reconstructed from counts.
- Hardware checks before launch: physical Android 8 and 14+ phones, Android 16 behavior, 16 KB page alignment, camera cancellation and process loss, offline ML labels, manual and package entry, low storage, lock transitions, Health Connect revocation, reminder timing, backup recovery, PDF rendering and thumbnail deletion. Reminders need reconfiguration after reboot. Some dialogs are still English.

For the hosted variant also review these answers:

- Health apps declaration: Health and fitness → Nutrition and weight management. General food logging and estimated nutrient intake only. No medical functions or clinical research.
- Data safety: Yes, data leaves the device. Optional photos (Photos and videos → Photos) for recognition and optional nutrition information (Health and fitness → Health info) for reports. Purpose is app functionality. User feedback also includes Other user-generated content for app quality and safety. Declare it as collected, optional and non-ephemeral. No sale, ads or tracking.
- Assume non-ephemeral collection for photos and nutrition until provider retention settings are verified. Select sharing for external disclosures unless signed provider terms qualify for the service-provider exception. Confirm provider and host IP logging and any device identifiers before submitting. Rate limiting briefly uses connection IPs. User-directed PDF exports use the system share sheet.
- Transport encryption: yes for a verified HTTPS deployment. No account creation. Local meal deletion is in the app. Aggregate feedback counts persist without a set expiry. Do not claim a server deletion request facility until a private support channel is staffed. No independent security audit claimed.
- Privacy URL https://itspsr.github.io/foodlens/privacy.html. Add an actively monitored developer support email in Play Console. Validate answers against the final deployed service and SDK versions.

## Release
Run bash prepare.sh on a clean checkout. Use JDK 21 and Android SDK 36 or later. For an existing app reuse the original upload key. Only for a separate new app without an upload key, generate one privately and back it up outside the repository:

    keytool -genkeypair -keystore "$HOME/foodlens-upload.jks" -storetype JKS -alias foodlens -keyalg RSA -keysize 4096 -validity 10000

Set UPLOAD_STORE to the absolute path, UPLOAD_ALIAS to foodlens, and inject STORE_PASSWORD and KEY_PASSWORD privately. Leave API_URL unset for standalone mode, or set it to your deployed HTTPS origin. Run bash play/sign.sh. Keep passwords out of shell history. Never upload the internal CI verification bundle to Play. Use Play App Signing and upload the verified app-release.aab to internal testing. Increment the build number before subsequent uploads.

Use icon.png and feature.jpg. Review the 1080 × 1920 emulator captures under screenshots/. Test camera permission denial, gallery cancellation, non-food, unclear photos, Indian meals with known portions, reporting, deletion after restart, offline mode and PDF rendering on real phones before rollout. Check Play pre-launch reports and all account-specific testing requirements.
