import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ---------- Constants ----------
const kPrimaryColor = Color(0xFFDB944B);
const kCardBackground = Color(0xFFF2E4DA);
const kFieldBackground = Color(0xFFFCFCFC);
const kTextColor = Color(0xFF292929);
const kHintColor = Color(0xFF9B9B9B);
const kDividerColor = Color(0xFF454343);

const buttonTextStyle = TextStyle(
  color: Colors.white,
  fontSize: 16,
  fontWeight: FontWeight.w500,
  fontFamily: 'Inter',
);

final filledBtn = ElevatedButton.styleFrom(
  backgroundColor: kPrimaryColor,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  padding: const EdgeInsets.symmetric(vertical: 12),
  minimumSize: const Size(0, 50), // Set a good default height
);

const labelStyle = TextStyle(
  color: kPrimaryColor,
  fontSize: 15,
  fontFamily: 'Inter',
  fontWeight: FontWeight.w600,
);

const hintStyle = TextStyle(
  color: kHintColor,
  fontSize: 15,
  fontWeight: FontWeight.w400,
  fontFamily: 'Inter',
);

const fieldTextStyle = TextStyle(
  color: kTextColor,
  fontSize: 15,
  fontWeight: FontWeight.w400,
  fontFamily: 'Inter',
);

InputDecoration styledInputDecoration(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: hintStyle,
      filled: true,
      fillColor: kFieldBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kPrimaryColor, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kPrimaryColor, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: kPrimaryColor, width: 2),
      ),
    );

// ---------- Styled Widgets ----------
class StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final List<TextInputFormatter>? inputFormatters;

  const StyledTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 43.0,
      child: TextField(
        controller: controller,
        style: fieldTextStyle,
        decoration: styledInputDecoration(hint),
        inputFormatters: inputFormatters,
      ),
    );
  }
}

class StyledNumberField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;

  const StyledNumberField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 43.0,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        keyboardType: TextInputType.number,
        style: fieldTextStyle,
        decoration: styledInputDecoration(hint),
        inputFormatters: inputFormatters,
      ),
    );
  }
}

class StyledLabel extends StatelessWidget {
  final String text;
  const StyledLabel({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: labelStyle);
  }
}

class StyledDivider extends StatelessWidget {
  const StyledDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Divider(color: kDividerColor, thickness: 1);
  }
}

class StyledTotalRow extends StatelessWidget {
  final double amount;
  const StyledTotalRow({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text("TOTAL AMOUNT :",
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: kDividerColor)),
        const Spacer(),
        Text("₹${amount.toStringAsFixed(2)}",
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: kDividerColor)),
      ],
    );
  }
}

class StyledActionButton extends StatelessWidget {
  final String label;
  final String iconAsset;
  final VoidCallback onPressed;

  const StyledActionButton(
      {super.key,
      required this.label,
      required this.iconAsset,
      required this.onPressed});

  @override
  Widget build(BuildContext context) {
    // **FIX:** Removed the incorrect `Expanded` widget from here.
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Image.asset(iconAsset, width: 20),
      label: Text(label, style: buttonTextStyle),
      style: filledBtn,
    );
  }
}
