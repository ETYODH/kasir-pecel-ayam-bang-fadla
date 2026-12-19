import '../../core/database/app_database.dart';
import '../../core/utils/date_fmt.dart';
import '../models/transaction.dart';

class TransactionRepository {
  final AppDatabase _db;
  TransactionRepository(this._db);

  Future<TransactionWithItems> createTransaction({
    required List<TransactionItemRecord> items,
    required int total,
    required String paymentMethod,
    int? amountPaid,
    int? changeAmount,
  }) async {
    if (items.isEmpty) {
      throw Exception('Keranjang kosong.');
    }
    final db = await _db.database;
    late TransactionRecord saved;
    final savedItems = <TransactionItemRecord>[];

    await db.transaction((txn) async {
      final now = DateTime.now();
      // Insert with placeholder number, then update with stable ID-based number.
      final id = await txn.insert('transactions', {
        'transaction_number': 'PENDING',
        'total': total,
        'payment_method': paymentMethod,
        'amount_paid': amountPaid,
        'change_amount': changeAmount,
        'created_at': now.toIso8601String(),
      });
      final number = DateFmt.trxNumber(now, id);
      await txn.update(
        'transactions',
        {'transaction_number': number},
        where: 'id = ?',
        whereArgs: [id],
      );

      for (final item in items) {
        final itemId = await txn.insert('transaction_items', {
          'transaction_id': id,
          'product_id': item.productId,
          'product_name': item.productName,
          'price': item.price,
          'quantity': item.quantity,
          'subtotal': item.subtotal,
        });
        savedItems.add(TransactionItemRecord(
          id: itemId,
          transactionId: id,
          productId: item.productId,
          productName: item.productName,
          price: item.price,
          quantity: item.quantity,
          subtotal: item.subtotal,
        ));
      }

      saved = TransactionRecord(
        id: id,
        transactionNumber: number,
        total: total,
        paymentMethod: paymentMethod,
        amountPaid: amountPaid,
        changeAmount: changeAmount,
        createdAt: now,
      );
    });

    return TransactionWithItems(transaction: saved, items: savedItems);
  }

  Future<List<TransactionRecord>> getTransactions({
    DateTime? start,
    DateTime? end,
    String? paymentMethod,
    String? query,
    int limit = 200,
  }) async {
    final db = await _db.database;
    final where = <String>[];
    final args = <Object?>[];
    if (start != null) {
      where.add('created_at >= ?');
      args.add(start.toIso8601String());
    }
    if (end != null) {
      where.add('created_at <= ?');
      args.add(end.toIso8601String());
    }
    if (paymentMethod != null && paymentMethod.isNotEmpty) {
      where.add('payment_method = ?');
      args.add(paymentMethod);
    }
    if (query != null && query.trim().isNotEmpty) {
      where.add('transaction_number LIKE ?');
      args.add('%${query.trim()}%');
    }
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT * FROM transactions
      $whereClause
      ORDER BY datetime(created_at) DESC
      LIMIT ?
    ''', [...args, limit]);
    return rows.map(TransactionRecord.fromMap).toList();
  }

  Future<TransactionWithItems?> getById(int id) async {
    final db = await _db.database;
    final rows = await db.query('transactions', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final trx = TransactionRecord.fromMap(rows.first);
    final itemRows = await db.query(
      'transaction_items',
      where: 'transaction_id = ?',
      whereArgs: [id],
      orderBy: 'id ASC',
    );
    return TransactionWithItems(
      transaction: trx,
      items: itemRows.map(TransactionItemRecord.fromMap).toList(),
    );
  }

  Future<DashboardSummary> getDashboardSummary(DateTime day) async {
    final db = await _db.database;
    final start = DateFmt.startOfDay(day).toIso8601String();
    final end = DateFmt.endOfDay(day).toIso8601String();

    final totals = await db.rawQuery('''
      SELECT
        COUNT(*) as trx_count,
        COALESCE(SUM(total), 0) as revenue,
        COALESCE(SUM(CASE WHEN payment_method = 'Tunai' THEN total ELSE 0 END), 0) as cash_total,
        COALESCE(SUM(CASE WHEN payment_method = 'QRIS' THEN total ELSE 0 END), 0) as qris_total
      FROM transactions
      WHERE created_at >= ? AND created_at <= ?
    ''', [start, end]);
    final row = totals.first;

    final soldRows = await db.rawQuery('''
      SELECT COALESCE(SUM(ti.quantity), 0) as sold
      FROM transaction_items ti
      JOIN transactions t ON t.id = ti.transaction_id
      WHERE t.created_at >= ? AND t.created_at <= ?
    ''', [start, end]);

    final recentRows = await db.query(
      'transactions',
      where: 'created_at >= ? AND created_at <= ?',
      whereArgs: [start, end],
      orderBy: 'datetime(created_at) DESC',
      limit: 10,
    );

    return DashboardSummary(
      revenue: (row['revenue'] as int?) ?? 0,
      transactionCount: (row['trx_count'] as int?) ?? 0,
      itemsSold: (soldRows.first['sold'] as int?) ?? 0,
      cashTotal: (row['cash_total'] as int?) ?? 0,
      qrisTotal: (row['qris_total'] as int?) ?? 0,
      recent: recentRows.map(TransactionRecord.fromMap).toList(),
    );
  }
}

class DashboardSummary {
  final int revenue;
  final int transactionCount;
  final int itemsSold;
  final int cashTotal;
  final int qrisTotal;
  final List<TransactionRecord> recent;

  const DashboardSummary({
    required this.revenue,
    required this.transactionCount,
    required this.itemsSold,
    required this.cashTotal,
    required this.qrisTotal,
    required this.recent,
  });

  static const empty = DashboardSummary(
    revenue: 0,
    transactionCount: 0,
    itemsSold: 0,
    cashTotal: 0,
    qrisTotal: 0,
    recent: [],
  );
}
