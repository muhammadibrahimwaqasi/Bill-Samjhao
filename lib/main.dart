import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'config.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Firebase AI Logic sirf App Check wali requests qabool karta hai.
  // Debug build: debug token (lib/config.dart).
  // Release build: web pe reCAPTCHA Enterprise, Android pe reCAPTCHA
  // (agar key di ho) warna Play Integrity.
  if (kReleaseMode) {
    await FirebaseAppCheck.instance.activate(
      providerWeb: ReCaptchaEnterpriseProvider(recaptchaWebSiteKey),
      providerAndroid: recaptchaAndroidSiteKey.isNotEmpty
          ? AndroidReCaptchaProvider(recaptchaAndroidSiteKey)
          : const AndroidPlayIntegrityProvider(),
    );
  } else {
    final token = hasAppCheckDebugToken ? appCheckDebugToken : null;
    await FirebaseAppCheck.instance.activate(
      providerAndroid: AndroidDebugProvider(debugToken: token),
      providerWeb: WebDebugProvider(debugToken: token),
    );
  }

  runApp(const BillSamjhoApp());
}

class BillSamjhoApp extends StatelessWidget {
  const BillSamjhoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bill Samjho',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const HomeScreen(),
    );
  }
}
