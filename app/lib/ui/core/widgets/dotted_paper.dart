import 'package:flutter/material.dart';

// Fundo de papel com pontinhos a cada 12 px, como no design
class DottedPaper extends StatelessWidget {
  const DottedPaper({
    super.key,
    required this.color,
    required this.dotColor,
    required this.child,
    this.borderRadius,
  });

  final Color color;
  final Color dotColor;
  final Widget child;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color, borderRadius: borderRadius),
      child: ClipRRect(
        borderRadius: borderRadius ?? BorderRadius.zero,
        child: RepaintBoundary(
          child: CustomPaint(painter: _DotsPainter(dotColor), child: child),
        ),
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter(this.color);

  final Color color;

  static const _spacing = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = _spacing / 2; y < size.height; y += _spacing) {
      for (var x = _spacing / 2; x < size.width; x += _spacing) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) => oldDelegate.color != color;
}
