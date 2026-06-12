import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/widgets/app_back_button.dart';
import 'package:agrivault/widgets/logo_header.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();
  final _authService = AuthService();

  bool _isPasswordHidden = true;
  bool _isLoading = false;

  late AnimationController _entranceController;
  late Animation<double> _headerFade;
  late Animation<double> _field1Fade;
  late Animation<Offset> _field1Slide;
  late Animation<double> _field2Fade;
  late Animation<Offset> _field2Slide;
  late Animation<double> _actionsFade;
  late Animation<Offset> _actionsSlide;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _headerFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );
    _field1Fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.15, 0.50, curve: Curves.easeOut),
      ),
    );
    _field1Slide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.15, 0.50, curve: Curves.easeOut),
      ),
    );
    _field2Fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.25, 0.60, curve: Curves.easeOut),
      ),
    );
    _field2Slide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.25, 0.60, curve: Curves.easeOut),
      ),
    );
    _actionsFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.45, 0.85, curve: Curves.easeOut),
      ),
    );
    _actionsSlide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.45, 0.85, curve: Curves.easeOut),
      ),
    );

    _entranceController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Please enter your email and password.')));
      return;
    }
    if (!email.toLowerCase().endsWith('@gmail.com')) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Please use a Gmail address to log in.')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final cred = await _authService.signInWithEmailAndPassword(email, password);
      if (cred != null) {
        if (!cred.user!.emailVerified) {
          await _authService.signOut();
          messenger.showSnackBar(const SnackBar(
              content: Text('Please verify your email before logging in.')));
        } else {
          navigator.pushNamedAndRemoveUntil('/home', (r) => false);
        }
      }
    } on FirebaseAuthException catch (e) {
      final msg = (e.code == 'user-not-found' || e.code == 'wrong-password')
          ? 'Incorrect email or password.'
          : 'Login failed. Please try again.';
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loginWithGoogle() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final cred = await _authService.signInWithGoogle();
      if (cred != null) {
        navigator.pushNamedAndRemoveUntil('/home', (r) => false);
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(
            const SnackBar(content: Text('Google Sign-In failed. Try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: AppBackButton(),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 28.0),
                children: [
                  const SizedBox(height: 20),
                  FadeTransition(
                    opacity: _headerFade,
                    child: const LogoHeader(),
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: _headerFade,
                    child: Text(
                      'Welcome back',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  SlideTransition(
                    position: _field1Slide,
                    child: FadeTransition(
                      opacity: _field1Fade,
                      child: _AuthField(
                        controller: _emailController,
                        hint: 'Gmail address',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _passwordFocus.requestFocus(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SlideTransition(
                    position: _field2Slide,
                    child: FadeTransition(
                      opacity: _field2Fade,
                      child: _AuthPasswordField(
                        controller: _passwordController,
                        focusNode: _passwordFocus,
                        isHidden: _isPasswordHidden,
                        onToggle: () =>
                            setState(() => _isPasswordHidden = !_isPasswordHidden),
                        onSubmitted: (_) => _login(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SlideTransition(
                    position: _field2Slide,
                    child: FadeTransition(
                      opacity: _field2Fade,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: () =>
                              Navigator.pushNamed(context, '/forget_password'),
                          child: Text(
                            'Forgot password?',
                            style: GoogleFonts.inter(
                              color: kPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  SlideTransition(
                    position: _actionsSlide,
                    child: FadeTransition(
                      opacity: _actionsFade,
                      child: _isLoading
                          ? const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child:
                                    CircularProgressIndicator(color: kPrimary),
                              ),
                            )
                          : Column(
                              children: [
                                _AuthPrimaryButton(
                                    label: 'Login', onTap: _login),
                                const SizedBox(height: 12),
                                _AuthGoogleButton(
                                    label: 'Sign in with Google',
                                    onTap: _loginWithGoogle),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  FadeTransition(
                    opacity: _actionsFade,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          "Don't have an account? ",
                          style: GoogleFonts.inter(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                            fontSize: 13.5,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/register'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Text(
                              'Register',
                              style: GoogleFonts.inter(
                                color: kPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// Shared auth form widgets
// ─────────────────────────────────────────

class _AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  const _AuthField({
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : kPrimary.withValues(alpha: 0.22),
        ),
        boxShadow: [
          if (!isDark)
            const BoxShadow(
                color: Color(0x0D000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      alignment: Alignment.centerLeft,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: hint,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          hintStyle: GoogleFonts.inter(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.38),
            fontSize: 14.5,
          ),
        ),
        style: GoogleFonts.inter(
            fontSize: 14.5, color: theme.colorScheme.onSurface),
      ),
    );
  }
}

class _AuthPasswordField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool isHidden;
  final VoidCallback onToggle;
  final ValueChanged<String>? onSubmitted;

  const _AuthPasswordField({
    required this.controller,
    this.focusNode,
    required this.isHidden,
    required this.onToggle,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : kPrimary.withValues(alpha: 0.22),
        ),
        boxShadow: [
          if (!isDark)
            const BoxShadow(
                color: Color(0x0D000000), blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      padding: const EdgeInsets.only(left: 18),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              obscureText: isHidden,
              textInputAction: TextInputAction.done,
              onSubmitted: onSubmitted,
              decoration: InputDecoration(
                hintText: 'Password',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintStyle: GoogleFonts.inter(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.38),
                  fontSize: 14.5,
                ),
              ),
              style: GoogleFonts.inter(
                  fontSize: 14.5, color: theme.colorScheme.onSurface),
            ),
          ),
          IconButton(
            onPressed: onToggle,
            icon: Icon(
              isHidden
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: kPrimary,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthPrimaryButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const _AuthPrimaryButton({required this.label, required this.onTap});

  @override
  State<_AuthPrimaryButton> createState() => _AuthPrimaryButtonState();
}

class _AuthPrimaryButtonState extends State<_AuthPrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kPrimary, kPrimaryDeep],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [kShadowLg],
          ),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: Center(
              child: Text(
                widget.label,
                style: GoogleFonts.inter(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthGoogleButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _AuthGoogleButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: theme.cardColor,
          side: BorderSide(
              color: theme.dividerColor.withValues(alpha: 0.45), width: 1.2),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('lib/assets/google_icon.png',
                width: 20, height: 20, fit: BoxFit.contain),
            const SizedBox(width: 10),
            Text(
              label,
              style: GoogleFonts.inter(
                color: theme.colorScheme.onSurface,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
