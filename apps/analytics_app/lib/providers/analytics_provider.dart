import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../models/analytics_model.dart';
import '../services/api_service.dart';

enum AnalyticsState { idle, loading, success, error }

class AnalyticsProvider extends ChangeNotifier {
  final ApiService _apiService;

  AnalyticsSummary? _summary;
  AnalyticsState _state = AnalyticsState.idle;
  String? _errorMessage;
  String? _filterStatus;
  DateTime? _startDate;
  DateTime? _endDate;

  AnalyticsProvider(this._apiService);

  AnalyticsSummary? get summary => _summary;
  AnalyticsState get state => _state;
  String? get errorMessage => _errorMessage;
  String? get filterStatus => _filterStatus;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;

  Future<void> loadAnalytics() async {
    _state = AnalyticsState.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _apiService.getAnalytics(
        startDate: _startDate?.toIso8601String(),
        endDate: _endDate?.toIso8601String(),
        status: _filterStatus,
      );
      _summary = AnalyticsSummary.fromJson(data);
      _state = AnalyticsState.success;
    } on DioException catch (e) {
      _errorMessage = _parseDioError(e);
      _state = AnalyticsState.error;
    } catch (e) {
      _errorMessage = 'Failed to load analytics';
      _state = AnalyticsState.error;
    }
    notifyListeners();
  }

  void setFilter({String? status, DateTime? start, DateTime? end}) {
    _filterStatus = status;
    _startDate = start;
    _endDate = end;
    notifyListeners();
  }

  void clearFilters() {
    _filterStatus = null;
    _startDate = null;
    _endDate = null;
    notifyListeners();
  }

  String _parseDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout) {
      return 'Connection timed out';
    }
    return 'Failed to load analytics data';
  }
}
