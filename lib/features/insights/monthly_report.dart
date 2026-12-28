import 'package:material_ui/material_ui.dart';

import '../../data/database/app_database.dart';

enum RecapMotifKind { rings, arcs, sunburst, chevrons }

const String recapMonthFontFamily = 'FugazOne';
const String recapDisplayFontFamily = 'FunnelDisplay';

class RecapStyle {
  const RecapStyle({
    required this.background,
    required this.foreground,
    required this.badgeBackground,
    required this.badgeForeground,
    required this.accents,
    required this.motif,
  });

  final Color background;
  final Color foreground;
  final Color badgeBackground;
  final Color badgeForeground;
  final List<Color> accents;
  final RecapMotifKind motif;

  static const _lime = RecapStyle(
    background: Color(0xFFD7F83F),
    foreground: Color(0xFF222047),
    badgeBackground: Color(0xFF222047),
    badgeForeground: Color(0xFFD7F83F),
    accents: [Color(0xFF744CFF), Color(0xFFEEE5FF)],
    motif: RecapMotifKind.rings,
  );

  static const _purple = RecapStyle(
    background: Color(0xFF3C20A1),
    foreground: Color(0xFFFFDCF4),
    badgeBackground: Color(0xFFFFDCF4),
    badgeForeground: Color(0xFF3C20A1),
    accents: [Color(0xFFFF8FCB), Color(0xFFFFBD6B)],
    motif: RecapMotifKind.arcs,
  );

  static const _pink = RecapStyle(
    background: Color(0xFFFF95CA),
    foreground: Color(0xFF391870),
    badgeBackground: Color(0xFF391870),
    badgeForeground: Color(0xFFFF95CA),
    accents: [Color(0xFFFADF54), Color(0xFF5226CE)],
    motif: RecapMotifKind.sunburst,
  );

  static const _orange = RecapStyle(
    background: Color(0xFFFFAE61),
    foreground: Color(0xFF392052),
    badgeBackground: Color(0xFF392052),
    badgeForeground: Color(0xFFFFAE61),
    accents: [Color(0xFFE74174), Color(0xFFF6DBFD)],
    motif: RecapMotifKind.chevrons,
  );

  static RecapStyle forMonth(int month) {
    switch (month) {
      case 1:
        return _lime;
      case 10:
        return _orange;
      case 11:
        return _pink;
      case 12:
        return _purple;
      default:
        return switch (month % 4) {
          0 => _purple,
          1 => _lime,
          2 => _pink,
          _ => _orange,
        };
    }
  }
}

class CategorySpend {
  const CategorySpend({
    required this.name,
    required this.amount,
    required this.ratio,
  });

  final String name;
  final int amount;
  final double ratio;
}

class MonthlyReportData {
  const MonthlyReportData({
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.net,
    required this.txCount,
    required this.prevExpense,
    required this.topCategories,
    required this.biggestTitle,
    required this.biggestAmount,
    required this.topDayName,
    required this.topDayAmount,
  });

  final int year;
  final int month;
  final int income;
  final int expense;
  final int net;
  final int txCount;
  final int prevExpense;
  final List<CategorySpend> topCategories;
  final String? biggestTitle;
  final int? biggestAmount;
  final String? topDayName;
  final int? topDayAmount;

  bool get hasData => txCount > 0 || income > 0 || expense > 0;

  bool get isCurrentMonth {
    final now = DateTime.now();
    return now.year == year && now.month == month;
  }

  String get monthNumber => month.toString().padLeft(2, '0');

  static const _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  String get monthName => _monthNames[month - 1].toUpperCase();

  String get monthYearLabel => '${_monthNames[month - 1]} $year';

  double? get expenseChangePct {
    if (prevExpense <= 0) return null;
    return (expense - prevExpense) / prevExpense * 100;
  }

  int get averagePerTransaction {
    final spendingCount = txCount;
    if (spendingCount <= 0) return 0;
    return (expense / spendingCount).round();
  }

  RecapStyle get style => RecapStyle.forMonth(month);
}

MonthlyReportData buildMonthlyReport({
  required List<Transaction> transactions,
  required List<Category> categories,
  required int year,
  required int month,
}) {
  final monthTx = transactions
      .where((t) => t.date.year == year && t.date.month == month)
      .toList();
  final nonTransfer = monthTx.where((t) => t.type != 'transfer').toList();
  final income = nonTransfer
      .where((t) => t.type == 'income')
      .fold<int>(0, (s, t) => s + t.amount);
  final expense = nonTransfer
      .where((t) => t.type == 'expense')
      .fold<int>(0, (s, t) => s + t.amount);

  final prev = DateTime(year, month - 1);
  final prevExpense = transactions
      .where(
        (t) =>
            t.date.year == prev.year &&
            t.date.month == prev.month &&
            t.type == 'expense',
      )
      .fold<int>(0, (s, t) => s + t.amount);

  final expenses = nonTransfer.where((t) => t.type == 'expense').toList();
  final byCategory = <String, int>{};
  for (final t in expenses) {
    final key = t.categoryId ?? '_none';
    byCategory[key] = (byCategory[key] ?? 0) + t.amount;
  }
  final sortedCategories = byCategory.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final topCategories = sortedCategories.take(5).map((entry) {
    final category = categories.where((c) => c.id == entry.key).firstOrNull;
    return CategorySpend(
      name: category?.name ?? 'Tanpa kategori',
      amount: entry.value,
      ratio: expense <= 0 ? 0 : entry.value / expense,
    );
  }).toList();

  Transaction? biggest;
  for (final t in expenses) {
    if (biggest == null || t.amount > biggest.amount) biggest = t;
  }
  String? biggestTitle;
  if (biggest != null) {
    if (biggest.title.isNotEmpty) {
      biggestTitle = biggest.title;
    } else {
      final category = categories
          .where((c) => c.id == biggest!.categoryId)
          .firstOrNull;
      biggestTitle = category?.name ?? 'Transaksi';
    }
  }

  final byDay = <int, int>{};
  for (final t in expenses) {
    byDay[t.date.weekday] = (byDay[t.date.weekday] ?? 0) + t.amount;
  }
  MapEntry<int, int>? topDay;
  for (final entry in byDay.entries) {
    if (topDay == null || entry.value > topDay.value) topDay = entry;
  }
  const dayNames = {
    1: 'Senin',
    2: 'Selasa',
    3: 'Rabu',
    4: 'Kamis',
    5: 'Jumat',
    6: 'Sabtu',
    7: 'Minggu',
  };

  return MonthlyReportData(
    year: year,
    month: month,
    income: income,
    expense: expense,
    net: income - expense,
    txCount: monthTx.length,
    prevExpense: prevExpense,
    topCategories: topCategories,
    biggestTitle: biggestTitle,
    biggestAmount: biggest?.amount,
    topDayName: topDay == null ? null : dayNames[topDay.key],
    topDayAmount: topDay?.value,
  );
}

List<MonthlyReportData> buildMonthlyReports({
  required List<Transaction> transactions,
  required List<Category> categories,
}) {
  final months = <String, DateTime>{};
  for (final t in transactions) {
    final key = '${t.date.year}-${t.date.month}';
    months[key] = DateTime(t.date.year, t.date.month);
  }
  if (months.isEmpty) {
    final now = DateTime.now();
    months['${now.year}-${now.month}'] = DateTime(now.year, now.month);
  }
  final sorted = months.values.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final date in sorted)
      buildMonthlyReport(
        transactions: transactions,
        categories: categories,
        year: date.year,
        month: date.month,
      ),
  ];
}
