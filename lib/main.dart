import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'auth_page.dart';
import 'booking_form_page.dart';
import 'firebase_options.dart';
import 'reservation_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // App Check proves requests come from this app.
  // Debug build: debug token (register it in the Firebase console).
  // Release build: Play Integrity, so no debug token is printed to the log.
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
    providerApple: const AppleDebugProvider(),
  );
  runApp(const HotelApp());
}

class HotelApp extends StatelessWidget {
  const HotelApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF00695C));
    final auth = FirebaseAuth.instance;

    return MaterialApp(
      title: 'Hotel Reservation',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        scaffoldBackgroundColor: scheme.surfaceContainerLowest,
        appBarTheme: AppBarTheme(
          centerTitle: true,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
        ),
      ),
      // Signed out: start at Sign In. Signed in: go straight to the form.
      home: auth.currentUser == null
          ? const AuthPage()
          : BookingFormPage(auth: auth, reservations: ReservationRepository()),
    );
  }
}
