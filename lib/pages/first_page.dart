import 'package:flutter/material.dart';

// --- Constants for consistent styling ---
const kPrimaryColor = Color(0xFFDB944B);
const kBackgroundColor = Color(0xFFF1E4D9);
const kTextDark = Color(0xFF0A0A0A);

class FirstPage extends StatelessWidget {
  const FirstPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: kBackgroundColor,
      body: AppIntro(),
    );
  }
}

class AppIntro extends StatelessWidget {
  const AppIntro({super.key});

  @override
  Widget build(BuildContext context) {
    // This Stack layout correctly handles the background image and overlay
    return Stack(
      fit: StackFit.expand,
      children: [
        // Layer 1: The Background Image
        Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage("lib/assets/grain.png"),
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
        ),

        // Layer 2: The Gradient Overlay
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF1E4D9),
                Color(0xCCF1E4D9),
                Color(0x00F1E4D9),
                Color(0x00F1E4D9),
                Color(0xFFF1E4D9),
              ],
              stops: [0.0, 0.35, 0.5, 0.6, 1.0],
            ),
          ),
        ),

        // Layer 3: Your Page Content (Logo, Buttons, etc.)
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Spacer(flex: 3),
                
                // --- Header Section ---
                _buildLogoHeader(),
                
                const Spacer(flex: 5),
                _buildIntroButton(
                  label: 'Login',
                  background: kPrimaryColor,
                  textColor: Colors.white,
                  onTap: () {
                    Navigator.pushNamed(context, '/login');
                  },
                ),
                const SizedBox(height: 20),
                _buildIntroButton(
                  label: 'Register',
                  background: Colors.white,
                  textColor: kTextDark,
                  onTap: () {
                    Navigator.pushNamed(context, '/register');
                  },
                ),
                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Private Helper Widgets ---

  Widget _buildLogoHeader() {
    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            image: const DecorationImage(
              image: AssetImage("lib/assets/logo.png"),
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'AgriVault',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color.fromARGB(218, 218, 127, 27),
            fontSize: 45,
            fontFamily: 'Instrument Sans',
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Track, clean, and sell grains with ease.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: kTextDark,
            fontSize: 15,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildIntroButton({
    required String label,
    required Color background,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 300,
        height: 52,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
