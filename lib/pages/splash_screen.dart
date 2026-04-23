import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:agrivault/main.dart'; // We will create the AuthWrapper here later

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // This is where all your startup logic will live.
    // For now, we'll just initialize Firebase.
    await Firebase.initializeApp();

    // After initialization, navigate to the main app screen.
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          // We will move the AuthWrapper from main.dart to here.
          // For now, this is a placeholder.
          builder: (context) => const AuthWrapper(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // This is the visual layout of your splash screen.
    return const Scaffold(
      backgroundColor: Color(0xFFF1E4D9),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // You can use your app logo here
            Image(
              image: AssetImage('lib/assets/logo.png'),
              width: 100,
            ),
            SizedBox(height: 20),
            Text(
              'AgriVault',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFFDB944B),
              ),
            ),
            SizedBox(height: 40),
            CircularProgressIndicator(
              color: Color(0xFFDB944B),
            ),
          ],
        ),
      ),
    );
  }
}
