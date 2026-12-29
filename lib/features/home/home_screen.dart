import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/balance_utils.dart';
import '../../data/database/app_database.dart';
import '../../core/utils/currency_format.dart';
import '../../data/providers.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/app_fade_in.dart';
import '../../shared/widgets/expressive_press.dart';
import '../../shared/widgets/ledger.dart';
import '../settings/settings_screen.dart';
import '../transactions/transaction_form_screen.dart';
import '../voice/voice_input_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.active = true});

  final bool active;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  bool _addOpen = false;
  late final AnimationController _menuController;

  @override
  void initState() {
    super.initState();
    _menuController = AnimationController(
      vsync: this,
      duration: AppMotion.medium,
      reverseDuration: AppMotion.short,
    );
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active && !widget.active && _addOpen) {
      _closeAdd();
    }
  }

  @override
  void dispose() {
    _menuController.dispose();
    super.dispose();
  }

  void _toggleAdd() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_addOpen) {
      _closeAdd();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _addOpen = true);
    _menuController.forward();
  }

  void _closeAdd() {
    if (!_addOpen) return;
    setState(() => _addOpen = false);
    _menuController.reverse();
  }

  void _openTransactionForm(String type) {
    _closeAdd();
    TransactionFormScreen.show(context, initialType: type);
  }

  Future<void> _openVoiceInput() async {
    _closeAdd();
    HapticFeedback.heavyImpact();
    await VoiceInputScreen.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);
    final txAsync = ref.watch(transactionsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;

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
      body: Stack(
        children: [
          Positioned.fill(
            child: walletsAsync.when(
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
                      padding: const EdgeInsets.only(bottom: 120),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: _BalanceHero(total: total),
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
                        const Padding(
                          padding: EdgeInsets.fromLTRB(20, 28, 20, 10),
                          child: LedgerSectionTitle('Transaksi terbaru'),
                        ),
                        if (recent.isEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(
                                  AppShapes.largeIncreased,
                                ),
                                border: Border.all(
                                  color: cs.outlineVariant.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: cs.surfaceContainerHigh,
                                      borderRadius: BorderRadius.circular(
                                        AppShapes.medium,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.receipt_long_rounded,
                                      color: cs.onSurfaceVariant,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Text(
                                      'Belum ada transaksi',
                                      style: tt.bodyMedium?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Material(
                              color: cs.surfaceContainerLow,
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppShapes.largeIncreased,
                                ),
                                side: BorderSide(
                                  color: cs.outlineVariant.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ),
                              child: Column(
                                children: [
                                  for (var i = 0; i < recent.length; i++) ...[
                                    if (i > 0)
                                      Divider(
                                        height: 1,
                                        indent: 76,
                                        endIndent: 16,
                                        color: cs.outlineVariant.withValues(
                                          alpha: 0.35,
                                        ),
                                      ),
                                    _TransactionTile(
                                      tx: recent[i],
                                      categories: categories,
                                      brightness: brightness,
                                      isDark: isDark,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _menuController,
              builder: (context, _) {
                final value = _menuController.value;
                if (value <= 0.001) return const SizedBox.shrink();
                return IgnorePointer(
                  ignoring: !_addOpen,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _closeAdd,
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.2 * value),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedBuilder(
              animation: _menuController,
              builder: (context, _) => _buildQuickAddMenu(Theme.of(context)),
            ),
            GestureDetector(
              onLongPress: _openVoiceInput,
              child: FloatingActionButton(
                heroTag: null,
                tooltip: _addOpen ? 'Tutup menu' : 'Tambah transaksi',
                onPressed: _toggleAdd,
                child: AnimatedRotation(
                  turns: _addOpen ? 0.125 : 0,
                  duration: AppMotion.medium,
                  curve: AppMotion.emphasized,
                  child: const Icon(Icons.add_rounded),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAddMenu(ThemeData theme) {
    final progress = _menuController.value;
    if (progress <= 0.001 && !_addOpen) return const SizedBox.shrink();
    const actions = <({String label, IconData icon, String type})>[
      (label: 'Dana Masuk', icon: Icons.south_west_rounded, type: 'income'),
      (label: 'Dana Keluar', icon: Icons.north_east_rounded, type: 'expense'),
      (label: 'Transfer', icon: Icons.swap_horiz_rounded, type: 'transfer'),
    ];
    final hintT = AppMotion.emphasized.transform(progress.clamp(0.0, 1.0));
    return IgnorePointer(
      ignoring: !_addOpen,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < actions.length; i++) ...[
              Builder(
                builder: (context) {
                  final action = actions[i];
                  final begin = (actions.length - 1 - i) * 0.08;
                  final interval = Interval(
                    begin,
                    begin + 0.72,
                    curve: AppMotion.emphasized,
                  );
                  final t = interval.transform(progress.clamp(0.0, 1.0));
                  return Transform.translate(
                    offset: Offset(0, 16 * (1 - t)),
                    child: Opacity(
                      opacity: t.clamp(0.0, 1.0),
                      child: _QuickAddAction(
                        label: action.label,
                        icon: action.icon,
                        onTap: () => _openTransactionForm(action.type),
                      ),
                    ),
                  );
                },
              ),
              if (i < actions.length - 1) const SizedBox(height: 4),
            ],
            const SizedBox(height: 6),
            Opacity(
              opacity: hintT.clamp(0.0, 1.0),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(AppShapes.medium),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.45,
                    ),
                  ),
                ),
                child: Text(
                  'Tahan + untuk input suara',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAddAction extends StatelessWidget {
  const _QuickAddAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ExpressivePress(
      haptic: true,
      pressedScale: 0.97,
      child: Material(
        color: cs.surfaceContainerHigh,
        elevation: 0,
        shape: StadiumBorder(
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 20, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer,
                      borderRadius: BorderRadius.circular(AppShapes.medium),
                    ),
                    child: Icon(icon, color: cs.onSecondaryContainer, size: 19),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: tt.labelLarge?.copyWith(
                      color: cs.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? cs.primaryContainer : cs.inverseSurface;
    final foreground = isDark ? cs.onPrimaryContainer : cs.onInverseSurface;
    final tickColor = isDark ? cs.primary : cs.primaryContainer;

    return Material(
      color: background,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppShapes.extraLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                LedgerTick(height: 16, color: tickColor),
                const SizedBox(width: 10),
                Text(
                  'Saldo',
                  style: tt.labelLarge?.copyWith(
                    color: foreground.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                CurrencyFormat.idr(total),
                style: tt.headlineLarge?.copyWith(color: foreground),
              ),
            ),
            const SizedBox(height: 16),
            Divider(
              height: 1,
              thickness: 1,
              color: foreground.withValues(alpha: 0.16),
            ),
            const SizedBox(height: 12),
            Text(
              'Total seluruh dompet',
              style: tt.bodySmall?.copyWith(
                color: foreground.withValues(alpha: 0.68),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.tx,
    required this.categories,
    required this.brightness,
    required this.isDark,
  });

  final Transaction tx;
  final List<Category> categories;
  final Brightness brightness;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final cat = categories.where((c) => c.id == tx.categoryId).firstOrNull;
    final isIncome = tx.type == 'income';
    final isTransfer = tx.type == 'transfer';
    final sign = isIncome ? '+' : (isTransfer ? '' : '-');
    final semantic = AppColors.readableAccent(
      isIncome
          ? AppColors.income
          : (isTransfer ? AppColors.transfer : AppColors.expense),
      brightness,
    );
    final iconColor = cat != null && !isTransfer
        ? AppColors.readableAccent(Color(cat.color), brightness)
        : semantic;
    final iconData = cat != null && !isTransfer
        ? AppIcons.resolve(cat.icon)
        : (isTransfer
              ? Icons.swap_horiz_rounded
              : (isIncome
                    ? Icons.south_west_rounded
                    : Icons.north_east_rounded));
    final title = tx.title.isNotEmpty
        ? tx.title
        : (isTransfer ? 'Transfer' : (cat?.name ?? 'Tanpa kategori'));

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: isDark ? 0.16 : 0.1),
          borderRadius: BorderRadius.circular(AppShapes.medium),
        ),
        child: Icon(iconData, color: iconColor, size: 21),
      ),
      title: Text(title, style: tt.titleSmall),
      subtitle: Text(
        DateFormat('dd MMM yyyy', 'id_ID').format(tx.date),
        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
      ),
      trailing: Text(
        '$sign${CurrencyFormat.idr(tx.amount)}',
        style: tt.titleSmall?.copyWith(
          color: semantic,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: () => TransactionFormScreen.show(context, transaction: tx),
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
    final accent = AppColors.readableAccent(
      color,
      Theme.of(context).brightness,
    );
    return ExpressivePress(
      pressedScale: 0.98,
      child: Material(
        color: cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
          side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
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
                    Icon(icon, color: accent, size: 17),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        style: tt.labelMedium?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    CurrencyFormat.compactIdr(amount),
                    style: tt.titleLarge?.copyWith(color: cs.onSurface),
                    maxLines: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
