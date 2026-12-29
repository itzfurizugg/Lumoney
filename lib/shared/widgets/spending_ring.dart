import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class SpendingRingSegment {
  const SpendingRingSegment(this.value, this.color);
  final double value;
  final Color color;
}

class SpendingRing extends StatelessWidget {
  const SpendingRing({
    super.key,
    required this.segments,
    required this.child,
    this.trackColor,
  });

  final List<SpendingRingSegment> segments;
  final Widget child;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 232,
    height: 232,
    child: CustomPaint(
      painter: _SpendingRingPainter(
        segments,
        trackColor ?? Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      child: Center(child: child),
    ),
  );
}

class _SpendingRingPainter extends CustomPainter {
  const _SpendingRingPainter(this.segments, this.trackColor);
  final List<SpendingRingSegment> segments;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 12;
    final total = segments.fold<double>(0, (sum, item) => sum + item.value);
    if (total <= 0) return;
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11;
    canvas.drawCircle(center, radius, track);
    const gap = 0.11;
    final available = math.pi * 2 - gap * segments.length;
    var start = -math.pi / 2;
    for (final segment in segments) {
      final sweep = math.max(0.035, (segment.value / total) * available);
      final paint = Paint()
        ..color = segment.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sweep,
        false,
        paint,
      );
      start += sweep + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _SpendingRingPainter oldDelegate) => true;
}
