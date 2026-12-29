import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lumoney/features/insights/monthly_report.dart';
import 'package:lumoney/features/insights/recap_hero.dart';
import 'package:lumoney/features/insights/recap_motif.dart';

void main() {
  test('every month has a unique recap palette and motif', () {
    final styles = [
      for (var month = 1; month <= 12; month++) RecapStyle.forMonth(month),
    ];

    expect(styles.map((style) => style.motif).toSet(), hasLength(12));
    expect(styles.map((style) => style.background).toSet(), hasLength(12));
    expect(styles.map((style) => style.foreground).toSet(), hasLength(12));
    expect(styles.map((style) => style.badgeBackground).toSet(), hasLength(12));
    expect(
      styles.map((style) => style.accents.join('/')).toSet(),
      hasLength(12),
    );

    final march = RecapStyle.forMonth(3);
    final october = RecapStyle.forMonth(10);
    expect(march.motif, isNot(october.motif));
    expect(march.background, isNot(october.background));
  });

  testWidgets('all monthly motifs paint without errors', (tester) async {
    for (var month = 1; month <= 12; month++) {
      final style = RecapStyle.forMonth(month);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                height: 180,
                child: RecapMotif(style: style, progress: 0.5, energy: 0.4),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));

      expect(
        tester.takeException(),
        isNull,
        reason: 'month $month (${style.motif})',
      );
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('long month names scale down to fit the recap card', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              height: 84,
              child: RecapHeroContent(
                report: MonthlyReportData(
                  year: 2026,
                  month: 9,
                  income: 0,
                  expense: 0,
                  net: 0,
                  txCount: 0,
                  prevExpense: 0,
                  topCategories: [],
                  biggestTitle: null,
                  biggestAmount: null,
                  topDayName: null,
                  topDayAmount: null,
                ),
                progress: 0,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.text('SEPTEMBER'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RecapHeroContent),
        matching: find.byType(FittedBox),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
  });
}
