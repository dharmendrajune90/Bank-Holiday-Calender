# Bank Holiday Calendar — Android v2.0

Flutter Android app for bank employees in India.

## Version 2 features
- 36 State / UT choices.
- Month calendar and annual 12-month overview.
- 2026 state-wise date matrix transcribed from the official Canara Bank 2026 holiday list.
- 2027–2030 year selector; future-year entries remain blank until an official circular is loaded.
- Sunday and 2nd / 4th Saturday markers.
- Add local / bank-specific holidays with notes and save them on the device.
- Search, share month list, and export annual calendar as a PDF.
- Optional reminders scheduled for 9 AM India time on the day before each loaded holiday.
- State/year/reminder preferences saved locally.
- GitHub Actions cloud workflow to build an APK.

## Data accuracy and sources
The included 2026 state date matrix is transcribed from:
Canara Bank — Holiday List for the Calendar Year 2026:
https://www.canarabank.bank.in/documents/d/guest/holiday-list-2026

The source marks certain lunar-calendar dates as subject to change. The app labels entries as generic “State bank holiday” because the source matrix provides dates by state, while exact holiday descriptions can vary by bank/region. Verify every date and description against the latest circular of your own bank and relevant state authority before relying on it.

RBI's live Holiday Matrix is another verification source:
https://www.rbi.org.in/Scripts/HolidayMatrixDisplay.aspx

The app does not download future circulars automatically. 2027–2030 remain unpopulated until official datasets are added. Users can add local holidays manually.

## Build APK using only an Android phone (GitHub cloud build)
1. Download and extract this ZIP on your phone.
2. Sign in at https://github.com and create a new repository.
3. Upload all extracted files and folders, including the hidden `.github` folder and `assets/holidays_2026.json`.
   - If the GitHub mobile upload screen hides dot-folders, use GitHub in Chrome with **Desktop site** enabled.
4. Open the repository → **Actions** → **Build Android APK** → **Run workflow**.
5. Wait for the workflow to complete successfully.
6. Open the workflow run → download artifact `bank-holiday-calendar-v2-apk`.
7. Extract the artifact ZIP and install `app-release.apk`. Android may ask you to allow installation from that source.

## Build locally
Install Flutter SDK and Android SDK, then:
```bash
flutter create --platforms=android .
flutter pub get
flutter build apk --release
```
APK output:
`build/app/outputs/flutter-apk/app-release.apk`

## Before Play Store publication
Set a unique application ID, app icon, signing key, privacy policy, and confirm all holiday data. Keep the signing key private and backed up.
