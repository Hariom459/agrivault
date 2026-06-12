import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:agrivault/utils/app_constants.dart';
import 'package:agrivault/widgets/logo_header.dart';

class FirstPage extends StatefulWidget {
  const FirstPage({super.key});

  @override
  State<FirstPage> createState() => _FirstPageState();
}

class _FirstPageState extends State<FirstPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _logoFade;
  late Animation<Offset> _logoSlide;
  late Animation<double> _btn1Fade;
  late Animation<Offset> _btn1Slide;
  late Animation<double> _btn2Fade;
  late Animation<Offset> _btn2Slide;
  late Animation<double> _footerFade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    // Logo: fade+slide from above (0–45%)
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      ),
    );
    _logoSlide = Tween<Offset>(
      begin: const Offset(0, -0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      ),
    );

    // Login button: fade+slide up (45–78%)
    _btn1Fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.45, 0.78, curve: Curves.easeOut),
      ),
    );
    _btn1Slide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.45, 0.78, curve: Curves.easeOut),
      ),
    );

    // Register button: fade+slide up (55–90%)
    _btn2Fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 0.90, curve: Curves.easeOut),
      ),
    );
    _btn2Slide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.55, 0.90, curve: Curves.easeOut),
      ),
    );

    // Footer hint — last to appear (75–100%)
    _footerFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: _LandingBody(
        logoFade: _logoFade,
        logoSlide: _logoSlide,
        btn1Fade: _btn1Fade,
        btn1Slide: _btn1Slide,
        btn2Fade: _btn2Fade,
        btn2Slide: _btn2Slide,
        footerFade: _footerFade,
      ),
    );
  }
}

class _LandingBody extends StatelessWidget {
  final Animation<double> logoFade;
  final Animation<Offset> logoSlide;
  final Animation<double> btn1Fade;
  final Animation<Offset> btn1Slide;
  final Animation<double> btn2Fade;
  final Animation<Offset> btn2Slide;
  final Animation<double> footerFade;

  const _LandingBody({
    required this.logoFade,
    required this.logoSlide,
    required this.btn1Fade,
    required this.btn1Slide,
    required this.btn2Fade,
    required this.btn2Slide,
    required this.footerFade,
  });

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Background grain image
        const DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage('lib/assets/grain.png'),
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
        ),

        // Richer gradient vignette — floating island effect
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                bg,
                bg.withValues(alpha: 0.90),
                bg.withValues(alpha: 0.06),
                bg.withValues(alpha: 0.06),
                bg.withValues(alpha: 0.94),
                bg,
              ],
              stops: const [0.0, 0.25, 0.42, 0.58, 0.80, 1.0],
            ),
          ),
        ),

        // Content
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30.0),
            child: Column(
              children: [
                const Spacer(flex: 3),

                // Logo + tagline
                SlideTransition(
                  position: logoSlide,
                  child: FadeTransition(
                    opacity: logoFade,
                    child: const LogoHeader(),
                  ),
                ),

                const Spacer(flex: 5),

                // Login button
                SlideTransition(
                  position: btn1Slide,
                  child: FadeTransition(
                    opacity: btn1Fade,
                    child: _LandingButton(
                      label: 'Login',
                      icon: Icons.login_rounded,
                      onTap: () => Navigator.pushNamed(context, '/login'),
                      filled: true,
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Create Account button
                SlideTransition(
                  position: btn2Slide,
                  child: FadeTransition(
                    opacity: btn2Fade,
                    child: _LandingButton(
                      label: 'Create Account',
                      icon: Icons.person_add_rounded,
                      onTap: () => Navigator.pushNamed(context, '/register'),
                      filled: false,
                      isDark: isDark,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Footer security hint
                FadeTransition(
                  opacity: footerFade,
                  child: Text(
                    'Secure · Private · Offline-ready',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.35),
                      letterSpacing: 0.4,
                    ),
                  ),
                ),

                const Spacer(flex: 2),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LandingButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;
  final bool isDark;

  const _LandingButton({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.filled,
    this.isDark = false,
  });

  @override
  State<_LandingButton> createState() => _LandingButtonState();
}

class _LandingButtonState extends State<_LandingButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final fg = widget.filled
        ? Colors.white
        : Theme.of(context).colorScheme.onSurface;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: widget.filled
              // Gradient amber button
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kPrimary, kPrimaryDeep],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [kShadowLg],
                  ),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.icon, color: fg, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          widget.label,
                          style: GoogleFonts.inter(
                            color: fg,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              // Glass outline button
              : Material(
                  color: isDark
                      ? const Color(0xFF3A3330).withValues(alpha: 0.92)
                      : Colors.white.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: kPrimary.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(widget.icon, color: fg.withValues(alpha: 0.7), size: 18),
                          const SizedBox(width: 8),
                          Text(
                            widget.label,
                            style: GoogleFonts.inter(
                              color: fg,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
