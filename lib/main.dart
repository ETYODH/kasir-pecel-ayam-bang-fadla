import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'app.dart';
import 'core/database/app_database.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/product_repository.dart';
import 'data/repositories/transaction_repository.dart';
import 'features/cashier/providers/cart_provider.dart';
import 'features/categories/providers/category_provider.dart';
import 'features/dashboard/providers/dashboard_provider.dart';
import 'features/printer/providers/printer_provider.dart';
import 'features/products/providers/product_provider.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/transactions/providers/transaction_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    // sqflite web membutuhkan databaseFactory khusus + file sqlite3.wasm & sqflite_sw.js di /web.
    databaseFactory = databaseFactoryFfiWeb;
  }
  await initializeDateFormatting('id_ID', null);

  final db = AppDatabase.instance;
  final categoryRepo = CategoryRepository(db);
  final productRepo = ProductRepository(db);
  final txRepo = TransactionRepository(db);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()..load()),
        ChangeNotifierProvider(create: (_) => CategoryProvider(categoryRepo)..load()),
        ChangeNotifierProvider(create: (_) => ProductProvider(productRepo)..load()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => DashboardProvider(txRepo)..load()),
        ChangeNotifierProvider(create: (_) => TransactionProvider(txRepo)..load()),
        ChangeNotifierProvider(create: (_) => PrinterProvider()..init()),
      ],
      child: const BangFadlaPosApp(),
    ),
  );
}
