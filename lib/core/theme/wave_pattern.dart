import 'package:material_ui/material_ui.dart';

/// Subtle flowing wave lines used on dark hero cards.
class KalaWaveBackground extends StatelessWidget {
  const KalaWaveBackground({
    super.key,
    required this.child,
    this.color = const Color(0xFF111418),
    this.borderRadius = const BorderRadius.all(Radius.circular(26)),
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final Color color;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: Container(
        decoration: BoxDecoration(color: color),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _WaveLinePainter(),
            child: Padding(
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _WaveLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (var i = 0; i < 8; i++) {
      final yOffset = size.height * (0.18 + i * 0.1);
      final path = Path()
        ..moveTo(-20, yOffset + 24)
        ..cubicTo(
          size.width * 0.3,
          yOffset - 32,
          size.width * 0.65,
          yOffset + 42,
          size.width + 20,
          yOffset - 16,
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
