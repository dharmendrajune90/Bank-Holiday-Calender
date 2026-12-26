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

## Branding

The approved `ALL INDIAN BANK HOLIDAY` logo is used in the app header, monthly PDF, Android launcher icon, and splash screen. The Android app label and app title are **ALL INDIA BANK HOLIDAYS**. Company branding remains **KD INFO**.

