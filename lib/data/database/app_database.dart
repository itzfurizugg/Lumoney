import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Wallets, Categories, Transactions, SavingsGoals, SavingsEntries],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 3;

  static const _defaultCategories =
      <({String name, String type, String icon, int color})>[
        (name: 'Makanan', type: 'expense', icon: 'food', color: 0xFFEF6C00),
        (
          name: 'Transport',
          type: 'expense',
          icon: 'transport',
          color: 0xFF1565C0,
        ),
        (name: 'Belanja', type: 'expense', icon: 'shopping', color: 0xFFD81B60),
        (name: 'Tagihan', type: 'expense', icon: 'bill', color: 0xFF6A1B9A),
        (
          name: 'Hiburan',
          type: 'expense',
          icon: 'entertainment',
          color: 0xFF00897B,
        ),
        (name: 'Kesehatan', type: 'expense', icon: 'health', color: 0xFFC62828),
        (
          name: 'Pendidikan',
          type: 'expense',
          icon: 'education',
          color: 0xFF3949AB,
        ),
        (name: 'Lainnya', type: 'expense', icon: 'tag', color: 0xFF757575),
        (name: 'Gaji', type: 'income', icon: 'salary', color: 0xFF2E7D32),
        (name: 'Bonus', type: 'income', icon: 'bonus', color: 0xFFEF6C00),
        (name: 'Hadiah', type: 'income', icon: 'gift', color: 0xFFD81B60),
        (name: 'Lainnya', type: 'income', icon: 'tag', color: 0xFF757575),
      ];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seedDefaults();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(transactions, transactions.title);
      }
      if (from < 3) {
        for (final c in _defaultCategories) {
          await (update(categories)..where(
                (row) =>
                    row.name.equals(c.name) &
                    row.type.equals(c.type) &
                    row.isDefault.equals(true),
              ))
              .write(
                CategoriesCompanion(icon: Value(c.icon), color: Value(c.color)),
              );
        }
      }
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'lumoney');
  }

  Future<void> _seedDefaults() async {
    const uuid = Uuid();
    await batch((b) {
      b.insertAll(categories, [
        for (final c in _defaultCategories)
          CategoriesCompanion.insert(
            id: uuid.v4(),
            name: c.name,
            type: c.type,
            icon: Value(c.icon),
            color: Value(c.color),
            isDefault: const Value(true),
          ),
      ]);
    });
  }
}
