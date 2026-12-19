import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/category.dart';

class CategoryRepository {
  final AppDatabase _db;
  CategoryRepository(this._db);

  Future<List<Category>> getAll() async {
    final db = await _db.database;
    final rows = await db.query('categories', orderBy: 'name COLLATE NOCASE');
    return rows.map(Category.fromMap).toList();
  }

  Future<int> insert(String name) async {
    final db = await _db.database;
    return db.insert('categories', {
      'name': name.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> update(int id, String name) async {
    final db = await _db.database;
    await db.update(
      'categories',
      {'name': name.trim()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) async {
    final db = await _db.database;
    final count = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM products WHERE category_id = ?',
      [id],
    )) ?? 0;
    if (count > 0) {
      throw Exception('Kategori tidak bisa dihapus karena masih dipakai oleh $count produk.');
    }
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
