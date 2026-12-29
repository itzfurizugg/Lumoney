import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/balance_utils.dart';
import '../../core/utils/currency_format.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../shared/app_icons.dart';
import '../../shared/widgets/app_bar_back_button.dart';
import '../../shared/widgets/app_fade_in.dart';
import '../../shared/widgets/expressive_press.dart';
import '../../shared/widgets/ledger.dart';
import '../../shared/widgets/spending_ring.dart';
import '../transactions/transaction_form_screen.dart';
import 'wallet_form_screen.dart';

enum _WalletRange { all, month, day }

class WalletDetailScreen extends ConsumerStatefulWidget {
  const WalletDetailScreen({super.key, required this.walletId});

  final String walletId;

  @override
  ConsumerState<WalletDetailScreen> createState() => _WalletDetailScreenState();
}

class _WalletDetailScreenState extends ConsumerState<WalletDetailScreen> {
  _WalletRange _range = _WalletRange.all;
  late DateTime _month;
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _day = DateTime(now.year, now.month, now.day);
  }

  bool _inRange(Transaction tx) {
    switch (_range) {
      case _WalletRange.all:
        return true;
      case _WalletRange.month:
        return tx.date.year == _month.year && tx.date.month == _month.month;
      case _WalletRange.day:
        return tx.date.year == _day.year &&
            tx.date.month == _day.month &&
            tx.date.day == _day.day;
    }
  }

  bool _isIncoming(Transaction tx, String walletId) {
    return (tx.type == 'income' && tx.walletId == walletId) ||
        (tx.type == 'transfer' && tx.toWalletId == walletId);
  }

  bool _isOutgoing(Transaction tx, String walletId) {
    return (tx.type == 'expense' && tx.walletId == walletId) ||
        (tx.type == 'transfer' && tx.walletId == walletId);
  }

  bool get _canGoNext {
    final now = DateTime.now();
    if (_range == _WalletRange.month) {
      return _month.isBefore(DateTime(now.year, now.month));
    }
    if (_range == _WalletRange.day) {
      return _day.isBefore(DateTime(now.year, now.month, now.day));
    }
    return false;
  }

  void _previousPeriod() {
    setState(() {
      if (_range == _WalletRange.month) {
        _month = DateTime(_month.year, _month.month - 1);
      } else if (_range == _WalletRange.day) {
        _day = DateTime(_day.year, _day.month, _day.day - 1);
      }
    });
  }

  void _nextPeriod() {
    if (!_canGoNext) return;
    setState(() {
      if (_range == _WalletRange.month) {
        _month = DateTime(_month.year, _month.month + 1);
      } else if (_range == _WalletRange.day) {
        _day = DateTime(_day.year, _day.month, _day.day + 1);
      }
    });
  }

  Future<void> _pickPeriod() async {
    if (_range == _WalletRange.month) {
      final picked = await showModalBottomSheet<DateTime>(
        context: context,
        showDragHandle: true,
        builder: (_) => _MonthPickerSheet(initialMonth: _month),
      );
      if (picked == null || !mounted) return;
      setState(() => _month = DateTime(picked.year, picked.month));
    } else if (_range == _WalletRange.day) {
      final picked = await showDatePicker(
        context: context,
        initialDate: _day,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (picked == null || !mounted) return;
      setState(() => _day = DateTime(picked.year, picked.month, picked.day));
    }
  }

  String _periodLabel() {
    if (_range == _WalletRange.month) {
      return DateFormat('MMMM yyyy', 'id_ID').format(_month);
    }
    return DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(_day);
  }

  @override
  Widget build(BuildContext context) {
    final walletsAsync = ref.watch(walletsProvider);
    final txAsync = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final wallets = walletsAsync.valueOrNull ?? [];
    final wallet = wallets.where((w) => w.id == widget.walletId).firstOrNull;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    if (wallet == null) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBarBackButton(),
          leadingWidth: 60,
          title: const Text('Riwayat dompet'),
        ),
        body: Center(
          child: walletsAsync.isLoading
              ? const CircularProgressIndicator()
              : Text(
                  'Dompet tidak ditemukan',
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
        ),
      );
    }

    final allTransactions = txAsync.valueOrNull ?? [];
    final transactionsLoading =
        txAsync.isLoading && txAsync.valueOrNull == null;
    final balance = walletBalance(wallet, allTransactions);
    final walletTx = allTransactions
        .where((tx) => tx.walletId == wallet.id || tx.toWalletId == wallet.id)
        .where(_inRange)
        .toList();

    var income = 0;
    var outflow = 0;
    for (final tx in walletTx) {
      if (_isIncoming(tx, wallet.id)) {
        income += tx.amount;
      } else if (_isOutgoing(tx, wallet.id)) {
        outflow += tx.amount;
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarBackButton(),
        leadingWidth: 60,
        title: Text(wallet.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Edit dompet',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => WalletFormScreen(wallet: wallet),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: AppFadeIn(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          children: [
            _WalletSpendingHero(
              wallet: wallet,
              balance: balance,
              outflow: outflow,
              transactions: walletTx,
              categories: categories,
            ),
            const SizedBox(height: 20),
            _RangeSwitch(
              selected: _range,
              onChanged: (range) => setState(() => _range = range),
            ),
            if (_range != _WalletRange.all) ...[
              const SizedBox(height: 12),
              _PeriodSelector(
                caption: _range == _WalletRange.month
                    ? 'Periode bulan'
                    : 'Periode hari',
                label: _periodLabel(),
                canGoNext: _canGoNext,
                onPrevious: _previousPeriod,
                onNext: _nextPeriod,
                onTapLabel: _pickPeriod,
              ),
            ],
            const SizedBox(height: 16),
            _PeriodSummary(income: income, outflow: outflow),
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 24, 4, 10),
              child: LedgerSectionTitle('Riwayat transaksi'),
            ),
            if (transactionsLoading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (walletTx.isEmpty)
              _EmptyHistory(hasFilter: _range != _WalletRange.all)
            else
              _TransactionList(
                transactions: walletTx,
                wallet: wallet,
                wallets: wallets,
                categories: categories,
              ),
          ],
        ),
      ),
    );
  }
}

