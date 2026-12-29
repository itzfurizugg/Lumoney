import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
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
      curve: AppMotion.emphasized,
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
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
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
    final labelSize = lerpDouble(11, 12, t)!;
    final monthSize = lerpDouble(32, 40, t)!;
    final monthSpacing = lerpDouble(-0.64, -0.8, t)!;
    final badgeWidth = lerpDouble(45, 53, t)!;
    final badgeHeight = lerpDouble(32, 38, t)!;
    final badgeFont = lerpDouble(16, 18, t)!;
    final rightPad = lerpDouble(21, 20, t)!;
    final textRightPad = lerpDouble(138, 96, t)!;
    final radius = lerpDouble(16, 0, t)!;

    final content = AnimatedBuilder(
      animation: _pressCtrl,
      builder: (context, _) {
        final energy = AppMotion.emphasized.transform(_pressCtrl.value);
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
                    'Rekap bulanan',
                    maxLines: 1,
                    style: TextStyle(
                      fontFamily: recapDisplayFontFamily,
                      fontSize: labelSize,
                      letterSpacing: 0.2,
                      fontWeight: FontWeight.w500,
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
                            fontWeight: FontWeight.w500,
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
                  scale: 1 + energy * 0.04,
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
                        fontWeight: FontWeight.w600,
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
