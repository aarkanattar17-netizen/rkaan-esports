
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  runApp(const RkaanEsportsApp());
}

class RkaanEsportsApp extends StatelessWidget {
  const RkaanEsportsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RKAAN ESPORTS',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090909),
        primaryColor: const Color(0xFFE50914),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE50914),
          secondary: Color(0xFFE50914),
          surface: Color(0xFF191919),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF090909),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _startSplash();
  }

  Future<void> _startSplash() async {
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    try {
      // Wait for Firebase to restore the saved login session.
      final user = await FirebaseAuth.instance
          .authStateChanges()
          .first;

      if (!mounted) return;

      // Existing user goes directly to HomeScreen.
      // New or logged-out user goes to LoginScreen.
      final Widget nextScreen =
          user != null ? const HomeScreen() : const LoginScreen();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => nextScreen,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const LoginScreen(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090909),
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF250509),
              Color(0xFF090909),
              Color(0xFF090909),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 125,
              width: 125,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFE50914),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE50914).withOpacity(0.25),
                    blurRadius: 35,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Icon(
                Icons.shield,
                color: Color(0xFFE50914),
                size: 75,
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'RKAAN',
              style: TextStyle(
                fontSize: 39,
                fontWeight: FontWeight.w900,
                letterSpacing: 8,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'ESPORTS',
              style: TextStyle(
                color: Color(0xFFE50914),
                fontSize: 17,
                fontWeight: FontWeight.bold,
                letterSpacing: 7,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'COMPETE. CONQUER. BECOME A LEGEND.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white54,
                fontSize: 9,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 55),
            const SizedBox(
              height: 25,
              width: 25,
              child: CircularProgressIndicator(
                color: Color(0xFFE50914),
                strokeWidth: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
