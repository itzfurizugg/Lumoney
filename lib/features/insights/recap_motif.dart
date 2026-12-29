import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'monthly_report.dart';

class RecapMotif extends StatefulWidget {
  const RecapMotif({
    super.key,
    required this.style,
    this.progress,
    this.anchorRight = 43.5,
    this.energy = 0,
  });

  final RecapStyle style;

  /// When provided, the motif follows the recap card's badge while the card
  /// morphs between compact and expanded states. When null, it is used as a
  /// full-bleed backdrop.
  final double? progress;
  final double anchorRight;

  /// Extra boost from 0 to 1 while the recap card is being pressed.
  final double energy;

  @override
  State<RecapMotif> createState() => _RecapMotifState();
}

class _RecapMotifState extends State<RecapMotif>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _RecapMotifPainter(
              widget.style,
              widget.progress,
              widget.anchorRight,
              phase: _controller.value,
              energy: widget.energy.clamp(0.0, 1.0),
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _RecapMotifPainter extends CustomPainter {
  _RecapMotifPainter(
    this.style,
    this.progress,
    this.anchorRight, {
    required this.phase,
    required this.energy,
  });

  final RecapStyle style;
  final double? progress;
  final double anchorRight;
  final double phase;
  final double energy;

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
      case RecapMotifKind.sunburst:
        _paintSunburst(canvas);
      case RecapMotifKind.chevrons:
        _paintChevrons(canvas);
      case RecapMotifKind.arcs:
        _paintArcs(canvas);
      case RecapMotifKind.waves:
        _paintWaves(canvas);
      case RecapMotifKind.orbits:
        _paintOrbits(canvas);
      case RecapMotifKind.petals:
        _paintPetals(canvas);
      case RecapMotifKind.loops:
        _paintLoops(canvas);
      case RecapMotifKind.spiral:
        _paintSpiral(canvas);
      case RecapMotifKind.zigzags:
        _paintZigzags(canvas);
      case RecapMotifKind.peaks:
        _paintPeaks(canvas);
      case RecapMotifKind.sparkles:
        _paintSparkles(canvas);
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
      final angle = phase * math.pi * 2 + i * 0.12 * math.pi * 2;
      final ripple = math.sin(angle);
      final lift = math.cos(angle);
      paint.color = _accent(i.isEven ? 0 : 1);
      canvas.save();
      canvas.translate(94, 42);
      canvas.scale(1 + ripple * 0.012 + energy * 0.025);
      canvas.translate(-94, -42);
      canvas.translate(
        ripple * (1.4 + energy * 3.0),
        lift * (0.8 + energy * 1.6),
      );
      canvas.drawPath(paths[i], paint);
      canvas.restore();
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
      final angle = phase * math.pi * 2 + i * 0.09 * math.pi * 2;
      paint.color = _accent(i == 1 || i == 4 ? 1 : 0);
      canvas.save();
      canvas.translate(
        math.sin(angle) * (2.4 + energy * 4.0),
        math.cos(angle) * (1.0 + energy * 1.8),
      );
      canvas.drawPath(path, paint);
      canvas.restore();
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
    final wave = math.sin(phase * math.pi * 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(wave * (0.045 + energy * 0.06));
    canvas.scale(1 + wave * 0.02 + energy * 0.05);
    canvas.translate(-center.dx, -center.dy);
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
    canvas.restore();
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
      final angle = phase * math.pi * 2 + i * 0.1 * math.pi * 2;
      paint.color = _accent(i == 1 || i == 4 ? 1 : 0);
      canvas.save();
      canvas.translate(
        math.sin(angle) * (2.2 + energy * 3.6),
        math.cos(angle) * (1.0 + energy * 1.8),
      );
      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  void _paintWaves(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final t = phase * math.pi * 2;
    for (var row = 0; row < 4; row++) {
      final baseY = 12.0 + row * 20.0;
      final angle = t + row * 0.75;
      final amplitude = 6.5 + energy * 2.2;
      final startX = 13.0 + row * 2.5 + (row.isOdd ? 4.0 : 0.0);
      final path = Path();
      for (var x = startX; x <= 156; x += 4) {
        final y = baseY + math.sin(x / 18 + angle) * amplitude;
        if (x == startX) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      paint.color = _accent(row.isEven ? 0 : 1);
      canvas.save();
      canvas.translate(math.cos(angle) * (1.2 + energy * 2.2), 0);
      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  void _paintOrbits(Canvas canvas) {
    const center = Offset(94, 42);
    final t = phase * math.pi * 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..style = PaintingStyle.fill;
    const orbits = <(double, double, double)>[
      (124, 60, -0.35),
      (88, 42, 0.25),
      (52, 24, -0.15),
    ];
    for (var i = 0; i < orbits.length; i++) {
      final (w, h, tilt) = orbits[i];
      final pulse = 1 + math.sin(t + i * 0.9) * (0.025 + energy * 0.03);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(tilt + math.sin(t + i * 0.6) * 0.03);
      canvas.scale(pulse);
      stroke.color = _accent(i.isEven ? 0 : 1);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        stroke,
      );
      final angle = t * (i.isEven ? 1 : -1) + i * 1.3;
      fill.color = _accent(i.isEven ? 1 : 0);
      canvas.drawCircle(
        Offset(math.cos(angle) * w / 2, math.sin(angle) * h / 2),
        5.5 + energy * 2,
        fill,
      );
      canvas.restore();
    }
  }

  void _paintPetals(Canvas canvas) {
    const center = Offset(94, 42);
    final t = phase * math.pi * 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    for (var i = 0; i < 6; i++) {
      final angle = i / 6 * math.pi * 2 + t * 0.05;
      final pulse = 1 + math.sin(t + i * 0.78) * (0.04 + energy * 0.04);
      stroke.color = _accent(i.isEven ? 0 : 1);
      canvas.save();
      canvas.rotate(angle);
      canvas.translate(0, -(22 + energy * 3));
      canvas.scale(pulse, 1 + energy * 0.1);
      final petal = Path()
        ..moveTo(0, 17)
        ..cubicTo(11, 9, 11, -10, 0, -17)
        ..cubicTo(-11, -10, -11, 9, 0, 17)
        ..close();
      canvas.drawPath(petal, stroke);
      canvas.restore();
    }
    stroke
      ..color = _accent(1)
      ..strokeWidth = 6.5;
    canvas.drawCircle(Offset.zero, 8 + energy * 1.5, stroke);
    canvas.restore();
  }

  void _paintLoops(Canvas canvas) {
    final t = phase * math.pi * 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = _accent(0);
    const startX = 12.0;
    const midY = 42.0;
    const advance = 8.2;
    final radius = 20.0 + energy * 4.0 + math.sin(t) * 1.2;
    const maxAngle = math.pi * 6;
    final path = Path();
    var first = true;
    for (var angle = 0.0; angle <= maxAngle; angle += 0.14) {
      final x = startX + advance * angle + radius * math.cos(angle);
      final y = midY + radius * math.sin(angle);
      if (first) {
        path.moveTo(x, y);
        first = false;
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.save();
    canvas.translate(0, math.cos(t) * (1.2 + energy * 1.5));
    canvas.drawPath(path, stroke);
    canvas.restore();
  }

  void _paintSpiral(Canvas canvas) {
    final t = phase * math.pi * 2;
    const center = Offset(94, 42);
    const turns = 2.5;
    final maxAngle = turns * math.pi * 2;
    final maxRadius = 47.0 + energy * 5.0;
    const minRadius = 7.0;
    const segments = 5;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(math.sin(t) * 0.12 + energy * 0.15);
    final scale = 1 + math.sin(t + 0.8) * 0.035 + energy * 0.08;
    canvas.scale(scale);
    for (var segment = 0; segment < segments; segment++) {
      final a0 = segment / segments * maxAngle;
      final a1 = (segment + 1) / segments * maxAngle;
      final path = Path();
      for (var i = 0; i <= 18; i++) {
        final angle = a0 + (a1 - a0) * i / 18;
        final fraction = angle / maxAngle;
        final radius = minRadius + (maxRadius - minRadius) * fraction;
        final x = math.cos(angle) * radius;
        final y = math.sin(angle) * radius * 0.78;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      stroke.color = _accent(segment.isEven ? 0 : 1);
      canvas.drawPath(path, stroke);
    }
    canvas.restore();
  }

  void _paintZigzags(Canvas canvas) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final t = phase * math.pi * 2;
    const halfPeriod = 22.0;
    for (var row = 0; row < 3; row++) {
      final baseY = 14.0 + row * 28.0;
      final amplitude = 8.0 + energy * 2.0;
      final startX = 18.0 + row * 4.0;
      final direction = row.isEven ? 1.0 : -1.0;
      final path = Path();
      for (var point = 0; point <= 6; point++) {
        final x = startX + point * halfPeriod;
        final y = baseY + (point.isEven ? -amplitude : amplitude);
        if (point == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      paint.color = _accent(row.isEven ? 0 : 1);
      canvas.save();
      canvas.translate(
        math.sin(t + row * 0.7) * (3.0 + energy * 3.0) * direction,
        math.cos(t + row * 0.7) * (1.2 + energy * 1.5),
      );
      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  void _paintPeaks(Canvas canvas) {
    final t = phase * math.pi * 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final back = Path()
      ..moveTo(20, 66)
      ..lineTo(43, 38)
      ..lineTo(60, 56)
      ..lineTo(82, 30)
      ..lineTo(104, 58)
      ..lineTo(122, 42)
      ..lineTo(150, 68);
    final front = Path()
      ..moveTo(12, 76)
      ..lineTo(38, 20)
      ..lineTo(58, 52)
      ..lineTo(86, 12)
      ..lineTo(112, 58)
      ..lineTo(130, 36)
      ..lineTo(158, 76);
    canvas.save();
    canvas.translate(0, math.cos(t) * (1.0 + energy * 1.2));
    stroke.color = _accent(1);
    canvas.drawPath(back, stroke);
    stroke.color = _accent(0);
    canvas.drawPath(front, stroke);
    canvas.restore();
  }

  void _paintSparkles(Canvas canvas) {
    final t = phase * math.pi * 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const sparkles = <(Offset, double, double, double)>[
      (Offset(66, 36), 28, 12, 0.0),
      (Offset(122, 25), 17, 7, 1.6),
      (Offset(118, 68), 12, 5, 3.4),
      (Offset(38, 67), 10, 4, 4.8),
    ];
    for (var i = 0; i < sparkles.length; i++) {
      final (center, outer, inner, offset) = sparkles[i];
      final wave = math.sin(t + offset);
      final scale = 0.92 + wave * 0.08 + energy * 0.15;
      final path = Path();
      for (var point = 0; point < 8; point++) {
        final angle = point * math.pi / 4 - math.pi / 2;
        final radius = point.isEven ? outer : inner;
        final x = math.cos(angle) * radius;
        final y = math.sin(angle) * radius;
        if (point == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      stroke.color = _accent(i.isEven ? 0 : 1);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(wave * 0.12 + energy * 0.2);
      canvas.scale(scale);
      canvas.drawPath(path, stroke);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _RecapMotifPainter oldDelegate) {
    return oldDelegate.style != style ||
        oldDelegate.progress != progress ||
        oldDelegate.anchorRight != anchorRight ||
        oldDelegate.phase != phase ||
        oldDelegate.energy != energy;
  }
}
