import '../../core/database/app_database.dart';
import '../models/product.dart';

class ProductRepository {
  final AppDatabase _db;
  ProductRepository(this._db);

  Future<List<Product>> getAll({bool activeOnly = false, int? categoryId, String? query}) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    if (activeOnly) {
      where.add('p.is_active = 1');
    }
    if (categoryId != null) {
      where.add('p.category_id = ?');
      args.add(categoryId);
    }
    if (query != null && query.trim().isNotEmpty) {
      where.add('p.name LIKE ?');
      args.add('%${query.trim()}%');
    }
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT p.*, c.name AS category_name
      FROM products p
      JOIN categories c ON c.id = p.category_id
      $whereClause
      ORDER BY c.name COLLATE NOCASE, p.name COLLATE NOCASE
    ''', args);
    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> getById(int id) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT p.*, c.name AS category_name
      FROM products p
      JOIN categories c ON c.id = p.category_id
      WHERE p.id = ?
      LIMIT 1
    ''', [id]);
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  Future<int> insert(Product product) async {
    final db = await _db.database;
    return db.insert('products', product.toMap()..remove('id'));
  }

  Future<void> update(Product product) async {
    final db = await _db.database;
    final map = product.toMap()..remove('id')..remove('created_at');
    await db.update('products', map, where: 'id = ?', whereArgs: [product.id]);
  }

  Future<void> setActive(int id, bool active) async {
    final db = await _db.database;
    await db.update(
      'products',
      {'is_active': active ? 1 : 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) async {
    // Soft-delete by deactivating to preserve history; hard delete only if never used.
    final db = await _db.database;
    final used = await db.rawQuery(
      'SELECT COUNT(*) as c FROM transaction_items WHERE product_id = ?',
      [id],
    );
    final count = (used.first['c'] as int?) ?? 0;
    if (count > 0) {
      await setActive(id, false);
      return;
    }
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }
}
