import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/utils/currency_format.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/savings_repository.dart';
import '../../shared/widgets/app_bar_back_button.dart';
import '../../shared/widgets/rupiah_field.dart';
import 'savings_form_screen.dart';
import 'savings_hero.dart';

class SavingsDetailScreen extends ConsumerStatefulWidget {
  const SavingsDetailScreen({super.key, required this.goalId});
  final String goalId;

  @override
  ConsumerState<SavingsDetailScreen> createState() =>
      _SavingsDetailScreenState();
}

class _SavingsDetailScreenState extends ConsumerState<SavingsDetailScreen> {
  bool _fabOpen = false;

  @override
  Widget build(BuildContext context) {
    final goalsAsync = ref.watch(savingsGoalsProvider);
    final goals = goalsAsync.valueOrNull ?? [];
    final goal = goals.where((g) => g.id == widget.goalId).firstOrNull;
    final entriesAsync = ref.watch(savingsEntriesProvider(widget.goalId));
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    if (goal == null) {
      return Scaffold(
        appBar: AppBar(leading: const AppBarBackButton(), leadingWidth: 60),
        body: Center(
          child: goalsAsync.isLoading
              ? const CircularProgressIndicator()
              : Text(
                  'Celengan tidak ditemukan',
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
        ),
      );
    }

    final entries = entriesAsync.valueOrNull ?? [];
    final saved = entries.fold<int>(0, (s, e) => s + e.amount);
    final target = goal.targetAmount;
    final remaining = (target - saved).clamp(0, target);
    final eta = _calcEta(entries, remaining, saved);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBarBackButton(),
        leadingWidth: 60,
        actions: [
          IconButton(
            tooltip: 'Edit celengan',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => SavingsFormScreen.show(context, goal: goal),
          ),
          IconButton(
            tooltip: 'Hapus celengan',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _deleteGoal(context, ref, goal),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AnimatedSlide(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            offset: _fabOpen ? Offset.zero : const Offset(0, 0.15),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: _fabOpen ? 1 : 0,
              child: IgnorePointer(
                ignoring: !_fabOpen,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _FabAction(
                      label: 'Tarik',
                      icon: Icons.remove,
                      onTap: () {
                        setState(() => _fabOpen = false);
                        _showEntryDialog(context, ref, goal, deposit: false);
                      },
                    ),
                    const SizedBox(height: 12),
                    _FabAction(
                      label: 'Setor',
                      icon: Icons.add,
                      onTap: () {
                        setState(() => _fabOpen = false);
                        _showEntryDialog(context, ref, goal, deposit: true);
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          ),
          FloatingActionButton(
            heroTag: 'savings-fab',
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            onPressed: () => setState(() => _fabOpen = !_fabOpen),
            child: Icon(_fabOpen ? Icons.close_rounded : Icons.add),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SavingsHero(goal: goal, saved: saved, progress: 1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: cs.tertiaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.schedule_rounded,
                        color: cs.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Perkiraan tercapai', style: tt.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            eta,
                            style: tt.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          if (goal.deadline != null)
                            Text(
                              'Tenggat: ${DateFormat('dd MMM yyyy', 'id_ID').format(goal.deadline!)}',
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
            child: Text('Riwayat', style: tt.titleMedium),
          ),
          if (entriesAsync.isLoading && entries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Belum ada setoran.',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            )
          else
            ...entries.map((e) {
              final isDeposit = e.amount >= 0;
              final color = isDeposit ? AppColors.income : AppColors.expense;
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 2,
                ),
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.12),
                  child: Icon(
                    isDeposit
                        ? Icons.south_west_rounded
                        : Icons.north_east_rounded,
                    color: color,
                    size: 20,
                  ),
                ),
                title: Text(
                  '${isDeposit ? '+' : '-'}${CurrencyFormat.idr(e.amount.abs())}',
                  style: tt.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  DateFormat('dd MMM yyyy', 'id_ID').format(e.date),
                ),
              );
            }),
        ],
      ),
    );
  }

  String _calcEta(List<SavingsEntry> entries, int remaining, int saved) {
    if (remaining <= 0) return 'Target tercapai';
    if (saved <= 0 || entries.isEmpty) return 'Belum cukup data';
    final firstDate = entries
        .map((e) => e.date)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final days = DateTime.now().difference(firstDate).inDays.clamp(1, 36500);
    final avgPerDay = saved / days;
    if (avgPerDay <= 0) return 'Belum cukup data';
    final daysLeft = (remaining / avgPerDay).ceil();
    final etaDate = DateTime.now().add(Duration(days: daysLeft));
    return DateFormat('dd MMM yyyy', 'id_ID').format(etaDate);
  }

  Future<void> _showEntryDialog(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal, {
    required bool deposit,
  }) async {
    final ctrl = TextEditingController();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) {
        final tt = Theme.of(ctx).textTheme;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(deposit ? 'Setor' : 'Tarik', style: tt.titleLarge),
              const SizedBox(height: 12),
              RupiahField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp)',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Simpan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    if (ok != true) return;
    final amount = int.tryParse(
      ctrl.text.replaceAll('.', '').replaceAll(',', ''),
    );
    if (amount == null || amount <= 0) return;
    await SavingsRepository(ref.read(databaseProvider)).addEntry(
      goalId: goal.id,
      amount: deposit ? amount : -amount,
      date: DateTime.now(),
    );
  }

  Future<void> _deleteGoal(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal,
  ) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final tt = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Hapus celengan?', style: tt.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'Semua riwayat setoran juga akan dihapus.',
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Hapus'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (ok == true) {
      await SavingsRepository(ref.read(databaseProvider)).deleteGoal(goal.id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _FabAction extends StatelessWidget {
  const _FabAction({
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
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: cs.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(label, style: tt.labelLarge),
          ),
        ),
        const SizedBox(width: 12),
        FloatingActionButton.small(
          heroTag: label,
          elevation: 0,
          backgroundColor: cs.secondaryContainer,
          foregroundColor: cs.onSecondaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          onPressed: onTap,
          child: Icon(icon),
        ),
      ],
    );
  }
}
