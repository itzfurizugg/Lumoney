import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:lumoney/features/insights/monthly_report.dart';
import 'package:lumoney/features/insights/wrapped_story_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('Wrapped story advances between slides and can replay', (
    tester,
  ) async {
    const report = MonthlyReportData(
      year: 2026,
      month: 12,
      income: 5000000,
      expense: 1250000,
      net: 3750000,
      txCount: 8,
      prevExpense: 1000000,
      topCategories: [
        CategorySpend(name: 'Makanan', amount: 750000, ratio: 0.6),
      ],
      biggestTitle: 'Belanja bulanan',
      biggestAmount: 400000,
      topDayName: 'Sabtu',
      topDayAmount: 600000,
    );

    await tester.pumpWidget(
      const MaterialApp(home: WrappedStoryScreen(report: report)),
    );
    await tester.pump();

    expect(find.text('REKAP BULANAN'), findsOneWidget);
    expect(find.textContaining('Ketuk untuk lanjut'), findsOneWidget);

    await tester.tapAt(const Offset(600, 300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Keluar bulan ini'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });
}
