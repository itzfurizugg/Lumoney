import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lumoney/app/theme.dart';
import 'package:lumoney/data/database/app_database.dart';
import 'package:lumoney/data/providers.dart';
import 'package:lumoney/features/wallets/wallet_detail_screen.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('wallet detail filters history by all, month, and day', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9);
    final yesterday = today.subtract(const Duration(days: 1));
    final older = DateTime(now.year, now.month - 2, 15);
    final sameMonth =
        yesterday.month == today.month && yesterday.year == today.year;

    final wallet = Wallet(
      id: 'w1',
      name: 'BCA',
      icon: 'bank',
      color: 0xFF1565C0,
      initialBalance: 1000000,
      isArchived: false,
      createdAt: older,
    );
    final transactions = <Transaction>[
      Transaction(
        id: 't1',
        type: 'income',
        title: 'Gaji hari ini',
        amount: 500000,
        walletId: 'w1',
        date: today,
        note: '',
        createdAt: today,
      ),
      Transaction(
        id: 't2',
        type: 'expense',
        title: 'Kopi kemarin',
        amount: 30000,
        walletId: 'w1',
        date: yesterday,
        note: '',
        createdAt: yesterday,
      ),
      Transaction(
        id: 't3',
        type: 'expense',
        title: 'Belanja lama',
        amount: 120000,
        walletId: 'w1',
        date: older,
        note: '',
        createdAt: older,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          walletsProvider.overrideWith((ref) => Stream.value([wallet])),
          categoriesProvider.overrideWith((ref) => Stream.value(<Category>[])),
          transactionsProvider.overrideWith(
            (ref) => Stream.value(transactions),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const WalletDetailScreen(walletId: 'w1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gaji hari ini'), findsOneWidget);
    expect(find.text('Kopi kemarin'), findsOneWidget);
    expect(find.text('Belanja lama'), findsOneWidget);

    await tester.tap(find.text('Bulan'));
    await tester.pumpAndSettle();
    expect(find.text('Gaji hari ini'), findsOneWidget);
    expect(find.text('Belanja lama'), findsNothing);
    expect(
      find.text('Kopi kemarin'),
      sameMonth ? findsOneWidget : findsNothing,
    );

    await tester.tap(find.text('Hari'));
    await tester.pumpAndSettle();
    expect(find.text('Gaji hari ini'), findsOneWidget);
    expect(find.text('Kopi kemarin'), findsNothing);
    expect(find.text('Belanja lama'), findsNothing);

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    expect(find.text('Belanja lama'), findsOneWidget);
  });
}
