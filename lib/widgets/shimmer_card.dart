import 'package:flutter/material.dart';

/// A shimmer skeleton placeholder used while data is loading.
///
/// Renders a rounded rectangle that pulses between two warm tones,
/// replacing generic CircularProgressIndicator in list contexts.
class ShimmerCard extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;

  const ShimmerCard({
    super.key,
    this.height = 72,
    this.width,
    this.radius = 12,
  });

  @override
  State<ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final baseColor = isDark
        ? const Color(0xFF2A2420)
        : const Color(0xFFF1E4D9);
    final highlightColor = isDark
        ? const Color(0xFF3A3028)
        : const Color(0xFFFFFBF7);

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        return Container(
          height: widget.height,
          width: widget.width ?? double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            color: Color.lerp(baseColor, highlightColor, _anim.value),
          ),
        );
      },
    );
  }
}

/// A column of [count] shimmer cards with [spacing] between them.
class ShimmerList extends StatelessWidget {
  final int count;
  final double cardHeight;
  final double spacing;

  const ShimmerList({
    super.key,
    this.count = 3,
    this.cardHeight = 72,
    this.spacing = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(count, (i) {
        return Padding(
          padding: EdgeInsets.only(bottom: i < count - 1 ? spacing : 0),
          child: ShimmerCard(height: cardHeight),
        );
      }),
    );
  }
}
