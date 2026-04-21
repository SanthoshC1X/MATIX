import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/order_model.dart';
import '../models/cart_model.dart';
import '../services/api_service.dart';

enum OrderState { idle, loading, success, error }

class OrderProvider extends ChangeNotifier {
  final ApiService _apiService;

  List<OrderModel> _placedOrders = [];
  OrderState _state = OrderState.idle;
  String? _errorMessage;

  OrderProvider(this._apiService);

  List<OrderModel> get placedOrders => _placedOrders;
  OrderState get state => _state;
  String? get errorMessage => _errorMessage;

  Future<bool> placeOrders({
    required List<CartItem> cartItems,
    required String buyerName,
    required String buyerEmail,
    required String buyerAddress,
  }) async {
    _state = OrderState.loading;
    _errorMessage = null;
    _placedOrders = [];
    notifyListeners();

    try {
      final results = <OrderModel>[];

      for (final item in cartItems) {
        final data = await _apiService.createOrder({
          'productId': item.product.id,
          'productName': item.product.name,
          'price': item.product.price,
          'quantity': item.quantity,
          'buyerName': buyerName,
          'buyerEmail': buyerEmail,
          'buyerAddress': buyerAddress,
        });
        results.add(OrderModel.fromJson(data));
      }

      _placedOrders = results;
      _state = OrderState.success;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _errorMessage = _parseDioError(e);
      _state = OrderState.error;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Order placement failed. Please try again.';
      _state = OrderState.error;
      notifyListeners();
      return false;
    }
  }

  void reset() {
    _state = OrderState.idle;
    _errorMessage = null;
    notifyListeners();
  }

  String _parseDioError(DioException e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return 'Cannot connect to server. Please check your connection.';
    }
    final msg = e.response?.data?['message'];
    if (msg != null) return msg.toString();
    return 'Order failed. Please try again.';
  }
}
