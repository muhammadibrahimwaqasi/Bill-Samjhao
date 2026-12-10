# Bill Samjho 📄⚡

Snap a **photo** of a K-Electric, SSGC, or any utility bill, and AI (Gemini) explains it in **plain language** — English, Roman Urdu, or اردو.
The app's UI is in English; the language of the AI explanation is chosen on the scan screen.

- How much is due, what the due date is, and how many days are left
- **Why is the bill this high?** (units, slab, FPA, taxes, arrears)
- The meaning of every charge
- A **chart** of units from previous months
- **Saving tips**
- **Ask AI**: chat about the bill
- A **reminder** in Google Calendar and **share** on WhatsApp
- History in Firestore, plus a chart of electricity spending on the home screen

**Stack:** Flutter, Firebase AI Logic (`firebase_ai` + Gemini), Firebase App Check, Cloud Firestore, Firebase Anonymous Auth, Google Fonts

---

## Setup (first time ~15 minutes)

### 0. Prerequisites
```bash
flutter upgrade                       # Flutter 3.44 or newer (tested on 3.50)
npm install -g firebase-tools         # Firebase CLI
firebase login
dart pub global activate flutterfire_cli
```

### 1. Download the code
```bash
git clone https://github.com/muhammadibrahimwaqasi/Bill-Samjhao.git
cd Bill-Samjhao
```
> The `android/`, `ios/`, and `web/` folders are included in the repo, so you do not need to run `flutter create`.

### 2. Packages and config file
```bash
flutter pub get
cp lib/config.example.dart lib/config.dart     # Windows cmd: copy lib\config.example.dart lib\config.dart
```
> `lib/config.dart` is not in git (it holds a secret token). The app will not compile without it.

### 3. Firebase project
Create a new project at [console.firebase.google.com](https://console.firebase.google.com) (the free Spark plan works), then:

1. **AI Logic** → *Get started* → select **Gemini Developer API**
2. **Firestore Database** → *Create database* → then in the **Rules** tab paste the contents of `firestore.rules` and click *Publish*
3. **Authentication** → *Get started* → *Sign-in method* → turn **Anonymous** ON

### 4. Connect the app to Firebase
```bash
flutterfire configure
```
Choose your project and select Android, Web (and iOS if needed) under platforms.
This will generate `lib/firebase_options.dart` and `google-services.json` for you.
> The `firebase_options.dart` in the repo belongs to the original project. Run this step for your own Firebase project and it will overwrite that file.

### 5. App Check (required — without it AI returns "App Check token is invalid")
Since Nov 2026, Firebase AI Logic only accepts requests with App Check. For a lab/demo, use a **debug token**:

1. Firebase console → **App Check** → **Apps** tab
2. **web app** row → ⋮ → **Manage debug tokens** → **Add debug token** → **Generate token** → name it `dev` → **Save**. Copy the token.
3. Do the same for the **android app** row, but instead of *Generate*, **paste the same token**.
4. In `lib/config.dart`, replace `PASTE_DEBUG_TOKEN_HERE` with the token.

> The token is a secret. `config.dart` is in `.gitignore`, so it never reaches GitHub. If you leave the placeholder, the app generates a token itself and prints it (Chrome: F12 → Console); register that in the console.

### 6. Run
```bash
flutter run -d chrome     # web
flutter run               # Android phone/emulator
```

**Running on iOS?** Add these two keys to `ios/Runner/Info.plist`, otherwise the camera will not open:
```xml
<key>NSCameraUsageDescription</key>
<string>To take a photo of the bill</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>To pick a bill from the gallery</string>
```

---

## Project structure

```
lib/
├── main.dart                    Firebase + App Check init
├── config.dart                  App Check debug token (not in git)
├── config.example.dart          Template for config.dart
├── theme/app_theme.dart         Colors, fonts, Panel/Section/AiText widgets
├── models/bill.dart             Bill data model (fromJson / toJson)
├── services/
│   ├── ai_service.dart          Gemini: photo → JSON, and bill chat
│   └── bill_repository.dart     Firestore save/load/delete + anonymous login
├── screens/
│   ├── home_screen.dart         Saved bills + spending chart
│   ├── scan_screen.dart         Camera/gallery + language + "Explain my bill"
│   ├── bill_detail_screen.dart  Result: amount, why, charges, tips, chart
│   └── chat_screen.dart         AI question & answer
├── widgets/bar_trend_chart.dart fl_chart bar chart
├── widgets/due_meter.dart       "Fuse" meter for the due date
└── utils/format.dart            Rs format, dates, Calendar/WhatsApp links
test/widget_test.dart            Unit tests for the model + formatting
```

To run the tests: `flutter test` (no Firebase needed)

---

### What could be added next
- Local push notifications for reminders (`flutter_local_notifications`)
- AI estimate of the next bill at month end
- Save bill photos to Firebase Storage

---

## Problems and solutions

| Problem | Solution |
|---|---|
| `config.dart` not found / `appCheckDebugToken` undefined | Step 2: copy `config.example.dart` to `config.dart` |
| `Firebase has not been configured` | Run Step 4 (`flutterfire configure`) |
| "App Check blocked this request" / `App Check token is invalid` | Re-check Step 5: is the token added to both apps (web + android)? Is it pasted in `config.dart`? Restart the app |
| "Turn on AI Logic" error | Console → AI Logic → Gemini Developer API |
| "Could not sign in" | Turn Anonymous ON in Authentication, check your internet |
| `PERMISSION_DENIED` (Firestore) | Publish `firestore.rules` |
| "Today's free AI limit is used up" | Wait 1–2 minutes; this is the free tier limit |
| Model error | In `lib/services/ai_service.dart`, change `modelName` to another Gemini Flash model |
| Package version error | `flutter upgrade`, then `flutter pub upgrade` |

**Demo tip:** Take a real household bill or a clear photo of one to the lab. Save 2–3 bills in advance so the chart appears on the home screen.
