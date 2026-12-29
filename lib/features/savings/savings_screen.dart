import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../shared/widgets/app_fade_in.dart';
import '../../shared/widgets/expressive_press.dart';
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
                        color: cs.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(
                          AppShapes.extraLarge,
                        ),
                      ),
                      child: Icon(
                        Icons.savings_outlined,
                        size: 32,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Belum ada celengan', style: tt.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      'Buat target tabungan pertamamu.',
                      textAlign: TextAlign.center,
                      style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => SavingsFormScreen.show(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Buat Celengan'),
                    ),
                  ],
                ),
              ),
            );
          }
          return AppFadeIn(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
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

    return ExpressivePress(
      pressedScale: 0.98,
      child: SavingsHero(
        goal: goal,
        saved: saved,
        progress: 0,
        onTap: () {
          Navigator.of(context).push(SavingsDetailScreen.route(goal.id));
        },
      ),
    );
  }
}
