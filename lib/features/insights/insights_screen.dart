import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/currency_format.dart';
import '../../data/providers.dart';
import '../../shared/widgets/app_fade_in.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Wawasan')),
      body: txAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (transactions) {
          final now = DateTime.now();
          final monthTx = transactions.where((t) => t.date.year == now.year && t.date.month == now.month && t.type != 'transfer').toList();
          final prevMonth = DateTime(now.year, now.month - 1);
          final prevTx = transactions.where((t) => t.date.year == prevMonth.year && t.date.month == prevMonth.month && t.type != 'transfer').toList();

          final income = monthTx.where((t) => t.type == 'income').fold<int>(0, (s, t) => s + t.amount);
          final expense = monthTx.where((t) => t.type == 'expense').fold<int>(0, (s, t) => s + t.amount);
          final prevExpense = prevTx.where((t) => t.type == 'expense').fold<int>(0, (s, t) => s + t.amount);
          final net = income - expense;

          final expenses = monthTx.where((t) => t.type == 'expense').toList();
          final byCategory = <String, int>{};
          for (final t in expenses) {
            final key = t.categoryId ?? '_none';
            byCategory[key] = (byCategory[key] ?? 0) + t.amount;
          }
          final topCats = byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

          final biggest = expenses.isEmpty ? null : expenses.reduce((a, b) => a.amount >= b.amount ? a : b);
          final byDay = <int, int>{};
          for (final t in expenses) {
            byDay[t.date.weekday] = (byDay[t.date.weekday] ?? 0) + t.amount;
          }
          final topDay = byDay.entries.isEmpty ? null : byDay.entries.reduce((a, b) => a.value >= b.value ? a : b);

          final summary = _buildSummary(
            monthName: DateFormat('MMMM yyyy', 'id_ID').format(now),
            income: income,
            expense: expense,
            prevExpense: prevExpense,
            net: net,
            topCats: topCats,
            categories: categories,
            biggest: biggest,
            topDay: topDay,
            txCount: monthTx.length,
          );

          return AppFadeIn(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Text(DateFormat('MMMM yyyy', 'id_ID').format(now), style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 4),
                Text('Ringkasan Keuangan', style: tt.headlineSmall),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _StatCard(label: 'Masuk', value: CurrencyFormat.compactIdr(income), color: AppColors.income, icon: Icons.south_west)),
                    const SizedBox(width: 10),
                    Expanded(child: _StatCard(label: 'Keluar', value: CurrencyFormat.compactIdr(expense), color: AppColors.expense, icon: Icons.north_east)),
                  ],
                ),
                const SizedBox(height: 10),
                _StatCard(label: 'Net', value: CurrencyFormat.idr(net), color: net >= 0 ? AppColors.income : AppColors.expense, icon: net >= 0 ? Icons.trending_up : Icons.trending_down, fullWidth: true),
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  color: cs.primaryContainer.withValues(alpha: 0.30),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(14)),
                              child: Icon(Icons.auto_awesome, color: cs.onPrimary, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text('Ringkasan AI', style: tt.titleLarge)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('Dibuat otomatis dari data lokal kamu.', style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                        const SizedBox(height: 16),
                        ...summary.map((line) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(line, style: tt.bodyMedium?.copyWith(height: 1.4))),
                                ],
                              ),
                            )),
                      ],
                    ),
                  ),
                ),
                if (topCats.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text('Kategori Teratas', style: tt.titleMedium),
                  const SizedBox(height: 8),
                  ...topCats.take(5).map((e) {
                    final cat = categories.where((c) => c.id == e.key).firstOrNull;
                    final name = cat?.name ?? 'Tanpa kategori';
                    final pct = expense <= 0 ? 0.0 : e.value / expense;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(name, style: tt.bodyMedium)),
                              Text(CurrencyFormat.compactIdr(e.value), style: tt.labelLarge),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(value: pct, minHeight: 8, backgroundColor: cs.surfaceContainerHighest),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  static List<String> _buildSummary({
    required String monthName,
    required int income,
    required int expense,
    required int prevExpense,
    required int net,
    required List<MapEntry<String, int>> topCats,
    required List categories,
    required dynamic biggest,
    required MapEntry<int, int>? topDay,
    required int txCount,
  }) {
    final lines = <String>[];
    if (txCount == 0) {
      lines.add('Belum ada transaksi di $monthName. Mulai catat pemasukan dan pengeluaran untuk mendapatkan ringkasan otomatis.');
      return lines;
    }

    lines.add('Di $monthName, kamu mencatat $txCount transaksi dengan total masuk ${CurrencyFormat.idr(income)} dan keluar ${CurrencyFormat.idr(expense)}.');

    if (net > 0) {
      lines.add('Cashflow kamu positif ${CurrencyFormat.idr(net)}. Pertahankan ritme ini dan pertimbangkan menambah setoran ke celengan.');
    } else if (net < 0) {
      lines.add('Cashflow kamu negatif ${CurrencyFormat.idr(net.abs())}. Coba cek kategori pengeluaran terbesar untuk menemukan ruang hemat.');
    } else {
      lines.add('Cashflow kamu seimbang bulan ini. Pemasukan dan pengeluaran berada di angka yang sama.');
    }

    if (prevExpense > 0) {
      final diff = expense - prevExpense;
      final pct = ((diff.abs() / prevExpense) * 100).toStringAsFixed(0);
      if (diff > 0) {
        lines.add('Pengeluaran naik $pct% dibanding bulan lalu (${CurrencyFormat.idr(prevExpense)} → ${CurrencyFormat.idr(expense)}).');
      } else if (diff < 0) {
        lines.add('Bagus! Pengeluaran turun $pct% dibanding bulan lalu (${CurrencyFormat.idr(prevExpense)} → ${CurrencyFormat.idr(expense)}).');
      } else {
        lines.add('Pengeluaran kamu sama persis dengan bulan lalu.');
      }
    }

    if (topCats.isNotEmpty) {
      final top = topCats.first;
      final cat = categories.where((c) => c.id == top.key).firstOrNull;
      final name = cat?.name ?? 'Tanpa kategori';
      final pct = expense <= 0 ? '0' : ((top.value / expense) * 100).toStringAsFixed(0);
      lines.add('Kategori terbesar adalah "$name" dengan ${CurrencyFormat.idr(top.value)} ($pct% dari pengeluaran).');
    }

    if (biggest != null) {
      final title = (biggest.title as String).isNotEmpty ? biggest.title as String : 'Transaksi';
      lines.add('Pengeluaran terbesar: $title sebesar ${CurrencyFormat.idr(biggest.amount as int)}.');
    }

    if (topDay != null) {
      const days = {1: 'Senin', 2: 'Selasa', 3: 'Rabu', 4: 'Kamis', 5: 'Jumat', 6: 'Sabtu', 7: 'Minggu'};
      lines.add('Hari paling boros: ${days[topDay.key] ?? '—'} (total ${CurrencyFormat.idr(topDay.value)}).');
    }

    return lines;
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.color, required this.icon, this.fullWidth = false});
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.12)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant)),
                const SizedBox(height: 2),
                Text(value, style: (fullWidth ? tt.titleLarge : tt.titleMedium)?.copyWith(fontWeight: FontWeight.w800, color: color), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
