import 'package:flutter/material.dart';

class SkeletonCard extends StatefulWidget {
  const SkeletonCard({super.key});

  @override
  State<SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<SkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? const Color(0xFF1F2D29) : Colors.grey.shade200;
    final highlightColor =
        isDark ? const Color(0xFF2B3E38) : Colors.grey.shade100;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(baseColor, highlightColor, _controller.value)!;
        Widget block({double? width, double height = 12, double radius = 6}) {
          return Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(radius),
            ),
          );
        }

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    block(width: 110, height: 11),
                    const Spacer(),
                    block(width: 68, height: 20, radius: 10),
                  ],
                ),
                const SizedBox(height: 12),
                block(height: 16),
                const SizedBox(height: 6),
                block(width: 240, height: 16),
                const SizedBox(height: 10),
                block(width: 180, height: 11),
                const SizedBox(height: 12),
                block(height: 11),
                const SizedBox(height: 5),
                block(height: 11),
                const SizedBox(height: 5),
                block(width: 210, height: 11),
              ],
            ),
          ),
        );
      },
    );
  }
}
