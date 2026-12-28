import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// A [RectTween] that settles the top edge first so the bottom edge is the
/// one that stretches while a hero flight grows or collapses.
Tween<Rect?> topStretchRectTween(Rect? begin, Rect? end) {
  return _TopStretchRectTween(begin: begin, end: end);
}

class _TopStretchRectTween extends RectTween {
  _TopStretchRectTween({super.begin, super.end});

  static const _topCurve = Curves.easeOutCubic;
  static const _bottomCurve = Curves.easeInOutCubic;

  @override
  Rect? lerp(double t) {
    final a = begin;
    final b = end;
    if (a == null || b == null) return super.lerp(t);

    final clamped = t.clamp(0.0, 1.0);
    final topT = _topCurve.transform(clamped);
    final bottomT = _bottomCurve.transform(clamped);
    return Rect.fromLTRB(
      lerpDouble(a.left, b.left, clamped)!,
      lerpDouble(a.top, b.top, topT)!,
      lerpDouble(a.right, b.right, clamped)!,
      lerpDouble(a.bottom, b.bottom, bottomT)!,
    );
  }
}
