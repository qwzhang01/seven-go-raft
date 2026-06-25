import 'package:flutter/material.dart';
import '../data/repositories/auth_repository.dart';
import '../services/api_client.dart';

/// Auth state
class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final String? token;
  final String? userId;
  final String? errorMessage;

  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.token,
    this.userId,
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    String? token,
    String? userId,
    String? errorMessage,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      token: token ?? this.token,
      userId: userId ?? this.userId,
      errorMessage: errorMessage,
    );
  }
}

/// Auth provider — manages login state, token, user ID
class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;

  AuthProvider({required AuthRepository authRepository})
      : _authRepository = authRepository;

  AuthState _state = const AuthState();
  AuthState get state => _state;

  /// Dev login — for development environment (simulator) only
  /// Bypasses WeChat SDK and directly calls backend /v1/auth/wechat
  /// Backend will detect dev profile and sign JWT for test user (id=1)
  Future<void> devLogin() async {
    _state = _state.copyWith(isLoading: true, errorMessage: null);
    notifyListeners();

    try {
      final result = await _authRepository.devLogin();
      _state = _state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        token: result.accessToken,
        userId: result.userId,
      );
    } on ApiException catch (e) {
      _state = _state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      _state = _state.copyWith(isLoading: false, errorMessage: e.toString());
    }
    notifyListeners();
  }

  /// WeChat login
  Future<void> wechatLogin(String code) async {
    _state = _state.copyWith(isLoading: true, errorMessage: null);
    notifyListeners();

    try {
      final result = await _authRepository.wechatLogin(code);
      _state = _state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        token: result.accessToken,
        userId: result.userId,
      );
    } on ApiException catch (e) {
      _state = _state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      _state = _state.copyWith(isLoading: false, errorMessage: e.toString());
    }
    notifyListeners();
  }

  /// Phone login
  Future<void> phoneLogin(String phone, String code) async {
    _state = _state.copyWith(isLoading: true, errorMessage: null);
    notifyListeners();

    try {
      final result = await _authRepository.phoneLogin(phone, code);
      _state = _state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        token: result.accessToken,
        userId: result.userId,
      );
    } on ApiException catch (e) {
      _state = _state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      _state = _state.copyWith(isLoading: false, errorMessage: e.toString());
    }
    notifyListeners();
  }

  /// Send verification code for phone login
  Future<String?> sendVerificationCode(String phone) async {
    _state = _state.copyWith(isLoading: true, errorMessage: null);
    notifyListeners();

    try {
      final codeId = await _authRepository.sendVerificationCode(phone);
      _state = _state.copyWith(isLoading: false);
      notifyListeners();
      return codeId;
    } on ApiException catch (e) {
      _state = _state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      _state = _state.copyWith(isLoading: false, errorMessage: e.toString());
    }
    notifyListeners();
    return null;
  }

  /// Refresh token
  Future<void> refreshToken() async {
    try {
      final token = await _authRepository.refreshToken();
      _state = _state.copyWith(token: token);
      notifyListeners();
    } catch (e) {
      // Token refresh failed, logout
      await logout();
    }
  }

  /// Logout
  Future<void> logout() async {
    await _authRepository.logout();
    _state = const AuthState(isAuthenticated: false);
    notifyListeners();
  }

  /// Initialize from stored token
  void initFromStoredToken() async {
    final isAuth = await _authRepository.isAuthenticated();
    if (isAuth) {
      _state = _state.copyWith(isAuthenticated: true);
      notifyListeners();
    }
  }
}
