import 'package:agrivault/services/auth_service.dart';
import 'package:flutter/material.dart';

// --- Constants for consistent styling ---
const kPrimaryColor = Color(0xFFDB944B);
const kTextDark = Color(0xFF0A0A0A);

class ForgetPasswordPage extends StatefulWidget {
  const ForgetPasswordPage({super.key});

  @override
  State<ForgetPasswordPage> createState() => _ForgetPasswordPageState();
}

class _ForgetPasswordPageState extends State<ForgetPasswordPage> {
  // --- Controllers and Services ---
  final TextEditingController _emailController = TextEditingController();
  final AuthService _authService = AuthService();
  bool _isLoading = false;

  // --- Logic Methods ---
  void _sendResetLink() async {
    FocusScope.of(context).unfocus();

    if (_emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your email address.')),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _isLoading = true);

    await _authService.sendPasswordResetEmail(_emailController.text.trim());

    if (!mounted) return;
    setState(() => _isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password reset link has been sent to your email.')),
    );
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1E4D9),
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.symmetric(horizontal: 30.0),
              children: [
                const SizedBox(height: 60),

                // --- Header Section ---
                _buildLogoHeader(),
                const SizedBox(height: 30),

                // --- Form Section ---
                const Center(
                  child: Text(
                    'Forgot password?',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 30,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _buildEmailField(),
                const SizedBox(height: 30),
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildVerifyButton(),
                const SizedBox(height: 40),
              ],
            ),
            
            Positioned(
              top: 20,
              left: 20,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Image.asset(
                  'lib/assets/back_arrow.png',
                  width: 35,
                  height: 46,
                  fit: BoxFit.fill,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  // --- Helper Widgets ---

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

  Widget _buildEmailField() {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 21),
      alignment: Alignment.centerLeft,
      child: TextField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        decoration: const InputDecoration(
          hintText: 'Enter your email',
          border: InputBorder.none,
        ),
        style: const TextStyle(
          color: Color(0xFF454343),
          fontSize: 15,
          fontFamily: 'Inter',
        ),
      ),
    );
  }

  Widget _buildVerifyButton() {
    return GestureDetector(
      onTap: _sendResetLink,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFFDB944B),
          borderRadius: BorderRadius.circular(15),
        ),
        alignment: Alignment.center,
        child: const Text(
          'Send Reset Link',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
