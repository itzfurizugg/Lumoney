import 'dart:io';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/currency_format.dart';
import '../../data/database/app_database.dart';
import '../../shared/widgets/top_stretch_rect_tween.dart';

String savingsHeroTag(String goalId) => 'savings-goal-$goalId';

const double _compactHeight = 106;
const double _compactImageSize = 72;
const double _compactImageLeft = 14;
const double _compactImageTop = (_compactHeight - _compactImageSize) / 2;
const double _expandedImageHeight = 200;
const double _placeholderImageHeight = 168;

class SavingsHero extends StatelessWidget {
  const SavingsHero({
    super.key,
    required this.goal,
    required this.saved,
    required this.progress,
    this.onTap,
  });

  final SavingsGoal goal;
  final int saved;

  /// 0 = compact goal card, 1 = expanded detail card.
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: savingsHeroTag(goal.id),
      curve: AppMotion.emphasized,
      createRectTween: topStretchRectTween,
      flightShuttleBuilder: (context, animation, direction, from, to) {
        return RepaintBoundary(
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              return SavingsHeroContent(
                goal: goal,
                saved: saved,
                progress: animation.value,
              );
            },
          ),
        );
      },
      child: SavingsHeroContent(
        goal: goal,
        saved: saved,
        progress: progress,
        onTap: onTap,
      ),
    );
  }
}

class SavingsHeroContent extends StatelessWidget {
  const SavingsHeroContent({
    super.key,
    required this.goal,
    required this.saved,
    required this.progress,
    this.onTap,
  });

  final SavingsGoal goal;
  final int saved;
  final double progress;
  final VoidCallback? onTap;

  bool get _hasImage =>
      goal.imagePath != null && File(goal.imagePath!).existsSync();

  double get _imageHeight =>
      _hasImage ? _expandedImageHeight : _placeholderImageHeight;

  @override
  Widget build(BuildContext context) {
    final t = progress.clamp(0.0, 1.0);
    final cs = Theme.of(context).colorScheme;

    if (t <= 0.001) {
      return _cardShell(
        context,
        SizedBox(
          height: _compactHeight,
          child: Stack(
            children: [
              Positioned(
                left: _compactImageLeft,
                top: _compactImageTop,
                width: _compactImageSize,
                height: _compactImageSize,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: _imageContent(cs, iconSize: 30),
                ),
              ),
              Positioned(
                left: _compactImageLeft + _compactImageSize + 14,
                top: 14,
                right: 14,
                bottom: 14,
                child: _CompactSummary(goal: goal, saved: saved),
              ),
            ],
          ),
        ),
      );
    }

    if (t >= 0.999) {
      final imageHeight = _imageHeight;
      return _cardShell(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: imageHeight,
              child: _imageContent(cs, iconSize: 48),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: _ExpandedSummary(goal: goal, saved: saved),
            ),
          ],
        ),
      );
    }

    return _cardShell(
      context,
      LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final imageHeight = _imageHeight;
          final imageRect = Rect.lerp(
            const Rect.fromLTWH(
              _compactImageLeft,
              _compactImageTop,
              _compactImageSize,
              _compactImageSize,
            ),
            Rect.fromLTWH(0, 0, width, imageHeight),
            t,
          )!;
          final imageRadius = lerpDouble(18, 0, t)!;
          final iconSize = lerpDouble(30, 48, t)!;
          final compactOpacity = (1 - t / 0.28).clamp(0.0, 1.0);
          final expandedOpacity = ((t - 0.32) / 0.68).clamp(0.0, 1.0);

          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fromRect(
                rect: imageRect,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(imageRadius),
                  child: _imageContent(cs, iconSize: iconSize),
                ),
              ),
              Positioned(
                left: _compactImageLeft + _compactImageSize + 14,
                top: 14,
                right: 14,
                bottom: 14,
                child: Opacity(
                  opacity: compactOpacity,
                  child: _CompactSummary(goal: goal, saved: saved),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: imageHeight,
                child: Opacity(
                  opacity: expandedOpacity,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - expandedOpacity)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: _ExpandedSummary(goal: goal, saved: saved),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _cardShell(BuildContext context, Widget child) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
        ),
        child: child,
      ),
    );
  }

  Widget _imageContent(ColorScheme cs, {required double iconSize}) {
    if (_hasImage) {
      return Image.file(
        File(goal.imagePath!),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    return ColoredBox(
      color: cs.surfaceContainerHighest,
      child: Center(
        child: Icon(Icons.savings_rounded, color: cs.primary, size: iconSize),
      ),
    );
  }
}

class _CompactSummary extends StatelessWidget {
  const _CompactSummary({required this.goal, required this.saved});

  final SavingsGoal goal;
  final int saved;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final target = goal.targetAmount;
    final ratio = target <= 0 ? 0.0 : (saved / target).clamp(0.0, 1.0);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          goal.name,
          style: tt.titleSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          '${CurrencyFormat.compactIdr(saved)} / ${CurrencyFormat.compactIdr(target)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${(ratio * 100).toStringAsFixed(0)}% tercapai',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _ExpandedSummary extends StatelessWidget {
  const _ExpandedSummary({required this.goal, required this.saved});

  final SavingsGoal goal;
  final int saved;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final target = goal.targetAmount;
    final ratio = target <= 0 ? 0.0 : (saved / target).clamp(0.0, 1.0);
    final remaining = (target - saved).clamp(0, target);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          goal.name,
          style: tt.titleLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (goal.purpose.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            goal.purpose,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 14),
        Text(
          'Terkumpul',
          style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 2),
        Text(
          CurrencyFormat.idr(saved),
          style: tt.headlineMedium?.copyWith(color: cs.onSurface),
        ),
        Text(
          'dari ${CurrencyFormat.idr(target)}',
          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 10,
            backgroundColor: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '${(ratio * 100).toStringAsFixed(1)}% tercapai',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.labelLarge,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Sisa ${CurrencyFormat.idr(remaining)}',
              style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ],
    );
  }
}
