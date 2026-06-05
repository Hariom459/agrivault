import 'package:agrivault/utils/app_constants.dart';
import 'package:flutter/material.dart';

/// A consistent card surface used throughout AgriVault.
///
/// Light mode: white bg, amber border @ 18% opacity, [kShadowSm].
/// Dark mode:  darkCard bg, white border @ 7% opacity, no shadow.
///
/// Use [padding] to add inner spacing. Pass [child] with layout content.
class AgriCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color? overrideColor;
  final List<BoxShadow>? extraShadows;
  final Gradient? gradient;

  const AgriCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 14,
    this.overrideColor,
    this.extraShadows,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : kPrimary.withValues(alpha: 0.18);

    final shadows = isDark
        ? <BoxShadow>[]
        : <BoxShadow>[kShadowSm, ...(extraShadows ?? <BoxShadow>[])];

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? (overrideColor ?? theme.cardColor) : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: shadows,
      ),
      child: child,
    );
  }
}

/// A pressable AgriCard variant with scale animation.
class PressableAgriCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final EdgeInsetsGeometry? padding;
  final double radius;

  const PressableAgriCard({
    super.key,
    required this.child,
    required this.onTap,
    this.padding,
    this.radius = 14,
  });

  @override
  State<PressableAgriCard> createState() => _PressableAgriCardState();
}

class _PressableAgriCardState extends State<PressableAgriCard> {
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
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AgriCard(
          padding: widget.padding,
          radius: widget.radius,
          child: widget.child,
        ),
      ),
    );
  }
}
