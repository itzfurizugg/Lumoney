import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/currency_format.dart';
import 'monthly_recap_screen.dart';
import 'monthly_report.dart';
import 'recap_hero.dart';
import 'recap_motif.dart';

String wrappedSeenKey(MonthlyReportData report) =>
    'wrapped_seen_v1_${report.year}_${report.month}';

enum _SlideKind {
  intro,
  spending,
  cashflow,
  categories,
  biggest,
  topDay,
  outro,
  empty,
}

List<_SlideKind> _kindsFor(MonthlyReportData report) {
  if (!report.hasData) return const [_SlideKind.empty];
  return [
    _SlideKind.intro,
    _SlideKind.spending,
    _SlideKind.cashflow,
    if (report.topCategories.isNotEmpty) _SlideKind.categories,
    if (report.biggestAmount != null) _SlideKind.biggest,
    if (report.topDayName != null) _SlideKind.topDay,
    _SlideKind.outro,
  ];
}

Duration _durationFor(_SlideKind kind) {
  return switch (kind) {
    _SlideKind.intro => const Duration(seconds: 5),
    _SlideKind.spending => const Duration(seconds: 6),
    _SlideKind.cashflow => const Duration(seconds: 7),
    _SlideKind.categories => const Duration(seconds: 9),
    _SlideKind.biggest => const Duration(seconds: 6),
    _SlideKind.topDay => const Duration(seconds: 6),
    _SlideKind.outro => const Duration(seconds: 8),
    _SlideKind.empty => const Duration(seconds: 8),
  };
}

class WrappedStoryScreen extends StatefulWidget {
  const WrappedStoryScreen({super.key, required this.report});

  final MonthlyReportData report;

  @override
  State<WrappedStoryScreen> createState() => _WrappedStoryScreenState();
}

