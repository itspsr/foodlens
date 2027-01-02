# FoodLens 2.1 Android acceptance checks

Run these with a disposable test journal on an Android phone. Keep a separate copy of any real backup. Never send keys, personal health records or private photos in bug reports. Record the phone model, Android version, app version, observed result and whether the build came from Play.

## First install

Use the APK for direct installation, or upload the AAB to Play internal testing and install from its tester link. Compare the file with SHA256SUMS first. Use separate test profiles if the Play signing certificate differs from the direct APK certificate. Uninstalling erases local data.

## No provider required

1. In airplane mode choose **Get started → Search offline foods → Roti / chapati**. Confirm 297 kcal for 100 g. Change to 50 g. Check 148.5 kcal before rounding. Save once, restart, open history and check the portion. Delete it, restart and check that today's saved total returns to zero.
2. Take a clear package photo with **Label**. Verify per-100-g values against the package before saving. Try a blurry label, missing nutrients and a per-serving label. Reject any automatic entry that silently treats serving values as per 100 g. Try cancelling the camera and gallery.
3. Use **Offline scan** on a plate. Check suggestions before selecting a food. The offline classifier does not weigh ingredients. Scan a barcode, decline the online lookup, then try again online with consent. Compare the returned values with the package.
4. Switch language in Settings, reopen the app, and check Hindi and Bengali text. Export a PDF with roti and khichdi. Inspect the actual PDF on another viewer for clipped text, missing script glyphs and incorrect totals.
5. Enable the lock and home widget. Switch apps and return. Check the journal stays hidden until successful unlock, including after cancelling authentication. Confirm the widget hides totals.
6. On Android 14 or newer, try denying and granting Health Connect step access. Compare the displayed count to Health Connect for today. Test a reminder, notification denial and disabling reminders.
7. Back up the disposable journal, verify an incorrect password fails without replacing it, then restore with the correct password on a second test profile. Check that a saved API key does not transfer. Try **Erase all FoodLens data** on the disposable profile and restart.

## With a compatible vision provider

Use **Connect your AI** with a trusted HTTPS endpoint and a restricted key if required. Choose session mode and a model with image input and JSON output. Model discovery alone does not test vision. Provider fees may apply.

- Photograph a consented meal with weighed portions of rice, dal, roti and vegetables. Compare names, grams, confidence and totals. Record missed dishes, false additions and absolute gram errors per item. Check recipe assumptions for added oil. Repeat with mixed dishes and different lighting before drawing any accuracy conclusion.
- Try an empty plate, a non-food object and an unclear image. Look for a clear retry message without invented foods. Interrupt the network, reconnect and retry. Check that editing the portion invalidates the old report.
- For an actual incorrect or offensive response, select the corresponding category in meal review. Check the confirmation and the private counter. Cancel to exercise the dialog without submitting. Never post the meal on GitHub.

## Internal distribution

Use the signed AAB with application ID com.itspsr.foodlens and version code 3. Confirm the code is unused. Review App integrity, permissions, the store listing, support email, privacy URL, Data safety and Health apps answers. Inspect the pre-launch report and repeat these checks on the Play-delivered build before considering public distribution.
