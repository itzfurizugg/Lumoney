import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/providers.dart';
import '../../shared/widgets/app_fade_in.dart';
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
    final tt = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBackground = isDark ? cs.surface : const Color(0xFFF0F3FF);
    final titleColor = isDark ? cs.onSurface : const Color(0xFF211951);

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
        toolbarHeight: 64,
        titleSpacing: 24,
        title: Text(
          'LumiAI',
          style: TextStyle(
            fontFamily: recapDisplayFontFamily,
            fontSize: 32,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: titleColor,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: latest == null ? null : () => _playWrapped(latest!),
            icon: const Icon(Icons.replay_rounded, size: 18),
            label: const Text('Putar ulang'),
            style: TextButton.styleFrom(
              foregroundColor: titleColor,
              disabledForegroundColor: titleColor.withValues(alpha: 0.38),
              textStyle: tt.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
        ],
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
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              children: [
                for (final yearEntry in grouped.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 4),
                    child: Text(
                      '${yearEntry.key}',
                      style: TextStyle(
                        fontFamily: recapDisplayFontFamily,
                        fontSize: 16,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: titleColor,
                      ),
                    ),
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
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    MonthlyRecapScreen(report: report),
                              ),
                            );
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
