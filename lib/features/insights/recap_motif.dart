import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'monthly_report.dart';

class RecapMotif extends StatelessWidget {
  const RecapMotif({
    super.key,
    required this.style,
    this.progress,
    this.anchorRight = 43.5,
  });

  final RecapStyle style;

  /// When provided, the motif follows the recap card's badge while the card
  /// morphs between compact and expanded states. When null, it is used as a
  /// full-bleed backdrop.
  final double? progress;
  final double anchorRight;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _RecapMotifPainter(style, progress, anchorRight),
        size: Size.infinite,
      ),
    );
  }
}

class _RecapMotifPainter extends CustomPainter {
  _RecapMotifPainter(this.style, this.progress, this.anchorRight);

  final RecapStyle style;
  final double? progress;
  final double anchorRight;

  static const _motifSize = Size(138, 84);
  static const _motifAnchor = Offset(94, 42);

  Color _accent(int index) {
    return style.accents[index % style.accents.length];
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final double scale;
    final double originX;
    final double originY;
    if (progress == null) {
      final cover = math.max(
        size.width / _motifSize.width,
        size.height / _motifSize.height,
      );
      scale = cover;
      originX = size.width - _motifSize.width * scale;
      originY = (size.height - _motifSize.height * scale) / 2;
    } else {
      final t = progress!.clamp(0.0, 1.0);
      scale = lerpDouble(1, 1.25, t)!;
      originX = size.width - anchorRight - _motifAnchor.dx * scale;
      originY = size.height / 2 - _motifAnchor.dy * scale;
    }

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(originX, originY);
    canvas.scale(scale);
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        Offset.zero & _motifSize,
        const Radius.circular(16),
      ),
    );

    switch (style.motif) {
      case RecapMotifKind.rings:
        _paintRings(canvas);
      case RecapMotifKind.arcs:
        _paintArcs(canvas);
      case RecapMotifKind.sunburst:
        _paintSunburst(canvas);
      case RecapMotifKind.chevrons:
        _paintChevrons(canvas);
    }
    canvas.restore();
  }

  void _paintRings(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter;

    final paths = <Path>[
      Path()
        ..moveTo(164.716, 7.49672)
        ..cubicTo(174.495, 26.6882, 152.104, 57.6936, 114.706, 76.7493)
        ..cubicTo(77.3068, 95.8049, 39.0621, 95.6948, 29.2835, 76.5033)
        ..cubicTo(19.505, 57.3118, 41.8956, 26.3064, 79.2944, 7.25075)
        ..cubicTo(116.693, -11.8049, 154.938, -11.6948, 164.716, 7.49672)
        ..close(),
      Path()
        ..moveTo(154.024, 12.9446)
        ..cubicTo(162.549, 29.6756, 143.929, 56.2474, 112.436, 72.2942)
        ..cubicTo(80.942, 88.3411, 48.5005, 87.7864, 39.9756, 71.0554)
        ..cubicTo(31.4507, 54.3244, 50.0706, 27.7526, 81.5643, 11.7058)
        ..cubicTo(113.058, -4.34107, 145.5, -3.78643, 154.024, 12.9446)
        ..close(),
      Path()
        ..moveTo(143.332, 18.3925)
        ..cubicTo(150.604, 32.6631, 135.754, 54.8011, 110.166, 67.8392)
        ..cubicTo(84.5771, 80.8773, 57.9389, 79.8781, 50.6677, 65.6075)
        ..cubicTo(43.3964, 51.3369, 58.2456, 29.1989, 83.8343, 16.1608)
        ..cubicTo(109.423, 3.12275, 136.061, 4.12191, 143.332, 18.3925)
        ..close(),
      Path()
        ..moveTo(132.64, 23.8404)
        ..cubicTo(138.658, 35.6505, 127.579, 53.3549, 107.896, 63.3842)
        ..cubicTo(88.2122, 73.4134, 67.3773, 71.9698, 61.3597, 60.1596)
        ..cubicTo(55.3422, 48.3495, 66.4207, 30.6451, 86.1042, 20.6158)
        ..cubicTo(105.788, 10.5866, 126.623, 12.0302, 132.64, 23.8404)
        ..close(),
      Path()
        ..moveTo(121.948, 29.2883)
        ..cubicTo(126.712, 38.638, 119.404, 51.9086, 105.626, 58.9291)
        ..cubicTo(91.8473, 65.9496, 76.8157, 64.0614, 72.0518, 54.7117)
        ..cubicTo(67.2879, 45.362, 74.5957, 32.0914, 88.3742, 25.0709)
        ..cubicTo(102.153, 18.0504, 117.184, 19.9386, 121.948, 29.2883)
        ..close(),
    ];

    for (var i = 0; i < paths.length; i++) {
      paint.color = _accent(i.isEven ? 0 : 1);
      canvas.drawPath(paths[i], paint);
    }
  }

  void _paintArcs(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.butt;
    for (var i = 0; i < 7; i++) {
      final startX = 38.0 + i * 15.0;
      final path = Path()
        ..moveTo(startX, -9)
        ..cubicTo(startX + 56, 25, startX + 53.3333, 59.6667, startX - 8, 95);
      paint.color = _accent(i == 1 || i == 4 ? 1 : 0);
      canvas.drawPath(path, paint);
    }
  }

  void _paintSunburst(Canvas canvas) {
    const center = Offset(94, 42);
    const rays = <(Offset, Offset)>[
      (Offset(82, -45), Offset(108, -45)),
      (Offset(127.108, -39.3442), Offset(149.624, -26.3442)),
      (Offset(163.344, -11.8923), Offset(176.344, 10.6244)),
      (Offset(181, 30), Offset(181, 56)),
      (Offset(175.344, 75.1077), Offset(162.344, 97.6244)),
      (Offset(147.892, 111.344), Offset(125.376, 124.344)),
      (Offset(106, 129), Offset(80, 129)),
      (Offset(60.8923, 123.344), Offset(38.3756, 110.344)),
      (Offset(24.6558, 95.8923), Offset(11.6558, 73.3756)),
      (Offset(7, 54), Offset(7, 28)),
      (Offset(12.6558, 8.8923), Offset(25.6558, -13.6244)),
      (Offset(40.1077, -27.3442), Offset(62.6244, -40.3442)),
    ];
    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < rays.length; i++) {
      final (a, b) = rays[i];
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..close();
      paint.color = _accent(i.isEven ? 0 : 1);
      canvas.drawPath(path, paint);
    }
  }

  void _paintChevrons(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < 7; i++) {
      final x = 22.0 + i * 17.0;
      final path = Path()
        ..moveTo(x, 1)
        ..lineTo(x + 35, 42)
        ..lineTo(x, 83);
      paint.color = _accent(i == 1 || i == 4 ? 1 : 0);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RecapMotifPainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.progress != progress ||
        oldDelegate.anchorRight != anchorRight;
  }
}
