import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;
  final ApiService _apiService;

  AuthStatus _status = AuthStatus.initial;
  UserModel? _user;
  String? _errorMessage;

  AuthProvider(this._authService, this._apiService) {
    _checkPersistedAuth();
  }

  AuthStatus get status => _status;
  UserModel? get user => _user;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  Future<void> _checkPersistedAuth() async {
    final firebaseUser = _authService.currentUser;
    if (firebaseUser == null) {
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    _status = AuthStatus.loading;
    notifyListeners();

    try {
      final token = await _authService.getIdToken();
      if (token != null) {
        _apiService.setAuthToken(token);
        final prefs = await SharedPreferences.getInstance();
        final uid = prefs.getString('user_uid');
        if (uid != null) {
          _user = UserModel(
            uid: firebaseUser.uid,
            email: firebaseUser.email ?? '',
            displayName: firebaseUser.displayName ?? '',
            photoUrl: firebaseUser.photoURL,
          );
          _status = AuthStatus.authenticated;
        } else {
          _status = AuthStatus.unauthenticated;
        }
      } else {
        _status = AuthStatus.unauthenticated;
      }
    } catch (_) {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  Future<void> signInWithGoogle() async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final credential = await _authService.signInWithGoogle();
      final firebaseUser = credential.user!;
      final token = await _authService.getIdToken();

      if (token == null) throw Exception('Failed to get auth token');

      _apiService.setAuthToken(token);

      final response = await _apiService.connectSeller(token);

      _user = UserModel(
        uid: firebaseUser.uid,
        email: firebaseUser.email ?? '',
        displayName: firebaseUser.displayName ?? '',
        photoUrl: firebaseUser.photoURL,
        sellerId: response['sellerId'] as String?,
      );

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_uid', firebaseUser.uid);

      _status = AuthStatus.authenticated;
    } catch (e) {
      _status = AuthStatus.error;
      _errorMessage = _parseError(e);
    }
    notifyListeners();
  }

  Future<void> refreshToken() async {
    try {
      final token = await _authService.getIdToken(forceRefresh: true);
      if (token != null) {
        _apiService.setAuthToken(token);
      }
    } catch (_) {
      await signOut();
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _apiService.clearAuthToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_uid');
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  String _parseError(dynamic error) {
    final message = error.toString();
    if (message.contains('cancelled')) return 'Sign-in was cancelled';
    if (message.contains('network')) return 'Network error. Please try again';
    if (message.contains('401')) return 'Unauthorized. Please sign in again';
    return 'Authentication failed. Please try again';
  }
}
