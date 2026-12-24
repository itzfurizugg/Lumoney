import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/currency_format.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../shared/widgets/app_fade_in.dart';
import 'savings_detail_screen.dart';
import 'savings_form_screen.dart';
import 'savings_hero.dart';

class SavingsScreen extends ConsumerWidget {
  const SavingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(savingsGoalsProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Celengan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Tambah Celengan',
            onPressed: () => SavingsFormScreen.show(context),
          ),
        ],
      ),
      body: goalsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (goals) {
          if (goals.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(
                        Icons.savings_outlined,
                        size: 36,
                        color: cs.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Belum ada celengan', style: tt.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      'Buat target tabungan pertamamu.',
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          final totalSaved = goals.fold<int>(0, (sum, g) {
            final entries =
                ref.watch(savingsEntriesProvider(g.id)).valueOrNull ?? [];
            return sum + entries.fold<int>(0, (s, e) => s + e.amount);
          });
          return AppFadeIn(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total terkumpul',
                          style: tt.labelLarge?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          CurrencyFormat.idr(totalSaved),
                          style: tt.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: cs.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${goals.length} celengan aktif',
                          style: tt.bodyMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ...goals.map(
                  (g) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _GoalCard(goal: g),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal});
  final SavingsGoal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries =
        ref.watch(savingsEntriesProvider(goal.id)).valueOrNull ?? [];
    final saved = entries.fold<int>(0, (s, e) => s + e.amount);

    return SavingsHero(
      goal: goal,
      saved: saved,
      progress: 0,
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SavingsDetailScreen(goalId: goal.id),
          ),
        );
      },
    );
  }
}
