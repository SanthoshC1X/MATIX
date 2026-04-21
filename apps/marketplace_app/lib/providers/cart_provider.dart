import 'package:flutter/foundation.dart';
import '../models/cart_model.dart';
import '../models/product_model.dart';
import '../services/cart_storage_service.dart';

class CartProvider extends ChangeNotifier {
  final CartStorageService _storage;

  List<CartItem> _items = [];
  bool _loaded = false;

  CartProvider(this._storage) {
    _loadFromStorage();
  }

  List<CartItem> get items => _items;
  bool get isEmpty => _items.isEmpty;
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get total =>
      _items.fold(0, (sum, item) => sum + item.subtotal);

  int quantityOf(String productId) {
    final idx = _items.indexWhere((i) => i.product.id == productId);
    return idx == -1 ? 0 : _items[idx].quantity;
  }

  bool contains(String productId) =>
      _items.any((i) => i.product.id == productId);

  Future<void> _loadFromStorage() async {
    if (_loaded) return;
    _items = await _storage.loadCart();
    _loaded = true;
    notifyListeners();
  }

  Future<void> addItem(ProductModel product) async {
    final idx = _items.indexWhere((i) => i.product.id == product.id);
    if (idx == -1) {
      _items.add(CartItem(product: product, quantity: 1));
    } else {
      _items[idx] = _items[idx].copyWith(quantity: _items[idx].quantity + 1);
    }
    notifyListeners();
    await _storage.saveCart(_items);
  }

  Future<void> removeItem(String productId) async {
    _items.removeWhere((i) => i.product.id == productId);
    notifyListeners();
    await _storage.saveCart(_items);
  }

  Future<void> updateQuantity(String productId, int quantity) async {
    if (quantity <= 0) {
      await removeItem(productId);
      return;
    }
    final idx = _items.indexWhere((i) => i.product.id == productId);
    if (idx != -1) {
      _items[idx] = _items[idx].copyWith(quantity: quantity);
      notifyListeners();
      await _storage.saveCart(_items);
    }
  }

  Future<void> clear() async {
    _items = [];
    notifyListeners();
    await _storage.clearCart();
  }
}
