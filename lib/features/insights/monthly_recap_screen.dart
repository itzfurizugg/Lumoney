import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/currency_format.dart';
import '../../shared/widgets/top_stretch_rect_tween.dart';
import '../../shared/widgets/spending_ring.dart';
import 'monthly_report.dart';
import 'recap_hero.dart';

class MonthlyRecapScreen extends StatefulWidget {
  const MonthlyRecapScreen({super.key, required this.report});

  final MonthlyReportData report;

  static Route<void> route(MonthlyReportData report) {
    return PageRouteBuilder<void>(
      transitionDuration: AppMotion.long,
      reverseTransitionDuration: AppMotion.medium,
      pageBuilder: (_, _, _) => MonthlyRecapScreen(report: report),
      transitionsBuilder: (_, _, _, child) => child,
    );
  }

  @override
  State<MonthlyRecapScreen> createState() => _MonthlyRecapScreenState();
}

class _MonthlyRecapScreenState extends State<MonthlyRecapScreen> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    return Hero(
      tag: recapHeroTag(report),
      curve: AppMotion.emphasized,
      createRectTween: topStretchRectTween,
      flightShuttleBuilder: (context, animation, direction, from, to) {
        final scrollOffset = _scrollController.hasClients
            ? _scrollController.offset
            : 0.0;
        return _RecapSurface(
          report: report,
          animation: animation,
          onBack: () {},
          initialScrollOffset: scrollOffset,
          syncScrollToAnimation: direction == HeroFlightDirection.pop,
        );
      },
      child: _RecapSurface(
        report: report,
        animation: const AlwaysStoppedAnimation<double>(1),
        controller: _scrollController,
        onBack: () => Navigator.of(context).pop(),
      ),
    );
  }
}

class _RecapSurface extends StatefulWidget {
  const _RecapSurface({
    required this.report,
    required this.animation,
    required this.onBack,
    this.controller,
    this.initialScrollOffset = 0,
    this.syncScrollToAnimation = false,
  });

  final MonthlyReportData report;
  final Animation<double> animation;
  final VoidCallback onBack;
  final ScrollController? controller;
  final double initialScrollOffset;
  final bool syncScrollToAnimation;

  @override
  State<_RecapSurface> createState() => _RecapSurfaceState();
}

