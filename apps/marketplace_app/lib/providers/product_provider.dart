import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';

enum ProductState { idle, loading, success, error }

class ProductProvider extends ChangeNotifier {
  final ApiService _apiService;

  List<ProductModel> _products = [];
  List<ProductModel> _filtered = [];
  ProductState _state = ProductState.idle;
  String? _errorMessage;
  String _searchQuery = '';

  ProductProvider(this._apiService);

  List<ProductModel> get products => _filtered;
  ProductState get state => _state;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;

  Future<void> loadProducts() async {
    _state = ProductState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _apiService.getProducts();
      _products = data
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();
      _applySearch();
      _state = ProductState.success;
    } on DioException catch (e) {
      _errorMessage = _parseDioError(e);
      _state = ProductState.error;
    } catch (e) {
      _errorMessage = 'Failed to load products. Please try again.';
      _state = ProductState.error;
    }
    notifyListeners();
  }

  void search(String query) {
    _searchQuery = query.toLowerCase().trim();
    _applySearch();
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    _filtered = List.from(_products);
    notifyListeners();
  }

  void _applySearch() {
    if (_searchQuery.isEmpty) {
      _filtered = List.from(_products);
    } else {
      _filtered = _products.where((p) {
        return p.name.toLowerCase().contains(_searchQuery) ||
            p.description.toLowerCase().contains(_searchQuery) ||
            (p.category?.toLowerCase().contains(_searchQuery) ?? false);
      }).toList();
    }
  }

  String _parseDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Cannot connect to server. Check your internet connection.';
    }
    if (e.type == DioExceptionType.receiveTimeout) {
      return 'Server is taking too long to respond. Please retry.';
    }
    return 'Network error. Please try again.';
  }
}
