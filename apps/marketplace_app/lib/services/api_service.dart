import 'package:dio/dio.dart';
import '../config/app_config.dart';

class ApiService {
  late final Dio _dio;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(milliseconds: AppConfig.connectTimeout),
      receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeout),
      headers: {'Content-Type': 'application/json'},
    ));
  }

  Future<List<dynamic>> getProducts() async {
    final response = await _dio.get('/api/marketplace/products');
    if (response.data is List) return response.data as List<dynamic>;
    // Some APIs wrap in a key
    if (response.data is Map && response.data['products'] != null) {
      return response.data['products'] as List<dynamic>;
    }
    return [];
  }

  Future<Map<String, dynamic>> sendChatMessage({
    required String productId,
    required String message,
  }) async {
    final response = await _dio.post(
      '/api/marketplace/chatbot',
      data: {'product_id': productId, 'message': message},
    );
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createOrder(
      Map<String, dynamic> orderData) async {
    final response = await _dio.post(
      '/api/marketplace/order/create',
      data: orderData,
    );
    return response.data as Map<String, dynamic>;
  }
}