class _RecapSurfaceState extends State<_RecapSurface> {
  late final ScrollController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        ScrollController(initialScrollOffset: widget.initialScrollOffset);
    if (widget.syncScrollToAnimation) {
      widget.animation.addListener(_syncScroll);
    }
  }

  @override
  void didUpdateWidget(covariant _RecapSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation ||
        oldWidget.syncScrollToAnimation != widget.syncScrollToAnimation) {
      if (oldWidget.syncScrollToAnimation) {
        oldWidget.animation.removeListener(_syncScroll);
      }
      if (widget.syncScrollToAnimation) {
        widget.animation.addListener(_syncScroll);
      }
    }
  }

  void _syncScroll() {
    if (!mounted || !_controller.hasClients) return;
    final progress = widget.animation.value.clamp(0.0, 1.0);
    final position = _controller.position;
    final target = (widget.initialScrollOffset * progress)
        .clamp(position.minScrollExtent, position.maxScrollExtent)
        .toDouble();
    if ((position.pixels - target).abs() > 0.5) {
      _controller.jumpTo(target);
    }
  }

  @override
  void dispose() {
    if (widget.syncScrollToAnimation) {
      widget.animation.removeListener(_syncScroll);
    }
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final style = report.style;
    final fg = style.foreground;
    final overlayStyle = fg.computeLuminance() > 0.5
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return AnimatedBuilder(
      animation: widget.animation,
      child: _RecapBody(report: report),
      builder: (context, body) {
        final progress = widget.animation.value.clamp(0.0, 1.0);
        final radius = lerpDouble(AppShapes.large, 0, progress)!;
        final topInset = MediaQuery.paddingOf(context).top;
        final topSpace = (topInset + kToolbarHeight) * progress;
        final headerHeight = lerpDouble(84, 120, progress)!;
        final contentT = Interval(
          0.28,
          0.88,
          curve: AppMotion.emphasized,
        ).transform(progress);
        final contentOffset = lerpDouble(18, 0, contentT)!;
        final chromeT = Interval(
          0.55,
          1,
          curve: AppMotion.emphasized,
        ).transform(progress);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: Material(
            color: style.background,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ListView(
                  controller: _controller,
                  physics: progress < 1
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  padding: const EdgeInsets.only(bottom: 40),
                  children: [
                    SizedBox(height: topSpace),
                    SizedBox(
                      height: headerHeight,
                      child: RecapHeroContent(
                        report: report,
                        progress: progress,
                      ),
                    ),
                    Opacity(
                      opacity: contentT,
                      child: Transform.translate(
                        offset: Offset(0, contentOffset),
                        child: body,
                      ),
                    ),
                  ],
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Opacity(
                    opacity: chromeT,
                    child: SafeArea(
                      bottom: false,
                      child: SizedBox(
                        height: kToolbarHeight,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            tooltip: 'Kembali',
                            color: fg,
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: widget.onBack,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RecapBody extends StatelessWidget {
  const _RecapBody({required this.report});

  final MonthlyReportData report;

  @override
  Widget build(BuildContext context) {
    final style = report.style;
    final tt = Theme.of(context).textTheme;
    final fg = style.foreground;
    final muted = fg.withValues(alpha: 0.72);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!report.hasData)
            _RecapPanel(
              color: fg,
              child: Text(
                'Belum ada transaksi di ${report.monthName} ${report.year}. Catat transaksi pertamamu untuk mengisi rekap bulan ini.',
                style: tt.bodyMedium?.copyWith(color: fg, height: 1.45),
              ),
            )
          else ...[
            Center(
              child: SpendingRing(
                segments: report.topCategories
                    .take(5)
                    .toList()
                    .asMap()
                    .entries
                    .map((entry) {
                      final brightness = Theme.of(context).brightness;
                      final palette = [
                        AppColors.readableAccent(AppColors.primary, brightness),
                        AppColors.readableAccent(
                          AppColors.tertiary,
                          brightness,
                        ),
                        AppColors.readableAccent(
                          AppColors.secondary,
                          brightness,
                        ),
                        AppColors.readableAccent(AppColors.income, brightness),
                        AppColors.readableAccent(AppColors.expense, brightness),
                      ];
                      return SpendingRingSegment(
                        entry.value.amount.toDouble(),
                        palette[entry.key],
                      );
                    })
                    .toList(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Total spending',
                      style: tt.labelMedium?.copyWith(color: muted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormat.idr(report.expense),
                      style: tt.headlineSmall?.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _RecapPanel(
                    color: fg,
                    child: _AmountSummary(
                      label: 'Pemasukan',
                      amount: report.income,
                      icon: Icons.south_west_rounded,
                      foreground: fg,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _RecapPanel(
                    color: fg,
                    child: _AmountSummary(
                      label: 'Pengeluaran',
                      amount: report.expense,
                      icon: Icons.north_east_rounded,
                      foreground: fg,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _RecapPanel(
              color: fg,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selisih bulan ini',
                    style: tt.labelLarge?.copyWith(color: muted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    CurrencyFormat.idr(report.net),
                    style: tt.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                  if (report.expenseChangePct != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _changeLabel(report.expenseChangePct!),
                      style: tt.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Kategori teratas',
              style: tt.titleMedium?.copyWith(color: fg),
            ),
            const SizedBox(height: 10),
            _RecapPanel(
              color: fg,
              child: report.topCategories.isEmpty
                  ? Text(
                      'Belum ada pengeluaran bulan ini.',
                      style: tt.bodyMedium?.copyWith(color: muted),
                    )
                  : Column(
                      children: [
                        for (
                          var i = 0;
                          i < report.topCategories.length;
                          i++
                        ) ...[
                          _CategoryRow(
                            category: report.topCategories[i],
                            foreground: fg,
                            barColor: style.accents[i % style.accents.length],
                          ),
                          if (i < report.topCategories.length - 1)
                            const SizedBox(height: 14),
                        ],
                      ],
                    ),
            ),
            const SizedBox(height: 20),
            Text('Sorotan', style: tt.titleMedium?.copyWith(color: fg)),
            const SizedBox(height: 10),
            _RecapPanel(
              color: fg,
              child: Column(
                children: [
                  _HighlightRow(
                    icon: Icons.receipt_long_rounded,
                    label: 'Pengeluaran terbesar',
                    value: report.biggestAmount == null
                        ? 'Belum ada'
                        : '${report.biggestTitle ?? 'Transaksi'} · ${CurrencyFormat.idr(report.biggestAmount!)}',
                    foreground: fg,
                  ),
                  const SizedBox(height: 16),
                  _HighlightRow(
                    icon: Icons.calendar_today_rounded,
                    label: 'Hari paling boros',
                    value: report.topDayName == null
                        ? 'Belum ada'
                        : '${report.topDayName} · ${CurrencyFormat.idr(report.topDayAmount ?? 0)}',
                    foreground: fg,
                  ),
                  const SizedBox(height: 16),
                  _HighlightRow(
                    icon: Icons.swap_vert_rounded,
                    label: 'Transaksi tercatat',
                    value:
                        '${report.txCount} transaksi · ${report.monthYearLabel}',
                    foreground: fg,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _changeLabel(double pct) {
    if (pct.abs() < 0.5) {
      return 'Pengeluaran sama dengan bulan lalu';
    }
    final formatted = pct.abs().toStringAsFixed(0);
    if (pct > 0) {
      return 'Pengeluaran naik $formatted% dari bulan lalu';
    }
    return 'Pengeluaran turun $formatted% dari bulan lalu';
  }
}

class _RecapPanel extends StatelessWidget {
  const _RecapPanel({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: child,
    );
  }
}

class _AmountSummary extends StatelessWidget {
  const _AmountSummary({
    required this.label,
    required this.amount,
    required this.icon,
    required this.foreground,
  });

  final String label;
  final int amount;
  final IconData icon;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: foreground.withValues(alpha: 0.72)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: tt.labelLarge?.copyWith(
                  color: foreground.withValues(alpha: 0.72),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          CurrencyFormat.compactIdr(amount),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: tt.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
        ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.foreground,
    required this.barColor,
  });

  final CategorySpend category;
  final Color foreground;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final pct = (category.ratio * 100).toStringAsFixed(0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                category.name,
                style: tt.bodyMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${CurrencyFormat.compactIdr(category.amount)} · $pct%',
              style: tt.labelMedium?.copyWith(
                color: foreground.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: category.ratio.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: foreground.withValues(alpha: 0.16),
            valueColor: AlwaysStoppedAnimation(barColor),
          ),
        ),
      ],
    );
  }
}

class _HighlightRow extends StatelessWidget {
  const _HighlightRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            icon,
            size: 18,
            color: foreground.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: tt.labelMedium?.copyWith(
                  color: foreground.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: tt.bodyMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
