import 'package:agrivault/services/auth_service.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/widgets/app_back_button.dart';
import 'package:agrivault/widgets/logo_header.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  final _authService = AuthService();

  bool _isPasswordHidden = true;
  bool _isConfirmHidden = true;
  bool _isLoading = false;

  late AnimationController _entranceController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  /// Returns a fade animation for the given interval.
  Animation<double> _fade(double begin, double end) {
    return Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Interval(begin, end, curve: Curves.easeOut),
      ),
    );
  }

  /// Returns a slide animation for the given interval.
  Animation<Offset> _slide(double begin, double end) {
    return Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Interval(begin, end, curve: Curves.easeOut),
      ),
    );
  }

  Future<void> _register() async {
    if (!mounted) return;
    FocusScope.of(context).unfocus();

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirm = _confirmController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Please fill in all fields.')));
      return;
    }
    if (!email.toLowerCase().endsWith('@gmail.com')) {
      messenger.showSnackBar(const SnackBar(
          content: Text('Please use a Gmail address to register.')));
      return;
    }
    if (password != confirm) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Passwords do not match.')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final cred =
          await _authService.registerWithEmailAndPassword(email, password);
      if (cred != null) {
        await cred.user?.updateDisplayName(name);
        await _authService.signOut();
        messenger.showSnackBar(const SnackBar(
          content: Text(
              'Account created! Check your email to verify, then log in.'),
          duration: Duration(seconds: 5),
        ));
        navigator.pushReplacementNamed('/login');
      }
    } on FirebaseAuthException catch (e) {
      final msg = e.code == 'email-already-in-use'
          ? 'This email is already registered. Try logging in.'
          : e.code == 'weak-password'
              ? 'Password is too weak. Use at least 6 characters.'
              : 'Registration failed. Please try again.';
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _continueWithGoogle() async {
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
    } on FirebaseAuthException {
      if (mounted) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(const SnackBar(
            content: Text('This account already exists. Please log in.')));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        messenger.showSnackBar(SnackBar(content: Text(e.toString())));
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
                    opacity: _fade(0.0, 0.30),
                    child: const LogoHeader(),
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: _fade(0.05, 0.35),
                    child: Text(
                      'Create account',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  // Name field
                  SlideTransition(
                    position: _slide(0.10, 0.40),
                    child: FadeTransition(
                      opacity: _fade(0.10, 0.40),
                      child: _Field(
                        controller: _nameController,
                        hint: 'Full name',
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _emailFocus.requestFocus(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Email field
                  SlideTransition(
                    position: _slide(0.18, 0.48),
                    child: FadeTransition(
                      opacity: _fade(0.18, 0.48),
                      child: _Field(
                        controller: _emailController,
                        hint: 'Gmail address',
                        focusNode: _emailFocus,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _passwordFocus.requestFocus(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Password field
                  SlideTransition(
                    position: _slide(0.26, 0.56),
                    child: FadeTransition(
                      opacity: _fade(0.26, 0.56),
                      child: _PasswordField(
                        controller: _passwordController,
                        focusNode: _passwordFocus,
                        hint: 'Password',
                        isHidden: _isPasswordHidden,
                        onToggle: () =>
                            setState(() => _isPasswordHidden = !_isPasswordHidden),
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _confirmFocus.requestFocus(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Confirm password field
                  SlideTransition(
                    position: _slide(0.34, 0.64),
                    child: FadeTransition(
                      opacity: _fade(0.34, 0.64),
                      child: _PasswordField(
                        controller: _confirmController,
                        focusNode: _confirmFocus,
                        hint: 'Confirm password',
                        isHidden: _isConfirmHidden,
                        onToggle: () =>
                            setState(() => _isConfirmHidden = !_isConfirmHidden),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _register(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  // Actions
                  SlideTransition(
                    position: _slide(0.50, 0.82),
                    child: FadeTransition(
                      opacity: _fade(0.50, 0.82),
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
                                _PrimaryBtn(
                                    label: 'Create Account',
                                    onTap: _register),
                                const SizedBox(height: 12),
                                _GoogleBtn(
                                    label: 'Continue with Google',
                                    onTap: _continueWithGoogle),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  FadeTransition(
                    opacity: _fade(0.60, 0.90),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Already have an account? ',
                          style: GoogleFonts.inter(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.55),
                            fontSize: 13.5,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/login'),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4.0),
                            child: Text(
                              'Login',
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
// Local form widgets
// ─────────────────────────────────────────

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final FocusNode? focusNode;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  const _Field({
    required this.controller,
    required this.hint,
    this.focusNode,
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
        focusNode: focusNode,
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

class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final bool isHidden;
  final VoidCallback onToggle;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  const _PasswordField({
    required this.controller,
    this.focusNode,
    required this.hint,
    required this.isHidden,
    required this.onToggle,
    this.textInputAction = TextInputAction.done,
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

class _PrimaryBtn extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _PrimaryBtn({required this.label, required this.onTap});

  @override
  State<_PrimaryBtn> createState() => _PrimaryBtnState();
}

class _PrimaryBtnState extends State<_PrimaryBtn> {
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

class _GoogleBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _GoogleBtn({required this.label, required this.onTap});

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
            Text(label,
                style: GoogleFonts.inter(
                  color: theme.colorScheme.onSurface,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                )),
          ],
        ),
      ),
    );
  }
}
