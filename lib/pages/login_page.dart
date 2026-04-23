import 'package:agrivault/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

// --- Constants ---
const kPrimaryColor = Color(0xFFDB944B);
const kTextDark = Color(0xFF0A0A0A);

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // --- Controllers and Services ---
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthService _authService = AuthService();

  // --- State Variables ---
  bool _isPasswordHidden = true;
  bool _isLoading = false;

  // --- Logic Methods ---
  Future<void> _login() async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final email = _emailController.text.trim();

    // ✨ ADDED: Enforce Gmail-only login.
    if (!email.toLowerCase().endsWith('@gmail.com')) {
        messenger.showSnackBar(const SnackBar(content: Text("Please use a valid Gmail address to log in.")));
        return;
    }

    if (email.isEmpty || _passwordController.text.trim().isEmpty) {
        messenger.showSnackBar(const SnackBar(content: Text("Please enter your email and password.")));
        return;
    }
    
    setState(() => _isLoading = true);

    try {
      final userCredential = await _authService.signInWithEmailAndPassword(
        email,
        _passwordController.text.trim(),
      );

      if (userCredential != null) {
        // Enforce email verification
        if (!userCredential.user!.emailVerified) {
          await _authService.signOut();
          messenger.showSnackBar(const SnackBar(content: Text("Please verify your email address before logging in.")));
        } else {
          navigator.pushNamedAndRemoveUntil('/home', (route) => false);
        }
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'An error occurred. Please check your credentials.';
      if (e.code == 'user-not-found' || e.code == 'wrong-password') {
        errorMessage = 'Incorrect email or password. Please try again.';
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
    } catch (e) {
        if (mounted) {
            setState(() => _isLoading = false);
            messenger.showSnackBar(SnackBar(content: Text('An error occurred during Google Sign-In: $e')));
        }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
                    'Welcome back!',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 30,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _buildInputField('Enter your email', _emailController),
                const SizedBox(height: 16),
                _buildPasswordField(),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(context, '/forget_password');
                    },
                    child: const Text(
                      'Forgot password ?',
                      style: TextStyle(
                        color: Color(0xFF454343),
                        fontSize: 12,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w400,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildLoginButton(),
                const SizedBox(height: 16),
                _buildGoogleLoginButton(),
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

  Widget _buildPasswordField() {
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
              controller: _passwordController,
              obscureText: _isPasswordHidden,
              decoration: const InputDecoration(
                hintText: 'Password',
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
            onPressed: () {
              setState(() {
                _isPasswordHidden = !_isPasswordHidden;
              });
            },
            icon: Image.asset(
              _isPasswordHidden ? 'lib/assets/eye_icon.png' : 'lib/assets/hide_eye_icon.png',
              width: 20,
              height: 20,
              fit: BoxFit.contain,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginButton() {
    return GestureDetector(
      onTap: _login,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: const Color(0xFFDB944B),
          borderRadius: BorderRadius.circular(15),
        ),
        alignment: Alignment.center,
        child: const Text(
          'Login',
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

  Widget _buildGoogleLoginButton() {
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
              'Login with Google',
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
