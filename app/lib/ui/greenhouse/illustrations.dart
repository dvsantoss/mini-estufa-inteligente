import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/config/app_theme.dart';

// Coordenadas copiadas do SVG do design (viewBox 260x130)
class GreenhouseIllustration extends StatelessWidget {
  const GreenhouseIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 260,
      height: 130,
      child: CustomPaint(painter: _GreenhousePainter()),
    );
  }
}

// Coordenadas copiadas do SVG do design (viewBox 140x150)
class FlowerBranchIllustration extends StatelessWidget {
  const FlowerBranchIllustration({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 140,
      height: 150,
      child: CustomPaint(painter: _FlowerBranchPainter()),
    );
  }
}

double _radians(double degrees) => degrees * math.pi / 180;

Path _polygon(List<Offset> points) => Path()..addPolygon(points, true);

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width;

Paint _fill(Color color) => Paint()..color = color;

// Preenche [area] com linhas paralelas inclinadas (hachura do SVG)
void _hatch(
  Canvas canvas,
  Path area, {
  required double angle,
  required double spacing,
  required double width,
}) {
  final bounds = area.getBounds();
  final reach = bounds.longestSide;
  final paint = _stroke(AppColors.green, width);

  canvas
    ..save()
    ..clipPath(area)
    ..translate(bounds.center.dx, bounds.center.dy)
    ..rotate(_radians(angle));
  for (var x = -reach; x <= reach; x += spacing) {
    canvas.drawLine(Offset(x, -reach), Offset(x, reach), paint);
  }
  canvas.restore();
}

class _GreenhousePainter extends CustomPainter {
  const _GreenhousePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..scale(size.width / 260, size.height / 130);

    canvas.drawCircle(const Offset(70, 30), 17, _fill(AppColors.pink));

    final mountains = [
      (
        _polygon(const [Offset(60, 130), Offset(150, 22), Offset(240, 130)]),
        35.0,
        4.0,
        1.4,
      ),
      (
        _polygon(const [Offset(150, 130), Offset(215, 50), Offset(280, 130)]),
        -30.0,
        6.0,
        1.0,
      ),
      (
        _polygon(const [Offset(10, 130), Offset(75, 70), Offset(140, 130)]),
        -30.0,
        6.0,
        1.0,
      ),
    ];
    for (final (path, angle, spacing, width) in mountains) {
      _hatch(canvas, path, angle: angle, spacing: spacing, width: width);
      canvas.drawPath(path, _stroke(AppColors.green, 1.5));
    }

    final roof = _polygon(const [
      Offset(98, 94),
      Offset(140, 66),
      Offset(182, 94),
    ]);
    const house = Rect.fromLTWH(104, 94, 72, 36);
    final outline = _stroke(AppColors.ink, 2);
    canvas
      ..drawPath(roof, _fill(AppColors.card))
      ..drawPath(roof, outline)
      ..drawRect(house, _fill(AppColors.card))
      ..drawRect(house, outline);

    final frame = _stroke(AppColors.ink, 1.5);
    canvas
      ..drawLine(const Offset(128, 94), const Offset(128, 130), frame)
      ..drawLine(const Offset(152, 94), const Offset(152, 130), frame)
      ..drawLine(const Offset(104, 111), const Offset(176, 111), frame)
      ..drawLine(const Offset(140, 66), const Offset(140, 94), frame);

    final flower = _fill(AppColors.pink);
    canvas
      ..drawCircle(const Offset(116, 124), 4, flower)
      ..drawCircle(const Offset(140, 123), 4, flower)
      ..drawCircle(const Offset(164, 124), 4, flower);
  }

  @override
  bool shouldRepaint(_GreenhousePainter oldDelegate) => false;
}

class _FlowerBranchPainter extends CustomPainter {
  const _FlowerBranchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 140, size.height / 150);

    canvas.drawLine(
      const Offset(140, 12),
      const Offset(60, 150),
      _stroke(AppColors.inkSoft, 2.5),
    );

    const leaves = [
      (Offset(118, 40), 9.0, 24.0, 50.0),
      (Offset(78, 88), 8.0, 22.0, -55.0),
      (Offset(104, 108), 8.0, 22.0, 30.0),
      (Offset(70, 132), 7.0, 18.0, -70.0),
    ];
    for (final (center, rx, ry, angle) in leaves) {
      final transform = Matrix4.translationValues(center.dx, center.dy, 0)
        ..multiply(Matrix4.rotationZ(_radians(angle)));
      final leaf =
          (Path()..addOval(
                Rect.fromCenter(
                  center: Offset.zero,
                  width: rx * 2,
                  height: ry * 2,
                ),
              ))
              .transform(transform.storage);
      _hatch(canvas, leaf, angle: 45, spacing: 3, width: 1.2);
      canvas.drawPath(leaf, _stroke(AppColors.green, 1.4));
    }

    const flowers = [
      (Offset(95, 68), 15.0, Offset(90, 63), 3.5),
      (Offset(120, 76), 12.0, Offset(116, 72), 3.0),
      (Offset(104, 92), 11.0, Offset(100, 88), 2.5),
    ];
    for (final (center, radius, shine, shineRadius) in flowers) {
      canvas
        ..drawCircle(center, radius, _fill(AppColors.pink))
        ..drawCircle(center, radius, _stroke(AppColors.ink, 1.5))
        ..drawCircle(shine, shineRadius, _fill(AppColors.card));
    }

    canvas.drawPath(
      Path()
        ..moveTo(88, 54)
        ..lineTo(95, 53)
        ..lineTo(102, 54),
      _stroke(AppColors.green, 2),
    );
  }

  @override
  bool shouldRepaint(_FlowerBranchPainter oldDelegate) => false;
}
