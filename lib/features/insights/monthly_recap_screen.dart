import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/currency_format.dart';
import 'monthly_report.dart';
import 'recap_hero.dart';

class MonthlyRecapScreen extends StatelessWidget {
  const MonthlyRecapScreen({super.key, required this.report});

  final MonthlyReportData report;

  @override
  Widget build(BuildContext context) {
    final style = report.style;
    final tt = Theme.of(context).textTheme;
    final fg = style.foreground;
    final muted = fg.withValues(alpha: 0.72);
    final overlayStyle = fg.computeLuminance() > 0.5
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;

    return Scaffold(
      backgroundColor: style.background,
      appBar: AppBar(
        backgroundColor: style.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: fg,
        systemOverlayStyle: overlayStyle,
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          '${report.monthName} ${report.year}',
          style: tt.titleSmall?.copyWith(
            color: fg,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          SizedBox(height: 230, child: RecapHero(report: report, progress: 1)),
          Padding(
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
                            fontWeight: FontWeight.w700,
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
                                  barColor:
                                      style.accents[i % style.accents.length],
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
                              '${report.txCount} transaksi · ${DateFormat('MMMM yyyy', 'id_ID').format(DateTime(report.year, report.month))}',
                          foreground: fg,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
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
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.18)),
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
            fontWeight: FontWeight.w700,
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
