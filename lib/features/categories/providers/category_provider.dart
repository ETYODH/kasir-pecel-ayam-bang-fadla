import 'package:flutter/foundation.dart';
import '../../../data/models/category.dart' as model;
import '../../../data/repositories/category_repository.dart';

class CategoryProvider extends ChangeNotifier {
  final CategoryRepository _repo;
  CategoryProvider(this._repo);

  List<model.Category> categories = [];
  bool loading = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      categories = await _repo.getAll();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> add(String name) async {
    await _repo.insert(name);
    await load();
  }

  Future<void> update(int id, String name) async {
    await _repo.update(id, name);
    await load();
  }

  Future<void> remove(int id) async {
    await _repo.delete(id);
    await load();
  }
}
