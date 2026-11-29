/// App Check debug token.
///
/// Firebase AI Logic ab sirf un apps se request leta hai jo App Check pass karein.
/// Development / lab demo ke liye "debug token" use hota hai:
///
///   Firebase console → App Check → Apps → (web app aur android app dono pe)
///   ⋮ → Manage debug tokens → Add debug token → Generate token → Save
///
/// Wahi token neeche paste karo. Dono apps (web + android) mein SAME token add karna.
///
/// Agar yahan placeholder hi rehne do, to app khud ek token bana kar log karegi
/// (Chrome: F12 → Console, Android: `flutter run` wala terminal) — wo token
/// console mein register kar do.
///
/// NOTE: Ye token secret hai. Project public GitHub pe daalo to isay hata dena.
const String appCheckDebugToken = 'PASTE_DEBUG_TOKEN_HERE';

bool get hasAppCheckDebugToken =>
    appCheckDebugToken.isNotEmpty &&
    appCheckDebugToken != 'PASTE_DEBUG_TOKEN_HERE';

/// Release (live) builds ke App Check keys. Site keys public hoti hain, secret nahi.
///
/// Web: Google Cloud console → Security → reCAPTCHA → Create key → Platform: Web,
///   domains: bill-samjho-a4354.web.app, bill-samjho-a4354.firebaseapp.com, localhost.
///   Phir Firebase console → App Check → Apps → web app → reCAPTCHA Enterprise →
///   ye site key paste → Save.
const String recaptchaWebSiteKey = 'PASTE_WEB_SITE_KEY_HERE';

/// Android: reCAPTCHA → Create key → Platform: Android, package: com.example.bill_samjho.
/// Firebase console → App Check → android app → reCAPTCHA → key paste → Save.
/// Khali chhor do to Play Integrity use hoga (sirf Play Store se install pe chalta hai).
const String recaptchaAndroidSiteKey = '';
