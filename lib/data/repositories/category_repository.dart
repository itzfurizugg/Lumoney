import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';

class CategoryRepository {
  CategoryRepository(this.db);
  final AppDatabase db;
  static const _uuid = Uuid();

  Future<void> create({
    required String name,
    required String type,
    String icon = 'tag',
    int color = 0xFF757575,
  }) async {
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: _uuid.v4(),
            name: name,
            type: type,
            icon: Value(icon),
            color: Value(color),
          ),
        );
  }

  Future<void> updateCategory(
    Category category, {
    String? name,
    String? type,
    String? icon,
    int? color,
  }) async {
    await (db.update(
      db.categories,
    )..where((c) => c.id.equals(category.id))).write(
      CategoriesCompanion(
        name: name != null ? Value(name) : const Value.absent(),
        type: type != null ? Value(type) : const Value.absent(),
        icon: icon != null ? Value(icon) : const Value.absent(),
        color: color != null ? Value(color) : const Value.absent(),
      ),
    );
  }

  Future<void> deleteCategory(String id) async {
    await db.transaction(() async {
      await (db.update(db.transactions)..where((t) => t.categoryId.equals(id)))
          .write(const TransactionsCompanion(categoryId: Value(null)));
      await (db.delete(db.categories)..where((c) => c.id.equals(id))).go();
    });
  }
}
