import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/top_stretch_rect_tween.dart';
import 'monthly_report.dart';
import 'recap_motif.dart';

String recapHeroTag(MonthlyReportData report) =>
    'recap-${report.year}-${report.month}';

class RecapHero extends StatelessWidget {
  const RecapHero({
    super.key,
    required this.report,
    required this.progress,
    this.onTap,
  });

  final MonthlyReportData report;

  /// 0 = compact monthly card, 1 = expanded recap header.
  final double progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: recapHeroTag(report),
      curve: Curves.easeOutCubic,
      createRectTween: topStretchRectTween,
      flightShuttleBuilder: (context, animation, direction, from, to) {
        return RepaintBoundary(
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              return RecapHeroContent(
                report: report,
                progress: animation.value,
              );
            },
          ),
        );
      },
      child: RecapHeroContent(report: report, progress: progress, onTap: onTap),
    );
  }
}

class RecapHeroContent extends StatefulWidget {
  const RecapHeroContent({
    super.key,
    required this.report,
    required this.progress,
    this.onTap,
  });

  final MonthlyReportData report;
  final double progress;
  final VoidCallback? onTap;

  @override
  State<RecapHeroContent> createState() => _RecapHeroContentState();
}

class _RecapHeroContentState extends State<RecapHeroContent>
    with TickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final AnimationController _badgeCtrl;
  late final Listenable _animations;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _badgeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _animations = Listenable.merge([_pressCtrl, _badgeCtrl]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _badgeCtrl.stop();
    } else if (!_badgeCtrl.isAnimating) {
      _badgeCtrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    _badgeCtrl.dispose();
    super.dispose();
  }

  void _onHighlightChanged(bool pressed) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    if (pressed) {
      _pressCtrl.forward();
    } else {
      _pressCtrl.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final t = widget.progress.clamp(0.0, 1.0);
    final style = report.style;
    final labelSize = lerpDouble(10, 12, t)!;
    final labelSpacing = lerpDouble(1.2, 1.44, t)!;
    final monthSize = lerpDouble(32, 40, t)!;
    final monthSpacing = lerpDouble(-0.64, -0.8, t)!;
    final badgeWidth = lerpDouble(45, 53, t)!;
    final badgeHeight = lerpDouble(32, 38, t)!;
    final badgeFont = lerpDouble(16, 18, t)!;
    final rightPad = lerpDouble(21, 20, t)!;
    final textRightPad = lerpDouble(138, 96, t)!;
    final radius = lerpDouble(16, 0, t)!;

    final content = AnimatedBuilder(
      animation: _animations,
      builder: (context, _) {
        final energy = Curves.easeOutCubic.transform(_pressCtrl.value);
        final badgePulse = Curves.easeInOut.transform(_badgeCtrl.value);
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: RecapMotif(
                style: style,
                progress: t,
                anchorRight: rightPad + badgeWidth / 2,
                energy: energy,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(18, 0, textRightPad, 0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'REKAP BULANAN',
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: recapDisplayFontFamily,
                      fontSize: labelSize,
                      letterSpacing: labelSpacing,
                      fontWeight: FontWeight.w700,
                      color: style.foreground,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ClipRect(
                    child: Align(
                      alignment: Alignment.topLeft,
                      heightFactor: t,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          '${report.year}',
                          style: TextStyle(
                            fontFamily: recapDisplayFontFamily,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: style.foreground.withValues(alpha: 0.72),
                          ),
                        ),
                      ),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      report.monthName,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontFamily: recapMonthFontFamily,
                        fontSize: monthSize,
                        fontWeight: FontWeight.w400,
                        letterSpacing: monthSpacing,
                        color: style.foreground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: rightPad,
              top: 0,
              bottom: 0,
              child: Center(
                child: Transform.scale(
                  scale: 1 + badgePulse * 0.035 + energy * 0.06,
                  child: Container(
                    width: badgeWidth,
                    height: badgeHeight,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: style.badgeBackground,
                      borderRadius: BorderRadius.circular(badgeHeight / 2),
                    ),
                    child: Text(
                      report.monthNumber,
                      style: TextStyle(
                        fontFamily: recapDisplayFontFamily,
                        fontSize: badgeFont,
                        fontWeight: FontWeight.w700,
                        color: style.badgeForeground,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    return Material(
      color: style.background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: _onHighlightChanged,
        splashColor: style.foreground.withValues(alpha: 0.12),
        highlightColor: style.foreground.withValues(alpha: 0.06),
        child: content,
      ),
    );
  }
}
