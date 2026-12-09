import 'package:agrivault/utils/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

InputDecoration styledInputDecoration(BuildContext context, String hint) {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.38),
      fontSize: 14.5,
    ),
    filled: true,
    fillColor: theme.cardColor,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : kPrimary.withValues(alpha: 0.22),
          width: 1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : kPrimary.withValues(alpha: 0.22),
          width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: kPrimary, width: 1.8),
    ),
  );
}

class StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;

  const StyledTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.inputFormatters,
    this.textInputAction,
    this.onSubmitted,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      style: GoogleFonts.inter(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 15,
      ),
      decoration: styledInputDecoration(context, hint),
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
    );
  }
}

class StyledNumberField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;

  const StyledNumberField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.inputFormatters,
    this.textInputAction,
    this.onSubmitted,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: GoogleFonts.inter(
        color: Theme.of(context).colorScheme.onSurface,
        fontSize: 15,
      ),
      decoration: styledInputDecoration(context, hint),
      inputFormatters: inputFormatters,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
    );
  }
}

class StyledLabel extends StatelessWidget {
  final String text;
  const StyledLabel({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.inter(
        color: kPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );
  }
}

/// A full-bleed amber gradient divider line.
class StyledDivider extends StatelessWidget {
  const StyledDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1.5,
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [kPrimary, Colors.transparent],
          stops: [0.0, 1.0],
        ),
      ),
    );
  }
}

/// Total amount row with amber value and animated count-up.
class StyledTotalRow extends StatelessWidget {
  final double amount;
  final String label;
  const StyledTotalRow({
    super.key,
    required this.amount,
    this.label = 'TOTAL AMOUNT',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.50),
            ),
          ),
        ),
        const SizedBox(width: 8),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: amount),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return Text(
              '₹${value.toStringAsFixed(2)}',
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: kPrimary,
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Primary action button with amber gradient and scale press effect.
class StyledActionButton extends StatefulWidget {
  final String label;
  final String iconAsset;
  final VoidCallback onPressed;
  final bool isLoading;

  const StyledActionButton({
    super.key,
    required this.label,
    required this.iconAsset,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  State<StyledActionButton> createState() => _StyledActionButtonState();
}

class _StyledActionButtonState extends State<StyledActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.isLoading ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.isLoading
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onPressed();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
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
            height: 54,
            child: widget.isLoading
                ? const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.2,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(widget.iconAsset, width: 20, color: Colors.white),
                      const SizedBox(width: 10),
                      Text(
                        widget.label,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
