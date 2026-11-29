import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'config.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Firebase AI Logic sirf App Check wali requests qabool karta hai.
  // Lab/demo ke liye debug provider (token: lib/config.dart).
  // Play Store release ke liye: AndroidPlayIntegrityProvider + web pe reCAPTCHA.
  final token = hasAppCheckDebugToken ? appCheckDebugToken : null;
  await FirebaseAppCheck.instance.activate(
    providerAndroid: AndroidDebugProvider(debugToken: token),
    providerWeb: WebDebugProvider(debugToken: token),
  );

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
