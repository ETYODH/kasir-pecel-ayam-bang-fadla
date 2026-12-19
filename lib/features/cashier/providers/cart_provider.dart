import 'package:flutter/foundation.dart';
import '../../../data/models/product.dart';
import '../../../data/models/transaction.dart';

class CartLine {
  final Product product;
  int quantity;

  CartLine({required this.product, this.quantity = 1});

  int get subtotal => product.price * quantity;
}

class CartProvider extends ChangeNotifier {
  final List<CartLine> _items = [];
  String note = '';

  List<CartLine> get items => List.unmodifiable(_items);

  bool get isEmpty => _items.isEmpty;
  int get itemCount => _items.fold(0, (s, i) => s + i.quantity);
  int get total => _items.fold(0, (s, i) => s + i.subtotal);

  void addProduct(Product product) {
    final idx = _items.indexWhere((e) => e.product.id == product.id);
    if (idx >= 0) {
      _items[idx].quantity++;
    } else {
      _items.add(CartLine(product: product));
    }
    notifyListeners();
  }

  void increment(int productId) {
    final idx = _items.indexWhere((e) => e.product.id == productId);
    if (idx >= 0) {
      _items[idx].quantity++;
      notifyListeners();
    }
  }

  void decrement(int productId) {
    final idx = _items.indexWhere((e) => e.product.id == productId);
    if (idx >= 0) {
      if (_items[idx].quantity > 1) {
        _items[idx].quantity--;
      } else {
        _items.removeAt(idx);
      }
      notifyListeners();
    }
  }

  void remove(int productId) {
    _items.removeWhere((e) => e.product.id == productId);
    notifyListeners();
  }

  void setNote(String v) {
    note = v;
  }

  void clear() {
    _items.clear();
    note = '';
    notifyListeners();
  }

  List<TransactionItemRecord> toTransactionItems() {
    return _items
        .map((e) => TransactionItemRecord(
              productId: e.product.id,
              productName: e.product.name,
              price: e.product.price,
              quantity: e.quantity,
              subtotal: e.subtotal,
            ))
        .toList();
  }
}