class _WalletSpendingHero extends StatelessWidget {
  const _WalletSpendingHero({
    required this.wallet,
    required this.balance,
    required this.outflow,
    required this.transactions,
    required this.categories,
  });
  final Wallet wallet;
  final int balance;
  final int outflow;
  final List<Transaction> transactions;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final totals = <String, int>{};
    for (final tx in transactions.where((tx) => tx.type == 'expense')) {
      final categoryId = tx.categoryId;
      if (categoryId == null) continue;
      totals[categoryId] = (totals[categoryId] ?? 0) + tx.amount;
    }
    final ranked = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final palette = [
      cs.primary,
      cs.tertiary,
      cs.secondary,
      AppColors.income,
      AppColors.expense,
    ];
    final segments = <SpendingRingSegment>[];
    for (var i = 0; i < ranked.length && i < palette.length; i++) {
      segments.add(SpendingRingSegment(ranked[i].value.toDouble(), palette[i]));
    }
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppShapes.extraLarge),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
        child: Column(
          children: [
            SpendingRing(
              segments: segments.isEmpty
                  ? [SpendingRingSegment(1, cs.primary)]
                  : segments,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Saldo saat ini',
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormat.idr(balance),
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Pengeluaran ${CurrencyFormat.idr(outflow)}',
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _RangeSwitch extends StatelessWidget {
  const _RangeSwitch({required this.selected, required this.onChanged});

  final _WalletRange selected;
  final ValueChanged<_WalletRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    const options = <({_WalletRange value, String label})>[
      (value: _WalletRange.all, label: 'Semua'),
      (value: _WalletRange.month, label: 'Bulan'),
      (value: _WalletRange.day, label: 'Hari'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tampilkan berdasarkan',
          style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _RangeOption(
                  label: options[i].label,
                  selected: selected == options[i].value,
                  onTap: () => onChanged(options[i].value),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _RangeOption extends StatelessWidget {
  const _RangeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ExpressivePress(
      pressedScale: 0.98,
      child: Material(
        color: selected ? cs.secondaryContainer : cs.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.large),
          side: BorderSide(
            color: selected
                ? cs.secondaryContainer
                : cs.outlineVariant.withValues(alpha: 0.55),
            width: selected ? 1.2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Center(
              child: Text(
                label,
                style: tt.labelLarge?.copyWith(
                  color: selected
                      ? cs.onSecondaryContainer
                      : cs.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.caption,
    required this.label,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
    required this.onTapLabel,
  });

  final String caption;
  final String label;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onTapLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Material(
      color: cs.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Sebelumnya',
            icon: const Icon(Icons.chevron_left_rounded),
            onPressed: onPrevious,
          ),
          Expanded(
            child: InkWell(
              onTap: onTapLabel,
              borderRadius: BorderRadius.circular(AppShapes.small),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      caption,
                      style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(label, style: tt.titleSmall),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Berikutnya',
            icon: const Icon(Icons.chevron_right_rounded),
            onPressed: canGoNext ? onNext : null,
          ),
        ],
      ),
    );
  }
}

class _PeriodSummary extends StatelessWidget {
  const _PeriodSummary({required this.income, required this.outflow});

  final int income;
  final int outflow;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    return Material(
      color: cs.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _SummaryStat(
                label: 'Masuk',
                amount: income,
                icon: Icons.south_west_rounded,
                color: AppColors.readableAccent(AppColors.income, brightness),
              ),
            ),
            Container(
              width: 1,
              height: 40,
              color: cs.outlineVariant.withValues(alpha: 0.45),
            ),
            Expanded(
              child: _SummaryStat(
                label: 'Keluar',
                amount: outflow,
                icon: Icons.north_east_rounded,
                color: AppColors.readableAccent(AppColors.expense, brightness),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
  });

  final String label;
  final int amount;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormat.idr(amount),
              style: tt.titleMedium?.copyWith(color: cs.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionList extends StatelessWidget {
  const _TransactionList({
    required this.transactions,
    required this.wallet,
    required this.wallets,
    required this.categories,
  });

  final List<Transaction> transactions;
  final Wallet wallet;
  final List<Wallet> wallets;
  final List<Category> categories;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    return Material(
      color: cs.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          for (var i = 0; i < transactions.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 76,
                endIndent: 16,
                color: cs.outlineVariant.withValues(alpha: 0.35),
              ),
            _WalletTransactionTile(
              tx: transactions[i],
              wallet: wallet,
              wallets: wallets,
              categories: categories,
              brightness: brightness,
              isDark: isDark,
            ),
          ],
        ],
      ),
    );
  }
}

class _WalletTransactionTile extends StatelessWidget {
  const _WalletTransactionTile({
    required this.tx,
    required this.wallet,
    required this.wallets,
    required this.categories,
    required this.brightness,
    required this.isDark,
  });

  final Transaction tx;
  final Wallet wallet;
  final List<Wallet> wallets;
  final List<Category> categories;
  final Brightness brightness;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final cat = categories.where((c) => c.id == tx.categoryId).firstOrNull;
    final isTransfer = tx.type == 'transfer';
    final incoming =
        (tx.type == 'income' && tx.walletId == wallet.id) ||
        (isTransfer && tx.toWalletId == wallet.id);
    final sign = incoming ? '+' : '-';
    final semantic = AppColors.readableAccent(
      tx.type == 'income'
          ? AppColors.income
          : (tx.type == 'expense' ? AppColors.expense : AppColors.transfer),
      brightness,
    );
    final iconColor = cat != null && !isTransfer
        ? AppColors.readableAccent(Color(cat.color), brightness)
        : semantic;
    final iconData = cat != null && !isTransfer
        ? AppIcons.resolve(cat.icon)
        : (isTransfer
              ? Icons.swap_horiz_rounded
              : (incoming
                    ? Icons.south_west_rounded
                    : Icons.north_east_rounded));
    final fallbackTitle = isTransfer
        ? (incoming ? 'Transfer masuk' : 'Transfer keluar')
        : (cat?.name ?? 'Tanpa kategori');
    final title = tx.title.isNotEmpty ? tx.title : fallbackTitle;

    var subtitle = DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(tx.date);
    if (isTransfer) {
      final otherId = incoming ? tx.walletId : tx.toWalletId;
      final other = wallets.where((w) => w.id == otherId).firstOrNull;
      if (other != null) {
        subtitle = '$subtitle • ${incoming ? 'dari' : 'ke'} ${other.name}';
      }
    }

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
      title: Text(
        title,
        style: tt.titleSmall,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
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

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.hasFilter});

  final bool hasFilter;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppShapes.largeIncreased),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(AppShapes.medium),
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
              hasFilter
                  ? 'Belum ada transaksi pada periode ini.'
                  : 'Belum ada transaksi di dompet ini.',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthPickerSheet extends StatefulWidget {
  const _MonthPickerSheet({required this.initialMonth});

  final DateTime initialMonth;

  @override
  State<_MonthPickerSheet> createState() => _MonthPickerSheetState();
}

class _MonthPickerSheetState extends State<_MonthPickerSheet> {
  late int _year = widget.initialMonth.year;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pilih bulan', style: tt.titleLarge),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppShapes.large),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Tahun sebelumnya',
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => setState(() => _year--),
                  ),
                  Expanded(
                    child: Center(child: Text('$_year', style: tt.titleMedium)),
                  ),
                  IconButton(
                    tooltip: 'Tahun berikutnya',
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => setState(() => _year++),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              childAspectRatio: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (var month = 1; month <= 12; month++)
                  _MonthCell(
                    label: DateFormat(
                      'MMM',
                      'id_ID',
                    ).format(DateTime(_year, month)),
                    selected:
                        _year == widget.initialMonth.year &&
                        month == widget.initialMonth.month,
                    onTap: () => Navigator.pop(context, DateTime(_year, month)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return ExpressivePress(
      pressedScale: 0.97,
      child: Material(
        color: selected ? cs.secondaryContainer : cs.surfaceContainerHigh,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppShapes.medium),
          side: BorderSide(
            color: selected
                ? cs.secondaryContainer
                : cs.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: tt.labelLarge?.copyWith(
                color: selected ? cs.onSecondaryContainer : cs.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
