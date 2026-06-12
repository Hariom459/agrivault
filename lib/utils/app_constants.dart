import 'package:flutter/material.dart';

/// Shared brand and color constants for AgriVault.
const kPrimary = Color(0xFFDB944B);
const kPrimaryDeep = Color(0xFFC1793B);
const kTextDark = Color(0xFF0A0A0A);

/// Status colors
const kSuccessGreen = Color(0xFF3DAA6D);
const kDangerRed = Color(0xFFE05555);

/// Shadow tokens — use in BoxDecoration.boxShadow lists
const kShadowSm = BoxShadow(
  color: Color(0x0D000000),
  blurRadius: 4,
  offset: Offset(0, 2),
);
const kShadowMd = BoxShadow(
  color: Color(0x14000000),
  blurRadius: 8,
  offset: Offset(0, 4),
);
const kShadowLg = BoxShadow(
  color: Color(0x1ADB944B), // amber-tinted glow
  blurRadius: 16,
  offset: Offset(0, 6),
);

/// Gradient helpers
const kPrimaryGradient = LinearGradient(
  colors: [kPrimary, kPrimaryDeep],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

