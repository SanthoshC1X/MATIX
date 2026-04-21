import 'package:dio/dio.dart';
import '../config/app_config.dart';

class ApiService {
  late final Dio _dio;
  String? _authToken;

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(milliseconds: AppConfig.connectTimeout),
      receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeout),
      headers: {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        if (_authToken != null) {
          options.headers['Authorization'] = 'Bearer $_authToken';
        }
        return handler.next(options);
      },
      onError: (DioException error, handler) {
        return handler.next(error);
      },
    ));
  }

  void setAuthToken(String token) {
    _authToken = token;
  }

  void clearAuthToken() {
    _authToken = null;
  }

  // Seller connect
  Future<Map<String, dynamic>> connectSeller(String firebaseToken) async {
    final response = await _dio.post('/api/seller/connect', data: {
      'firebaseToken': firebaseToken,
    });
    return response.data as Map<String, dynamic>;
  }

  // Products
  Future<List<dynamic>> getSellerProducts() async {
    final response = await _dio.get('/api/seller/products');
    return response.data as List<dynamic>;
  }

  Future<Map<String, dynamic>> createProduct(
      Map<String, dynamic> productData) async {
    final response =
        await _dio.post('/api/seller/product/create', data: productData);
    return response.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateProductStatus(
      String productId, String status) async {
    final response = await _dio.patch(
      '/api/seller/product/$productId/status',
      data: {'status': status},
    );
    return response.data as Map<String, dynamic>;
  }

  Future<void> deleteProduct(String productId) async {
    await _dio.delete('/api/seller/product/$productId');
  }

  // Analytics
  Future<Map<String, dynamic>> getAnalytics({
    String? startDate,
    String? endDate,
    String? status,
  }) async {
    final queryParams = <String, String>{};
    if (startDate != null) queryParams['startDate'] = startDate;
    if (endDate != null) queryParams['endDate'] = endDate;
    if (status != null) queryParams['status'] = status;

    final response = await _dio.get(
      '/api/seller/analytics',
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
    return response.data as Map<String, dynamic>;
  }

  // AI Generation
  Future<Map<String, dynamic>> generateAi(
      Map<String, dynamic> requestData) async {
    final response =
        await _dio.post('/api/seller/generate-ai', data: requestData);
    return response.data as Map<String, dynamic>;
  }
}
