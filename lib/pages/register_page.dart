import 'package:agrivault/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --- Constants ---
const kPrimaryColor = Color(0xFFDB944B);
const kTextDark = Color(0xFF0A0A0A);

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  // --- Controllers and Services ---
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final AuthService _authService = AuthService();

  // --- State Variables ---
  bool _isPasswordHidden = true;
  bool _isConfirmHidden = true;
  bool _isLoading = false;

  // --- Logic Methods ---
  void _register() async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final email = _emailController.text.trim();

    // ✨ UPDATED: Enforce Gmail-only registration.
    if (!email.toLowerCase().endsWith('@gmail.com')) {
      messenger.showSnackBar(
        const SnackBar(content: Text("Please use a valid Gmail address to register.")),
      );
      return;
    }

    if (_nameController.text.trim().isEmpty ||
        _passwordController.text.trim().isEmpty) {
      messenger.showSnackBar(
          const SnackBar(content: Text("Please fill in all fields.")));
      return;
    }
    if (_passwordController.text.trim() !=
        _confirmPasswordController.text.trim()) {
      messenger.showSnackBar(
          const SnackBar(content: Text("Passwords do not match.")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userCredential = await _authService.registerWithEmailAndPassword(
        email,
        _passwordController.text.trim(),
      );

      if (userCredential != null) {
        await userCredential.user
            ?.updateDisplayName(_nameController.text.trim());

        await _authService.signOut();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
                "Registration successful! A verification link has been sent to your email. Please verify and log in."),
            duration:
                Duration(seconds: 5),
          ),
        );
        navigator.pushReplacementNamed('/login');
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'An unexpected error occurred.';
      if (e.code == 'email-already-in-use') {
        errorMessage =
            'An account with this email already exists. Please log in instead.';
      } else if (e.code == 'weak-password') {
        errorMessage = 'The password is too weak. Please choose a stronger one.';
      }
      messenger.showSnackBar(SnackBar(content: Text(errorMessage)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final userCredential = await _authService.signInWithGoogle();
      if (userCredential != null) {
        navigator.pushNamedAndRemoveUntil('/home', (route) => false);
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } on FirebaseAuthException {
      if (mounted) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(
            const SnackBar(content: Text('This account already exists. Please log in.')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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
                _buildLogoHeader(),
                const SizedBox(height: 30),
                const Center(
                  child: Text(
                    'Register',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 30,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _buildInputField('Enter your name', _nameController),
                const SizedBox(height: 16),
                _buildInputField('Enter your Gmail address', _emailController),
                const SizedBox(height: 16),
                _buildPasswordField(
                  _passwordController,
                  'Password',
                  _isPasswordHidden,
                  () => setState(() => _isPasswordHidden = !_isPasswordHidden),
                ),
                const SizedBox(height: 16),
                _buildPasswordField(
                  _confirmPasswordController,
                  'Confirm Password',
                  _isConfirmHidden,
                  () => setState(() => _isConfirmHidden = !_isConfirmHidden),
                ),
                const SizedBox(height: 30),
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filledButton('Register', const Color(0xFFDB944B)),
                const SizedBox(height: 16),
                _googleButton(),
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

  Widget _buildInputField(String hint, TextEditingController controller) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 21),
      alignment: Alignment.centerLeft,
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hint,
          border: InputBorder.none,
        ),
        style: const TextStyle(
          fontSize: 15,
          color: Color(0xFF454343),
          fontFamily: 'Inter',
        ),
      ),
    );
  }

  Widget _buildPasswordField(TextEditingController controller, String hint,
      bool isHidden, VoidCallback toggle) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      padding: const EdgeInsets.only(left: 21),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: isHidden,
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
              ),
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF454343),
                fontFamily: 'Inter',
              ),
            ),
          ),
          IconButton(
            onPressed: toggle,
            icon: Image.asset(
              isHidden
                  ? 'lib/assets/eye_icon.png'
                  : 'lib/assets/hide_eye_icon.png',
              width: 20,
              height: 20,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filledButton(String label, Color color) {
    return GestureDetector(
      onTap: _register,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(15),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _googleButton() {
    return GestureDetector(
      onTap: _loginWithGoogle,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'lib/assets/google_icon.png',
              width: 25,
              height: 25,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 12),
            const Text(
              'Connect with Google',
              style: TextStyle(
                color: Colors.black,
                fontSize: 16,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

