# FoodLens 2.1.0 • Android preview

2 January 2027 · com.itspsr.foodlens · version code 3 · Android 8+ · target API 36

[Build and tests](https://github.com/itspsr/foodlens/actions/runs/53267645621) · [Website verification](https://github.com/itspsr/foodlens/actions/runs/53267793726) · [Feedback validation](https://github.com/itspsr/foodlens/actions/runs/53267793787) · [Signed file hashes](SHA256SUMS)

## Verified

- Flutter analysis finished with four informational Material deprecation notices. All 15 Flutter tests passed. Coverage includes meal calculations, backup authentication, provider validation with simulated responses, feedback payloads and language table completeness.
- Nine FastAPI tests passed with one warning. Live model responses were not tested.
- Android API 35 release emulator opened onboarding, journal, manual entry, provider settings and progress. Four real captures are in screenshots/.
- [Offline run](https://github.com/itspsr/foodlens/actions/runs/53268425777) and [repeat](https://github.com/itspsr/foodlens/actions/runs/53268799210) verified offline catalog selection, complaint cancellation, 297 kcal persisted across restart, deletion back to zero, and Bengali preferences after restart. One parallel run could not locate the welcome screen. The repeat passed after adding emulator wake and startup waits.
- The APK verified with signing schemes v2 and v3. The AAB passed JAR signature and ZIP integrity checks. Both signing certificates matched the existing private upload key. The APK manifest confirmed package, version and SDK levels. All 14 arm64 and x86_64 libraries passed 16 KB ELF segment and uncompressed ZIP offset alignment checks.
- Website checks validated local links and deployed files. Feedback validation reached the live database with zero increments for both categories. The public endpoint rejected reads, extra fields and unknown reasons. Local worker tests exercised increments with a simulated database. No artificial complaints were recorded.

## Before production

Use the [device checklist](DEVICE-TESTS.md). The emulator used a CI test certificate. Test the independently signed APK and Play-delivered builds on hardware. Verify the camera, lock, Health Connect, OCR, alarms, exported Indic PDFs and backup restore. Test a trusted live vision provider on consented, weighed meals and assess non-food rejection. Offline suggestions cannot weigh a plate. Secondary prompts still contain English.

Verify genuine complaint delivery and monitor private counts. Finalize developer contact information, Health Connect and Data safety disclosures, SDK review and internal testing in Play Console. No Google Play submission or approval is claimed.

Use only the privately delivered files matching SHA256SUMS. Do not distribute the temporary CI artifacts.
