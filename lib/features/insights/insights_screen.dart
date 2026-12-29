import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme.dart';
import '../../data/providers.dart';
import '../../shared/widgets/app_fade_in.dart';
import '../../shared/widgets/ledger.dart';
import 'monthly_recap_screen.dart';
import 'monthly_report.dart';
import 'recap_hero.dart';
import 'wrapped_story_screen.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key, this.active = true});

  final bool active;

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  String? _autoRevealKeyTried;

  Future<void> _playWrapped(MonthlyReportData report) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(wrappedSeenKey(report), true);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WrappedStoryScreen(report: report),
      ),
    );
  }

  Future<void> _maybeAutoReveal(MonthlyReportData report) async {
    final prefs = await SharedPreferences.getInstance();
    final key = wrappedSeenKey(report);
    if (prefs.getBool(key) ?? false) return;
    if (!mounted) return;
    await _playWrapped(report);
  }

  void _scheduleAutoReveal(MonthlyReportData report) {
    if (!widget.active) return;
    final key = wrappedSeenKey(report);
    if (_autoRevealKeyTried == key) return;
    _autoRevealKeyTried = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeAutoReveal(report);
    });
  }

  @override
  Widget build(BuildContext context) {
    final txAsync = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final cs = Theme.of(context).colorScheme;
    final pageBackground = cs.surface;
    final titleColor = cs.onSurface;

    final transactions = txAsync.valueOrNull;
    final reports = transactions == null
        ? const <MonthlyReportData>[]
        : buildMonthlyReports(
            transactions: transactions,
            categories: categories,
          );
    MonthlyReportData? latest;
    for (final report in reports) {
      if (report.hasData) {
        latest = report;
        break;
      }
    }
    if (latest != null) {
      _scheduleAutoReveal(latest);
    }

    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: pageBackground,
        surfaceTintColor: Colors.transparent,
        foregroundColor: titleColor,
        title: const Text('LumiAI'),
      ),
      body: txAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (_) {
          final grouped = <int, List<MonthlyReportData>>{};
          for (final report in reports) {
            grouped.putIfAbsent(report.year, () => []).add(report);
          }
          return AppFadeIn(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
              children: [
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: _InsightsIntro(),
                ),
                for (final yearEntry in grouped.entries) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
                    child: LedgerSectionTitle('${yearEntry.key}'),
                  ),
                  for (final report in yearEntry.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SizedBox(
                        height: 84,
                        child: RecapHero(
                          report: report,
                          progress: 0,
                          onTap: () {
                            Navigator.of(context)
                                .push(MonthlyRecapScreen.route(report));
                          },
                        ),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InsightsIntro extends StatelessWidget {
  const _InsightsIntro();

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
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LedgerSectionTitle('Rekap bulanan'),
            const SizedBox(height: 8),
            Text(
              'Pantau pemasukan, pengeluaran, dan kebiasaan tiap bulan.',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
