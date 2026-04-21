import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';
import '../services/cloudinary_service.dart';

enum ProductState { idle, loading, success, error }

class ProductProvider extends ChangeNotifier {
  final ApiService _apiService;
  final CloudinaryService _cloudinaryService;

  List<ProductModel> _products = [];
  ProductState _state = ProductState.idle;
  String? _errorMessage;
  double _uploadProgress = 0;

  ProductProvider(this._apiService, this._cloudinaryService);

  List<ProductModel> get products => _products;
  ProductState get state => _state;
  String? get errorMessage => _errorMessage;
  double get uploadProgress => _uploadProgress;

  List<ProductModel> get publishedProducts =>
      _products.where((p) => p.status == 'published').toList();
  List<ProductModel> get draftProducts =>
      _products.where((p) => p.status == 'draft').toList();

  Future<void> loadProducts() async {
    _state = ProductState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _apiService.getSellerProducts();
      _products = data
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();
      _state = ProductState.success;
    } on DioException catch (e) {
      _errorMessage = _parseDioError(e);
      _state = ProductState.error;
    } catch (e) {
      _errorMessage = 'Failed to load products';
      _state = ProductState.error;
    }
    notifyListeners();
  }

  Future<bool> createProduct(ProductModel product) async {
    _state = ProductState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _apiService.createProduct(product.toJson());
      _products.insert(0, ProductModel.fromJson(data));
      _state = ProductState.success;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _errorMessage = _parseDioError(e);
      _state = ProductState.error;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Failed to create product';
      _state = ProductState.error;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateProductStatus(String productId, String newStatus) async {
    try {
      await _apiService.updateProductStatus(productId, newStatus);
      final idx = _products.indexWhere((p) => p.id == productId);
      if (idx != -1) {
        _products[idx] = _products[idx].copyWith(status: newStatus);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update product status';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteProduct(String productId) async {
    try {
      await _apiService.deleteProduct(productId);
      _products.removeWhere((p) => p.id == productId);
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete product';
      notifyListeners();
      return false;
    }
  }

  Future<String?> uploadImage(dynamic imageFile) async {
    _uploadProgress = 0;
    notifyListeners();

    try {
      final url = await _cloudinaryService.uploadImage(
        imageFile,
        onProgress: (progress) {
          _uploadProgress = progress;
          notifyListeners();
        },
      );
      _uploadProgress = 0;
      notifyListeners();
      return url;
    } catch (e) {
      _uploadProgress = 0;
      _errorMessage = 'Image upload failed';
      notifyListeners();
      return null;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _parseDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return 'Request timed out. Please try again';
    }
    if (e.response?.statusCode == 401) {
      return 'Session expired. Please sign in again';
    }
    return e.response?.data?['message']?.toString() ?? 'Network error';
  }
}
