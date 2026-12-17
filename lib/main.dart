
import 'package:flutter/material.dart';

void main() {
  runApp(const RkaanEsportsApp());
}

class RkaanEsportsApp extends StatelessWidget {
  const RkaanEsportsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RKAAN ESPORTS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090909),
        primaryColor: const Color(0xFFE50914),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE50914),
          secondary: Color(0xFFBFC0C0),
          surface: Color(0xFF171717),
        ),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF250609),
              Color(0xFF090909),
              Color(0xFF000000),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.shield_moon,
                color: Color(0xFFE50914),
                size: 100,
              ),
              const SizedBox(height: 20),
              const Text(
                'RKAAN',
                style: TextStyle(
                  fontSize: 46,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 7,
                  color: Colors.white,
                ),
              ),
              const Text(
                'ESPORTS',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 10,
                  color: Color(0xFFE50914),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'PLAY • COMPETE • WIN',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 3,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 70),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  color: Color(0xFFE50914),
                  strokeWidth: 2,
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'POWERED BY RKAAN',
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 2,
                  color: Colors.white38,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

