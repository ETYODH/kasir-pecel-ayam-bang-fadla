import 'package:flutter/foundation.dart';
import '../../../data/repositories/transaction_repository.dart';

class DashboardProvider extends ChangeNotifier {
  final TransactionRepository _repo;
  DashboardProvider(this._repo);

  DashboardSummary summary = DashboardSummary.empty;
  DateTime selectedDate = DateTime.now();
  bool loading = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      summary = await _repo.getDashboardSummary(selectedDate);
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> setDate(DateTime date) async {
    selectedDate = DateTime(date.year, date.month, date.day);
    await load();
  }

  Future<void> refresh() => load();
}
