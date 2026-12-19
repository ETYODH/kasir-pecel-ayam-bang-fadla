import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../constants/app_constants.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, AppConstants.dbName);
    return openDatabase(
      path,
      version: AppConstants.dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        price INTEGER NOT NULL,
        image_path TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_number TEXT NOT NULL UNIQUE,
        total INTEGER NOT NULL,
        payment_method TEXT NOT NULL,
        amount_paid INTEGER,
        change_amount INTEGER,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transaction_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id INTEGER NOT NULL,
        product_id INTEGER,
        product_name TEXT NOT NULL,
        price INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        subtotal INTEGER NOT NULL,
        FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE SET NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_products_category ON products(category_id)');
    await db.execute('CREATE INDEX idx_products_active ON products(is_active)');
    await db.execute('CREATE INDEX idx_transactions_created ON transactions(created_at)');
    await db.execute('CREATE INDEX idx_transactions_number ON transactions(transaction_number)');
    await db.execute('CREATE INDEX idx_items_transaction ON transaction_items(transaction_id)');

    await _seed(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Future migrations go here.
    // Example:
    // if (oldVersion < 2) { await db.execute('ALTER TABLE ...'); }
  }

  Future<void> _seed(Database db) async {
    final now = DateTime.now().toIso8601String();
    final categories = [
      'Menu Utama',
      'Tambahan',
      'Minuman',
    ];
    final catIds = <String, int>{};
    for (final name in categories) {
      final id = await db.insert('categories', {
        'name': name,
        'created_at': now,
      });
      catIds[name] = id;
    }

    String img(String file) => '${AppConstants.menuAssetPrefix}$file';

    final products = <Map<String, dynamic>>[
      // Menu Utama (from legacy script.js)
      {'category': 'Menu Utama', 'name': 'Pecel Ayam + Nasi', 'price': 22000, 'image': 'pecel ayam.jpg'},
      {'category': 'Menu Utama', 'name': 'Ayam Penyet + Nasi', 'price': 22000, 'image': 'ayam penyet 1.jpg'},
      {'category': 'Menu Utama', 'name': 'Ayam Bakar + Nasi', 'price': 22000, 'image': 'ayam bakar 1.jpg'},
      {'category': 'Menu Utama', 'name': 'Ayam Kremes + Nasi', 'price': 25000, 'image': 'ayam kremes 1.jpg'},
      {'category': 'Menu Utama', 'name': 'Pecel Lele + Nasi', 'price': 18000, 'image': 'pecel lele.jpg'},
      {'category': 'Menu Utama', 'name': 'Lele Kremes + Nasi', 'price': 21000, 'image': 'kremes lele 1.jpg'},
      {'category': 'Menu Utama', 'name': 'Ayam Goreng (Tanpa Nasi)', 'price': 17000, 'image': 'goreng.jpg'},
      {'category': 'Menu Utama', 'name': 'Ayam Penyet (Tanpa Nasi)', 'price': 17000, 'image': 'penyettt.jpg'},
      {'category': 'Menu Utama', 'name': 'Ayam Bakar (Tanpa Nasi)', 'price': 17000, 'image': 'bara aja.jpg'},
      {'category': 'Menu Utama', 'name': 'Ayam Kremes (Tanpa Nasi)', 'price': 19000, 'image': 'ayam kremes.jpg'},
      {'category': 'Menu Utama', 'name': 'Lele Goreng (Tanpa Nasi)', 'price': 13000, 'image': 'lele.jpg'},
      {'category': 'Menu Utama', 'name': 'Lele Kremes (Tanpa Nasi)', 'price': 16000, 'image': 'lele goreng.jpg'},

      // Tambahan
      {'category': 'Tambahan', 'name': 'Cumi Asin Cabe Ijo Original', 'price': 25000, 'image': 'cumi ori.jpg'},
      {'category': 'Tambahan', 'name': 'Cumi Asin Cabe Ijo Saus Tiram', 'price': 30000, 'image': 'cum ST.jpg'},
      {'category': 'Tambahan', 'name': 'Cah Kangkung Original / Terasi', 'price': 15000, 'image': 'kangkung  ori.jpg'},
      {'category': 'Tambahan', 'name': 'Cah Kangkung Saus Tiram', 'price': 20000, 'image': 'kangkung ST.jpg'},
      {'category': 'Tambahan', 'name': 'Tempe Goreng', 'price': 2000, 'image': 'tempe.jpg'},
      {'category': 'Tambahan', 'name': 'Tahu Goreng', 'price': 3000, 'image': 'tahu.jpg'},
      {'category': 'Tambahan', 'name': 'Kol Goreng', 'price': 10000, 'image': 'kol goreng.jpg'},
      {'category': 'Tambahan', 'name': 'Kremesan (Tanpa Ayam/Lele)', 'price': 8000, 'image': 'kremesan.jpg'},
      {'category': 'Tambahan', 'name': 'Nasi Putih', 'price': 6000, 'image': 'nasi.jpg'},
      {'category': 'Tambahan', 'name': 'Sambel Merah 35ml', 'price': 4000, 'image': 'sambel.jpg'},

      // Minuman
      {'category': 'Minuman', 'name': 'Es Jeruk', 'price': 7000, 'image': 'es jeruk.jpg'},
      {'category': 'Minuman', 'name': 'Es Teh Manis', 'price': 5000, 'image': 'es teh manis.jpg'},
      {'category': 'Minuman', 'name': 'Jeruk Hangat', 'price': 7000, 'image': 'jeruk hangat.jpg'},
      {'category': 'Minuman', 'name': 'Es Teh Tawar', 'price': 3000, 'image': 'es teh tawar.jpg'},
      {'category': 'Minuman', 'name': 'Air Mineral 600ml', 'price': 4000, 'image': 'lemineral.jpg'},
    ];

    for (final p in products) {
      await db.insert('products', {
        'category_id': catIds[p['category']]!,
        'name': p['name'],
        'price': p['price'],
        'image_path': img(p['image'] as String),
        'is_active': 1,
        'created_at': now,
        'updated_at': now,
      });
    }
  }

  Future<void> close() async {
    final db = _db;
    if (db != null) {
      await db.close();
      _db = null;
    }
  }
}
