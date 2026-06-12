import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Core palette ────────────────────────────────────────
  static const primary = Color(0xFFDB944B);
  static const primaryDeep = Color(0xFFC1793B);
  static const lightBackground = Color(0xFFF1E4D9);
  static const lightSurface = Color(0xFFFFFBF7);
  static const lightCard = Colors.white;
  static const darkBackground = Color(0xFF1F1B18);
  static const darkSurface = Color(0xFF2A2420);
  static const darkCard = Color(0xFF332B25);

  // ── Public theme builders ────────────────────────────────
  static ThemeData light() {
    return _base(
      brightness: Brightness.light,
      background: lightBackground,
      surface: lightSurface,
      card: lightCard,
      text: const Color(0xFF292929),
    );
  }

  static ThemeData dark() {
    return _base(
      brightness: Brightness.dark,
      background: darkBackground,
      surface: darkSurface,
      card: darkCard,
      text: const Color(0xFFF6EEE8),
    );
  }

  // ── Private base builder ─────────────────────────────────
  static ThemeData _base({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color card,
    required Color text,
  }) {
    final isDark = brightness == Brightness.dark;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      primary: primary,
      surface: surface,
    );

    final baseTextTheme = isDark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;

    return ThemeData(
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      cardColor: card,
      useMaterial3: true,
      splashFactory: InkSparkle.splashFactory,

      // ── Typography ──────────────────────────────────────
      textTheme: GoogleFonts.interTextTheme(baseTextTheme).apply(
        bodyColor: text,
        displayColor: text,
      ),

      // ── Page transitions ────────────────────────────────
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
        },
      ),

      // ── AppBar ──────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: text,
        elevation: 0,
        centerTitle: true,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.inter(
          color: text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),

      // ── Cards — layered depth system ────────────────────
      // Light: white bg, amber border @ 18 % opacity, subtle shadow
      // Dark : darkCard bg, white border @ 7 % opacity, no shadow
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.07)
                : primary.withValues(alpha: 0.18),
            width: 1,
          ),
        ),
        margin: EdgeInsets.zero,
      ),

      // ── Input fields ────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : primary.withValues(alpha: 0.22),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.10)
                : primary.withValues(alpha: 0.22),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 1.8),
        ),
        hintStyle: GoogleFonts.inter(
          fontSize: 14.5,
          color: text.withValues(alpha: 0.38),
        ),
      ),

      // ── Elevated button — gradient via DecoratedBox wrapper ──
      // (Flutter ElevatedButton doesn't support gradients natively;
      //  the gradient is applied directly in GradientButton widget.)
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ── FAB ─────────────────────────────────────────────
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      // ── Bottom sheet ─────────────────────────────────────
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
        dragHandleColor: text.withValues(alpha: 0.18),
        dragHandleSize: const Size(40, 4),
      ),

      // ── Snack bar ────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        backgroundColor:
            isDark ? darkCard : const Color(0xFF3C3836),
        contentTextStyle: GoogleFonts.inter(
          color: Colors.white,
          fontSize: 14,
        ),
      ),

      // ── Dialogs ──────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),

      // ── Chips ────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: primary.withValues(alpha: 0.10),
        selectedColor: primary.withValues(alpha: 0.20),
        labelStyle: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: primary,
        ),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),

      // ── Dividers ─────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color: isDark
            ? Colors.white.withValues(alpha: 0.08)
            : primary.withValues(alpha: 0.12),
        thickness: 1,
        space: 1,
      ),
    );
  }
}
