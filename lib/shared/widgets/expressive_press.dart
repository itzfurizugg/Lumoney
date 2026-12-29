import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Adds a tactile Material 3 Expressive spring "bump" to any interactive child.
///
/// It listens to raw pointer events instead of competing with the child's
/// gesture recognizers, so it can wrap buttons, chips, cards and custom
/// controls without changing their tap behavior.
class ExpressivePress extends StatefulWidget {
  const ExpressivePress({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.98,
    this.haptic = false,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;
  final bool haptic;

  @override
  State<ExpressivePress> createState() => _ExpressivePressState();
}

class _ExpressivePressState extends State<ExpressivePress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int? _activePointer;
  Offset? _downPosition;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _animateTo(double target) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = target;
      return;
    }
    _controller.animateWith(
      SpringSimulation(AppMotion.spatialFast, _controller.value, target, 0),
    );
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!widget.enabled || _activePointer != null) return;
    _activePointer = event.pointer;
    _downPosition = event.position;
    if (widget.haptic) HapticFeedback.selectionClick();
    _animateTo(1);
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointer) return;
    final down = _downPosition;
    if (down != null && (event.position - down).distance > 12) {
      _release();
    }
  }

  void _release() {
    if (_activePointer == null) return;
    _activePointer = null;
    _downPosition = null;
    _animateTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: (event) {
        if (event.pointer == _activePointer) _release();
      },
      onPointerCancel: (event) {
        if (event.pointer == _activePointer) _release();
      },
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final pressed = _controller.value.clamp(0.0, 1.02);
          final scale = 1 - (1 - widget.pressedScale) * pressed;
          return Transform.scale(scale: scale, child: child);
        },
      ),
    );
  }
}
