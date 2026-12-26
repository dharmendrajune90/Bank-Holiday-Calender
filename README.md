# ALL INDIA BANK HOLIDAYS

Flutter Android calendar for Indian bank holidays. Branding: **A Banking Holiday Calendar Initiative by KD INFO**.

## Features

- 2027 is the default year, with state and RBI city selection.
- Holiday names and city applicability from the uploaded six-page 2027 reference PDF.
- Sundays and second/fourth Saturdays shown as weekly bank closures.
- Monthly PDF export with the selected city/state, date, weekday, holiday, category, year, generation date, and KD INFO branding.
- 2026 calendar, custom holidays, search, sharing, annual overview, and optional reminders.
- GitHub Actions workflow to build a release APK.

## 2027 data coverage and validation

The data is stored in `assets/holidays_2027.json`. It contains 30 RBI city entries with dates and holiday names, plus four cities explicitly marked **Awaiting Official Notification**: Belapur, Bhopal, Chandigarh, and Srinagar. States and UTs without a city in the reference also display that status. City-specific dates are not copied to other cities in the state.

The 30 listed city counts were compared against the per-city month/date summary on page 6 of the PDF, excluding second/fourth Saturday closures because the app displays those separately. All counts matched. Dates were checked as valid 2027 dates and event city names were checked against the city register. Moon-based dates are preserved as printed and may change.

This dataset represents the uploaded PDF only. It is not an independent RBI or state notification feed.

## Build a release APK

Push to `main` to start the **Build Android APK** GitHub Actions workflow. It generates the Android launcher assets and splash screen from the approved logo, then builds the release APK. When it succeeds, download the `all-india-bank-holidays-release-apk` artifact from the Actions run.

For a local build, install Flutter and the Android SDK, then run:

```sh
flutter create --platforms=android .
flutter pub get
flutter build apk --release
```

APK path: `build/app/outputs/flutter-apk/app-release.apk`.

## First Google Play release

The existing application ID is `com.example.bank_holiday_calendar`. The current version is `2.0.0+2` (Play version code `2`); keep the ID unchanged and increase the build number for each later Play upload. The APK workflow is for verification and is not the Play release artifact.

The **Build signed Play Store AAB** workflow builds and verifies `app-release.aab`. It requires an Android upload keystore and these GitHub Actions repository secrets:

- `ANDROID_KEYSTORE_BASE64` — base64-encoded upload keystore file.
- `ANDROID_KEYSTORE_PASSWORD` — keystore password.
- `ANDROID_KEY_ALIAS` — upload key alias.
- `ANDROID_KEY_PASSWORD` — upload key password.

Create and back up the upload keystore securely, then add the values under **Repository Settings → Secrets and variables → Actions**. Do not commit the keystore or passwords. The workflow writes the keystore and Gradle properties only on its temporary runner and ignores those paths in Git. After adding the secrets, push to `main` or run **Build signed Play Store AAB** from Actions and download `all-india-bank-holidays-play-release-aab` from the completed run. Enroll the app in Play App Signing during the first Play Console submission.

The release workflow runs `flutter test`, builds a signed app bundle, and checks that the AAB contains a signing certificate and required bundle files. The 2027 data test checks its year, city status counts, row count, date years, and city references.

## Branding

The approved `ALL INDIAN BANK HOLIDAY` logo is used in the app header, monthly PDF, Android launcher icon, and splash screen. The Android app label and app title are **ALL INDIA BANK HOLIDAYS**. Company branding remains **KD INFO**.

