import 'package:flutter/foundation.dart';
import '../../../data/models/transaction.dart';
import '../../../data/repositories/transaction_repository.dart';

class TransactionProvider extends ChangeNotifier {
  final TransactionRepository _repo;
  TransactionProvider(this._repo);

  List<TransactionRecord> transactions = [];
  bool loading = false;
  String? error;
  String query = '';
  String? paymentMethodFilter; // null = all
  DateTime? filterDate;
  bool _isSaving = false;

  bool get isSaving => _isSaving;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      DateTime? start;
      DateTime? end;
      if (filterDate != null) {
        start = DateTime(filterDate!.year, filterDate!.month, filterDate!.day);
        end = DateTime(filterDate!.year, filterDate!.month, filterDate!.day, 23, 59, 59, 999);
      }
      transactions = await _repo.getTransactions(
        start: start,
        end: end,
        paymentMethod: paymentMethodFilter,
        query: query.isEmpty ? null : query,
      );
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void setQuery(String v) {
    query = v;
    load();
  }

  void setPaymentMethod(String? v) {
    paymentMethodFilter = v;
    load();
  }

  void setFilterDate(DateTime? d) {
    filterDate = d;
    load();
  }

  Future<TransactionWithItems?> getDetail(int id) => _repo.getById(id);

  Future<TransactionWithItems> create({
    required List<TransactionItemRecord> items,
    required int total,
    required String paymentMethod,
    int? amountPaid,
    int? changeAmount,
  }) async {
    if (_isSaving) {
      throw Exception('Transaksi sedang diproses. Mohon tunggu.');
    }
    _isSaving = true;
    notifyListeners();
    try {
      final result = await _repo.createTransaction(
        items: items,
        total: total,
        paymentMethod: paymentMethod,
        amountPaid: amountPaid,
        changeAmount: changeAmount,
      );
      await load();
      return result;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