class _WrappedStoryScreenState extends State<WrappedStoryScreen>
    with SingleTickerProviderStateMixin {
  late final List<_SlideKind> _kinds;
  late final AnimationController _controller;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _kinds = _kindsFor(widget.report);
    _controller =
        AnimationController(vsync: this, duration: _durationFor(_kinds.first))
          ..addStatusListener(_onStatus)
          ..forward();
  }

  @override
  void dispose() {
    _controller
      ..removeStatusListener(_onStatus)
      ..dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _index < _kinds.length - 1) {
      _goTo(_index + 1);
    }
  }

  void _goTo(int index) {
    if (index < 0 || index >= _kinds.length || !mounted) return;
    setState(() => _index = index);
    _controller.duration = _durationFor(_kinds[index]);
    _controller.forward(from: 0);
  }

  void _next() {
    if (_index < _kinds.length - 1) {
      _goTo(_index + 1);
    }
  }

  void _previous() {
    if (_index > 0) {
      _goTo(_index - 1);
    } else {
      _controller.forward(from: 0);
    }
  }

  void _restart() => _goTo(0);

  void _close() => Navigator.of(context).maybePop();

  void _openSummary() {
    final report = widget.report;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MonthlyRecapScreen(report: report),
      ),
    );
  }

  void _pause() {
    if (_controller.isAnimating) _controller.stop();
  }

  void _resume() {
    if (!_controller.isCompleted) _controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final style = report.style;
    final fg = style.foreground;
    final overlayStyle = fg.computeLuminance() > 0.5
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: style.background,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final width = MediaQuery.sizeOf(context).width;
            if (details.localPosition.dx < width * 0.3) {
              _previous();
            } else {
              _next();
            }
          },
          onLongPressStart: (_) => _pause(),
          onLongPressEnd: (_) => _resume(),
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity < -200) {
              _next();
            } else if (velocity > 200) {
              _previous();
            }
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 0.55,
                    child: RecapMotif(style: style),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    _buildTopBar(context, fg),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: Duration(
                          milliseconds: reduceMotion ? 120 : 420,
                        ),
                        reverseDuration: Duration(
                          milliseconds: reduceMotion ? 100 : 280,
                        ),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          if (reduceMotion) {
                            return FadeTransition(
                              opacity: animation,
                              child: child,
                            );
                          }
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0.06, 0),
                                end: Offset.zero,
                              ).animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey(_index),
                          child: _buildSlide(_kinds[_index]),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, Color fg) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: 'Bagian ${_index + 1} dari ${_kinds.length}',
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final current = _controller.value.clamp(0.0, 1.0);
                  return Row(
                    children: [
                      for (var i = 0; i < _kinds.length; i++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: i == _kinds.length - 1 ? 0 : 5,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: SizedBox(
                                height: 3.5,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ColoredBox(
                                      color: fg.withValues(alpha: 0.22),
                                    ),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor: i < _index
                                            ? 1
                                            : (i == _index ? current : 0),
                                        child: ColoredBox(color: fg),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Tutup',
            onPressed: _close,
            icon: Icon(Icons.close_rounded, color: fg, size: 22),
            style: IconButton.styleFrom(
              backgroundColor: fg.withValues(alpha: 0.12),
              minimumSize: const Size(38, 38),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlide(_SlideKind kind) {
    final report = widget.report;
    final style = report.style;
    final fg = style.foreground;
    final muted = fg.withValues(alpha: 0.72);

    switch (kind) {
      case _SlideKind.intro:
        return _buildIntro(report, fg, muted);
      case _SlideKind.spending:
        return _storyPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StoryEyebrow('TOTAL PENGELUARAN', color: muted),
              const SizedBox(height: 12),
              Text(
                'Keluar bulan ini',
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: muted),
              ),
              const SizedBox(height: 8),
              _BigAmount(
                CurrencyFormat.idr(report.expense),
                color: fg,
                fontSize: 46,
              ),
              const SizedBox(height: 18),
              _StoryDivider(color: fg),
              const SizedBox(height: 18),
              _StoryNote('${report.txCount} transaksi tercatat', color: fg),
              if (report.expenseChangePct != null) ...[
                const SizedBox(height: 8),
                _StoryNote(
                  _changeLabel(report.expenseChangePct!),
                  color: muted,
                ),
              ],
            ],
          ),
        );
      case _SlideKind.cashflow:
        final netPositive = report.net > 0;
        final netNegative = report.net < 0;
        return _storyPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StoryEyebrow('SELISIH BULAN INI', color: muted),
              const SizedBox(height: 12),
              _BigAmount(
                CurrencyFormat.idr(report.net),
                color: fg,
                fontSize: 46,
              ),
              const SizedBox(height: 12),
              _StoryNote(
                netPositive
                    ? 'Pemasukan lebih besar dari pengeluaran.'
                    : netNegative
                    ? 'Pengeluaran lebih besar dari pemasukan.'
                    : 'Pemasukan dan pengeluaran seimbang.',
                color: muted,
              ),
              const SizedBox(height: 24),
              _StoryPanel(
                foreground: fg,
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'Pemasukan',
                      value: CurrencyFormat.compactIdr(report.income),
                      foreground: fg,
                    ),
                    const SizedBox(height: 12),
                    _SummaryRow(
                      label: 'Pengeluaran',
                      value: CurrencyFormat.compactIdr(report.expense),
                      foreground: fg,
                    ),
                    if (report.expenseChangePct != null) ...[
                      const SizedBox(height: 12),
                      _SummaryRow(
                        label: 'Dibanding bulan lalu',
                        value: _changeLabel(report.expenseChangePct!),
                        foreground: fg,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      case _SlideKind.categories:
        final top = report.topCategories.first;
        return _storyPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StoryEyebrow('KATEGORI TERATAS', color: muted),
              const SizedBox(height: 12),
              Text(
                top.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 38,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  color: fg,
                ),
              ),
              const SizedBox(height: 8),
              _StoryNote(
                '${CurrencyFormat.idr(top.amount)} · ${(top.ratio * 100).toStringAsFixed(0)}% dari pengeluaran',
                color: muted,
              ),
              const SizedBox(height: 24),
              for (var i = 0; i < report.topCategories.length; i++) ...[
                _CategoryStoryRow(
                  category: report.topCategories[i],
                  foreground: fg,
                  barColor: style.accents[i % style.accents.length],
                ),
                if (i < report.topCategories.length - 1)
                  const SizedBox(height: 16),
              ],
            ],
          ),
        );
      case _SlideKind.biggest:
        return _storyPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StoryEyebrow('PENGELUARAN TERBESAR', color: muted),
              const SizedBox(height: 12),
              Text(
                report.biggestTitle ?? 'Transaksi',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 38,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              const SizedBox(height: 14),
              _BigAmount(
                CurrencyFormat.idr(report.biggestAmount ?? 0),
                color: fg,
                fontSize: 42,
              ),
              const SizedBox(height: 18),
              _StoryDivider(color: fg),
              const SizedBox(height: 18),
              _StoryNote(
                'Satu transaksi ini jadi yang paling besar bulan ini.',
                color: muted,
              ),
            ],
          ),
        );
      case _SlideKind.topDay:
        return _storyPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StoryEyebrow('HARI PALING BOROS', color: muted),
              const SizedBox(height: 12),
              Text(
                report.topDayName ?? '—',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 54,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  color: fg,
                ),
              ),
              const SizedBox(height: 14),
              _BigAmount(
                CurrencyFormat.idr(report.topDayAmount ?? 0),
                color: fg,
                fontSize: 38,
              ),
              const SizedBox(height: 18),
              _StoryDivider(color: fg),
              const SizedBox(height: 18),
              _StoryNote('Total pengeluaran kamu di hari itu.', color: muted),
            ],
          ),
        );
      case _SlideKind.outro:
        return _storyPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StoryEyebrow('REKAP SELESAI', color: muted),
              const SizedBox(height: 12),
              Text(
                '${report.monthName} ${report.year}',
                style: TextStyle(
                  fontSize: 34,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  color: fg,
                ),
              ),
              const SizedBox(height: 20),
              _StoryPanel(
                foreground: fg,
                child: Column(
                  children: [
                    _SummaryRow(
                      label: 'Pemasukan',
                      value: CurrencyFormat.compactIdr(report.income),
                      foreground: fg,
                    ),
                    const SizedBox(height: 12),
                    _SummaryRow(
                      label: 'Pengeluaran',
                      value: CurrencyFormat.compactIdr(report.expense),
                      foreground: fg,
                    ),
                    const SizedBox(height: 12),
                    _SummaryRow(
                      label: 'Selisih',
                      value: CurrencyFormat.compactIdr(report.net),
                      foreground: fg,
                    ),
                    const SizedBox(height: 12),
                    _SummaryRow(
                      label: 'Transaksi',
                      value: '${report.txCount}',
                      foreground: fg,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: fg,
                    foregroundColor: style.background,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _openSummary,
                  child: const Text('Lihat ringkasan'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: fg,
                    side: BorderSide(color: fg.withValues(alpha: 0.4)),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _restart,
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('Putar ulang'),
                ),
              ),
            ],
          ),
        );
      case _SlideKind.empty:
        return _storyPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StoryEyebrow('REKAP BULANAN', color: muted),
              const SizedBox(height: 12),
              Text(
                '${report.monthName} ${report.year}',
                style: TextStyle(
                  fontSize: 38,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  color: fg,
                ),
              ),
              const SizedBox(height: 18),
              _StoryNote(
                'Belum ada transaksi di bulan ini. Catat pemasukan atau pengeluaran pertamamu untuk mulai melihat rekap.',
                color: muted,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: fg,
                    foregroundColor: style.background,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _close,
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildIntro(MonthlyReportData report, Color fg, Color muted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 230, child: RecapHero(report: report, progress: 1)),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Wrapped keuanganmu bulan ini',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: fg),
                ),
                const SizedBox(height: 8),
                Text(
                  '${report.txCount} transaksi tercatat. Ketuk untuk lanjut, tahan untuk menjeda.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: muted, height: 1.45),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _storyPage({required Widget child}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight = (constraints.maxHeight - 44).clamp(
          0.0,
          double.infinity,
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 36),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: SizedBox(width: double.infinity, child: child),
              ),
            ),
          ),
        );
      },
    );
  }

  String _changeLabel(double pct) {
    if (pct.abs() < 0.5) {
      return 'Sama dengan bulan lalu';
    }
    final formatted = pct.abs().toStringAsFixed(0);
    return pct > 0
        ? 'Naik $formatted% dari bulan lalu'
        : 'Turun $formatted% dari bulan lalu';
  }
}

class _StoryEyebrow extends StatelessWidget {
  const _StoryEyebrow(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    );
  }
}

class _BigAmount extends StatelessWidget {
  const _BigAmount(this.text, {required this.color, this.fontSize = 44});

  final String text;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          fontSize: fontSize,
          height: 1.0,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.0,
          color: color,
        ),
      ),
    );
  }
}

class _StoryNote extends StatelessWidget {
  const _StoryNote(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: color, height: 1.45),
    );
  }
}

class _StoryDivider extends StatelessWidget {
  const _StoryDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: color.withValues(alpha: 0.2));
  }
}

class _StoryPanel extends StatelessWidget {
  const _StoryPanel({required this.foreground, required this.child});

  final Color foreground;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: foreground.withValues(alpha: 0.18)),
      ),
      child: child,
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.foreground,
  });

  final String label;
  final String value;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: tt.labelMedium?.copyWith(
              color: foreground.withValues(alpha: 0.72),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: tt.labelLarge?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryStoryRow extends StatelessWidget {
  const _CategoryStoryRow({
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tt.bodyMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w500,
                ),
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
