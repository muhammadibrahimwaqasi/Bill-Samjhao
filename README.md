# Bill Samjho 📄⚡

K-Electric, SSGC ya kisi bhi utility bill ki **photo lo**, aur AI (Gemini) usay
**English / Roman Urdu / اردو** mein aasan zabaan mein samjha deta hai.
App ka UI English mein hai; AI ki explanation ki zabaan scan screen pe chuni jaati hai.

- Kitna amount hai, last date kab hai, aur kitne din baqi hain
- **Bill itna kyun aaya?** (units, slab, FPA, taxes, arrears)
- Har charge ka matlab
- Pichle mahinon ke units ka **chart**
- **Bachat ke tips**
- **AI se poocho**: bill ke baare mein chat
- Google Calendar mein **reminder** aur **WhatsApp** pe share
- Firestore mein history, aur home screen pe bijli ke kharche ka chart

**Stack:** Flutter, Firebase AI Logic (`firebase_ai` + Gemini), Firebase App Check, Cloud Firestore, Firebase Anonymous Auth, Google Fonts

---

## Setup (pehli dafa ~15 minute)

### 0. Zaroori cheezein
```bash
flutter upgrade                       # Flutter 3.44 ya naya (3.50 pe test kiya)
npm install -g firebase-tools         # Firebase CLI
firebase login
dart pub global activate flutterfire_cli
```

### 1. Code download karo
```bash
git clone https://github.com/muhammadibrahimwaqasi/Bill-Samjhao.git
cd Bill-Samjhao
```
> `android/`, `ios/` aur `web/` folders repo mein shamil hain, `flutter create` ki zaroorat nahi.

### 2. Packages aur config file
```bash
flutter pub get
cp lib/config.example.dart lib/config.dart     # Windows cmd: copy lib\config.example.dart lib\config.dart
```
> `lib/config.dart` git mein nahi hai (us mein secret token jaata hai). Is ke baghair app compile nahi hogi.

