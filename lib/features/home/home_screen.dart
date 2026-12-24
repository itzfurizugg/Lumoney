import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/balance_utils.dart';
import '../../core/utils/currency_format.dart';
import '../../data/providers.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/app_fade_in.dart';
import '../settings/settings_screen.dart';
import '../transactions/transaction_form_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletsAsync = ref.watch(walletsProvider);
    final txAsync = ref.watch(transactionsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Beranda'),
        actions: [
          IconButton(
            tooltip: 'Pengaturan',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: walletsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (wallets) => txAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (transactions) {
            final categories = categoriesAsync.valueOrNull ?? [];
            final total = totalBalance(wallets, transactions);
            final now = DateTime.now();
            final monthTx = transactions.where(
              (t) =>
                  t.date.year == now.year &&
                  t.date.month == now.month &&
                  t.type != 'transfer',
            );
            final income = monthTx
                .where((t) => t.type == 'income')
                .fold<int>(0, (s, t) => s + t.amount);
            final expense = monthTx
                .where((t) => t.type == 'expense')
                .fold<int>(0, (s, t) => s + t.amount);
            final recent = transactions.take(6).toList();

            return AppFadeIn(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 110),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Saldo',
                              style: tt.labelLarge?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              CurrencyFormat.idr(total),
                              style: tt.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: cs.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _MonthSummaryCard(
                            label: 'Pemasukan',
                            amount: income,
                            icon: Icons.south_west_rounded,
                            color: AppColors.income,
                            onTap: () => TransactionFormScreen.show(
                              context,
                              initialType: 'income',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MonthSummaryCard(
                            label: 'Pengeluaran',
                            amount: expense,
                            icon: Icons.north_east_rounded,
                            color: AppColors.expense,
                            onTap: () => TransactionFormScreen.show(
                              context,
                              initialType: 'expense',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
                    child: Text('Transaksi Terbaru', style: tt.titleMedium),
                  ),
                  if (recent.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Text(
                        'Belum ada transaksi.',
                        style: tt.bodyMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    ...recent.map((tx) {
                      final cat = categories
                          .where((c) => c.id == tx.categoryId)
                          .firstOrNull;
                      final isIncome = tx.type == 'income';
                      final isTransfer = tx.type == 'transfer';
                      final sign = isIncome ? '+' : (isTransfer ? '' : '-');
                      final color = isIncome
                          ? AppColors.income
                          : (isTransfer
                                ? AppColors.transfer
                                : AppColors.expense);
                      final iconColor = cat != null && !isTransfer
                          ? Color(cat.color)
                          : color;
                      final iconData = cat != null && !isTransfer
                          ? AppIcons.resolve(cat.icon)
                          : (isTransfer
                                ? Icons.swap_horiz_rounded
                                : (isIncome
                                      ? Icons.south_west_rounded
                                      : Icons.north_east_rounded));
                      final title = tx.title.isNotEmpty
                          ? tx.title
                          : (isTransfer
                                ? 'Transfer'
                                : (cat?.name ?? 'Tanpa kategori'));
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 2,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: iconColor.withValues(alpha: 0.12),
                          child: Icon(iconData, color: iconColor, size: 20),
                        ),
                        title: Text(title, style: tt.titleSmall),
                        subtitle: Text(
                          DateFormat('dd MMM yyyy', 'id_ID').format(tx.date),
                        ),
                        trailing: Text(
                          '$sign${CurrencyFormat.idr(tx.amount)}',
                          style: tt.titleSmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onTap: () => TransactionFormScreen.show(
                          context,
                          transaction: tx,
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MonthSummaryCard extends StatelessWidget {
  const _MonthSummaryCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int amount;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                CurrencyFormat.compactIdr(amount),
                style: tt.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
