import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/ai_result_model.dart';
import '../services/api_service.dart';

enum AiState { idle, loading, success, error }

class AiProvider extends ChangeNotifier {
  final ApiService _apiService;

  AiGenerationResult? _result;
  AiState _state = AiState.idle;
  String? _errorMessage;

  AiProvider(this._apiService);

  AiGenerationResult? get result => _result;
  AiState get state => _state;
  String? get errorMessage => _errorMessage;

  Future<void> generateContent(AiGenerationRequest request) async {
    _state = AiState.loading;
    _result = null;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _apiService.generateAi(request.toJson());
      _result = AiGenerationResult.fromJson(data);
      _state = AiState.success;
    } on DioException catch (e) {
      _errorMessage = _parseDioError(e);
      _state = AiState.error;
    } catch (e) {
      _errorMessage = 'AI generation failed. Please try again';
      _state = AiState.error;
    }
    notifyListeners();
  }

  void reset() {
    _result = null;
    _state = AiState.idle;
    _errorMessage = null;
    notifyListeners();
  }

  String _parseDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout) {
      return 'AI service timed out. Please try again';
    }
    if (e.response?.statusCode == 503) {
      return 'AI service is unavailable. Please try again later';
    }
    return 'AI generation failed. Please try again';
  }
}