### 3. Firebase project
[console.firebase.google.com](https://console.firebase.google.com) pe naya project banao (free Spark plan chalega), phir:

1. **AI Logic** → *Get started* → **Gemini Developer API** select karo
2. **Firestore Database** → *Create database* → phir **Rules** tab mein `firestore.rules` file ka content paste karke *Publish*
3. **Authentication** → *Get started* → *Sign-in method* → **Anonymous** ON

### 4. App ko Firebase se jorna
```bash
flutterfire configure
```
Apna project chuno, platforms mein Android, Web (aur iOS agar chahiye) select karo.
Ye `lib/firebase_options.dart` aur `google-services.json` khud bana dega.
> Repo mein jo `firebase_options.dart` hai wo original project ka hai. Apne Firebase project ke liye ye step zaroor chalao, wo file overwrite ho jaayegi.

### 5. App Check (zaroori — iske bina AI "App Check token is invalid" deta hai)
Nov 2026 se Firebase AI Logic sirf App Check wali requests leta hai. Lab/demo ke liye **debug token**:

1. Firebase console → **App Check** → **Apps** tab
2. **web app** ki row → ⋮ → **Manage debug tokens** → **Add debug token** → **Generate token** → naam `dev` → **Save**. Token copy kar lo.
3. **android app** ki row pe bhi yahi karo, lekin *Generate* ki jagah **wahi token paste** karo.
4. `lib/config.dart` mein `PASTE_DEBUG_TOKEN_HERE` ki jagah token paste karo.

> Token secret hai. `config.dart` `.gitignore` mein hai, is liye GitHub pe nahi jaata. Placeholder chhor do to app khud ek token bana kar print karti hai (Chrome: F12 → Console), wo console mein register kar do.

### 6. Chalao
```bash
flutter run -d chrome     # web
flutter run               # Android phone/emulator
```

**iOS pe chalana hai?** `ios/Runner/Info.plist` mein ye do keys add karo, warna camera nahi khulega:
```xml
<key>NSCameraUsageDescription</key>
<string>Bill ki photo lene ke liye</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Gallery se bill chunne ke liye</string>
```

---

## Project structure

```
lib/
├── main.dart                    Firebase + App Check init
├── config.dart                  App Check debug token (git mein nahi)
├── config.example.dart          config.dart ka template
├── theme/app_theme.dart         Colors, fonts, Panel/Section/AiText widgets
├── models/bill.dart             Bill ka data model (fromJson / toJson)
├── services/
│   ├── ai_service.dart          Gemini: photo → JSON, aur bill chat
│   └── bill_repository.dart     Firestore save/load/delete + anonymous login
├── screens/
│   ├── home_screen.dart         Saved bills + kharche ka chart
│   ├── scan_screen.dart         Camera/gallery + zabaan + "Explain my bill"
│   ├── bill_detail_screen.dart  Result: amount, kyun, charges, tips, chart
│   └── chat_screen.dart         AI se sawal-jawab
├── widgets/bar_trend_chart.dart fl_chart bar chart
├── widgets/due_meter.dart       Last date ka "fuse" meter
└── utils/format.dart            Rs format, dates, Calendar/WhatsApp links
test/widget_test.dart            Model + formatting ke unit tests
```

Tests chalane ke liye: `flutter test` (is ke liye Firebase ki zaroorat nahi)

---

## Viva ke liye points

1. **Multimodal AI:** Image aur text dono ek saath Gemini ko jaate hain (`Content.multi([TextPart, InlineDataPart])`).
2. **Structured output:** `responseSchema` se AI ko majboor kiya ke wo sirf fixed JSON shape mein jawab de, is liye app usay seedha model class mein parse kar leti hai (`ai_service.dart`).
3. **Hallucination se bachao:** Prompt mein likha hai ke number invent nahi karna, aur jo nazar na aaye wo `null` ho. App bhi user ko warning deti hai ke asal bill check karein.
4. **Context ke saath chat:** Bill ka JSON *system instruction* mein jaata hai, is liye chat ko pata hota hai ke kis bill ki baat ho rahi hai.
5. **Security:** Anonymous Auth + Firestore rules, taake har user sirf apna data dekh sake (`users/{uid}/bills`). AI requests **App Check** (limited-use tokens) se protected hain, taake koi aur hamari Gemini quota churi na kar sake.
6. **API key app mein nahi:** Firebase AI Logic proxy ka kaam karta hai, is liye Gemini ki key code mein nahi likhni parti.
7. **Error handling:** Quota khatam ho, internet na ho, ya photo bill na ho, har case mein user ko English mein saaf message milta hai.

### Aage kya add ho sakta hai
- Local push notification se reminder (`flutter_local_notifications`)
- Mahine ke end pe agle bill ka AI se andaza
- Bill ki photo Firebase Storage mein save karna

---

## Masle aur hal

| Masla | Hal |
|---|---|
| `config.dart` not found / `appCheckDebugToken` undefined | Step 2: `config.example.dart` ko `config.dart` mein copy karo |
| `Firebase abhi configure nahi hua` | Step 4 (`flutterfire configure`) chalao |
| "App Check blocked this request" / `App Check token is invalid` | Step 5 dobara dekho: token dono apps (web + android) pe add hai? `config.dart` mein paste hai? App restart karo |
| "AI Logic enable karo" wala error | Console → AI Logic → Gemini Developer API |
| "Login nahi ho saka" | Authentication mein Anonymous ON karo, internet check karo |
| `PERMISSION_DENIED` (Firestore) | `firestore.rules` publish karo |
| "AI ki free limit khatam" | 1-2 minute ruko, free tier ki limit hai |
| Model ka error | `lib/services/ai_service.dart` mein `modelName` badal kar naya Gemini Flash model likho |
| Package version ka error | `flutter upgrade`, phir `flutter pub upgrade` |

**Demo tip:** Lab mein ghar ka asal bill ya us ki saaf photo saath le jao. Pehle se 2-3 bills save kar lo taake home screen pe chart nazar aaye.
