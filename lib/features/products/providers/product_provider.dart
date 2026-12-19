import 'package:flutter/foundation.dart';
import '../../../data/models/product.dart';
import '../../../data/repositories/product_repository.dart';

class ProductProvider extends ChangeNotifier {
  final ProductRepository _repo;
  ProductProvider(this._repo);

  List<Product> products = [];
  bool loading = false;
  String? error;
  String search = '';
  int? filterCategoryId;
  bool showInactive = true;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      products = await _repo.getAll(
        activeOnly: !showInactive,
        categoryId: filterCategoryId,
        query: search.isEmpty ? null : search,
      );
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void setSearch(String v) {
    search = v;
    load();
  }

  void setCategory(int? id) {
    filterCategoryId = id;
    load();
  }

  void setShowInactive(bool v) {
    showInactive = v;
    load();
  }

  Future<void> add(Product product) async {
    await _repo.insert(product);
    await load();
  }

  Future<void> update(Product product) async {
    await _repo.update(product);
    await load();
  }

  Future<void> toggleActive(Product product) async {
    await _repo.setActive(product.id!, !product.isActive);
    await load();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    await load();
  }
}
