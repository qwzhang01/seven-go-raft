import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'error_handler.dart';

/// API 客户端 — 基础 HTTP 封装
/// Token 注入、超时控制、错误拦截、JSON 解析、自动重试
class ApiClient {
  static const String _baseUrlKey = 'api_base_url';
  static const String _tokenKey = 'auth_token';
  // static const String _defaultBaseUrl = 'https://api.yuexia.app/api';
  // Android emulator: 10.0.2.2 maps to host machine's localhost
  // iOS simulator / real device: use localhost or 127.0.0.1
  // static const String _defaultBaseUrl = 'http://10.0.2.2:8080/api';
  static const String _defaultBaseUrl = 'http://127.0.0.1:8080/api';

  /// 请求超时时间
  static const Duration _timeout = Duration(seconds: 15);

  /// 自动重试次数（仅对网络超时 / 5xx 生效）
  static const int _maxRetries = 2;

  final http.Client _http;
  final FlutterSecureStorage _storage;

  String? _baseUrl;
  String? _token;

  /// Expose storage for AuthRepository to persist refresh token
  FlutterSecureStorage get storage => _storage;

  ApiClient({
    http.Client? httpClient,
    FlutterSecureStorage? storage,
  })  : _http = httpClient ?? http.Client(),
        _storage = storage ?? const FlutterSecureStorage(
          iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
        );

  /// 初始化：从安全存储读取配置
  Future<void> init() async {
    _baseUrl = await _storage.read(key: _baseUrlKey) ?? _defaultBaseUrl;
    _token = await _storage.read(key: _tokenKey);
  }

  /// 设置 Token（登录后调用）
  Future<void> setToken(String token) async {
    _token = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  /// 清除 Token（登出）
  Future<void> clearToken() async {
    _token = null;
    await _storage.delete(key: _tokenKey);
  }

  bool get isAuthenticated => _token != null;

  /// GET 请求
  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) {
    return _withRetry(() async {
      final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: query);
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('→ GET $uri');
      if (query != null && query.isNotEmpty) {
        debugPrint('  Query: $query');
      }
      final response = await _http.get(uri, headers: _headers()).timeout(_timeout);
      debugPrint('← ${response.statusCode} | Body: ${response.body}');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return _handleResponse(response);
    });
  }

  /// POST 请求
  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) {
    return _withRetry(() async {
      final uri = Uri.parse('$_baseUrl$path');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('→ POST $uri');
      if (body != null) {
        debugPrint('  Body: ${jsonEncode(body)}');
      }
      final response = await _http.post(
        uri,
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      ).timeout(_timeout);
      debugPrint('← ${response.statusCode} | Body: ${response.body}');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return _handleResponse(response);
    });
  }

  /// PUT 请求
  Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? body}) {
    return _withRetry(() async {
      final uri = Uri.parse('$_baseUrl$path');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('→ PUT $uri');
      if (body != null) {
        debugPrint('  Body: ${jsonEncode(body)}');
      }
      final response = await _http.put(
        uri,
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      ).timeout(_timeout);
      debugPrint('← ${response.statusCode} | Body: ${response.body}');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return _handleResponse(response);
    });
  }

  /// PATCH 请求
  Future<Map<String, dynamic>> patch(String path, {Map<String, dynamic>? body}) {
    return _withRetry(() async {
      final uri = Uri.parse('$_baseUrl$path');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('→ PATCH $uri');
      if (body != null) {
        debugPrint('  Body: ${jsonEncode(body)}');
      }
      final response = await _http.patch(
        uri,
        headers: _headers(),
        body: body != null ? jsonEncode(body) : null,
      ).timeout(_timeout);
      debugPrint('← ${response.statusCode} | Body: ${response.body}');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return _handleResponse(response);
    });
  }

  /// DELETE 请求
  Future<Map<String, dynamic>> delete(String path) {
    return _withRetry(() async {
      final uri = Uri.parse('$_baseUrl$path');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('→ DELETE $uri');
      final response = await _http.delete(uri, headers: _headers()).timeout(_timeout);
      debugPrint('← ${response.statusCode} | Body: ${response.body}');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return _handleResponse(response);
    });
  }

  /// Multipart 文件上传
  Future<Map<String, dynamic>> uploadFile(String path, String filePath, {String fieldName = 'file'}) {
    return _withRetry(() async {
      final uri = Uri.parse('$_baseUrl$path');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      debugPrint('→ UPLOAD POST $uri | field: $fieldName | file: $filePath');
      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll(_headers(multipart: true))
        ..files.add(await http.MultipartFile.fromPath(fieldName, filePath));
      final streamResponse = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamResponse);
      debugPrint('← ${response.statusCode} | Body: ${response.body}');
      debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
      return _handleResponse(response);
    });
  }

  /// 提交用户反馈
  Future<void> submitFeedback({
    required String category,
    required String content,
    String? contact,
  }) async {
    await post('/v1/feedback', body: {
      'category': category,
      'content': content,
      if (contact != null) 'contact': contact,
    });
  }

  /// 获取缓存大小
  Future<String> getCacheSize() async {
    try {
      final result = await get('/v1/settings/cache-size');
      return result['size'] as String? ?? '未知';
    } catch (e) {
      return '未知';
    }
  }

  /// 带重试的请求包装
  ///
  /// 仅对以下情况自动重试：
  /// - 网络超时（TimeoutException / SocketException）
  /// - 服务端 5xx 错误
  /// 不重试 4xx（客户端错误）和 401（已全局拦截）。
  Future<Map<String, dynamic>> _withRetry(
    Future<Map<String, dynamic>> Function() request, [
    int attempt = 0,
  ]) async {
    try {
      return await request();
    } on ApiException catch (e, stack) {
      _debugLog('_withRetry', 'ApiException (attempt=$attempt): $e');
      _debugLog('_withRetry', 'Stack: $stack');
      // 5xx 可重试
      if (e.statusCode != null && e.statusCode! >= 500 && attempt < _maxRetries) {
        await _backoff(attempt);
        return _withRetry(request, attempt + 1);
      }
      rethrow;
    } on SocketException catch (e, stack) {
      _debugLog('_withRetry', 'SocketException (attempt=$attempt): $e');
      _debugLog('_withRetry', 'Stack: $stack');
      if (attempt < _maxRetries) {
        await _backoff(attempt);
        return _withRetry(request, attempt + 1);
      }
      throw const ApiException('网络连接失败，请检查网络设置');
    } on FormatException catch (e, stack) {
      _debugLog('_withRetry', 'FormatException: $e');
      _debugLog('_withRetry', 'Stack: $stack');
      throw const ApiException('数据解析异常，请稍后重试');
    } on http.ClientException catch (e, stack) {
      _debugLog('_withRetry', 'ClientException (attempt=$attempt): $e');
      _debugLog('_withRetry', 'Stack: $stack');
      if (attempt < _maxRetries) {
        await _backoff(attempt);
        return _withRetry(request, attempt + 1);
      }
      throw const ApiException('请求发送失败，请稍后重试');
    }
  }

  static void _debugLog(String tag, String message) {
    debugPrint('[ApiClient/$tag] $message');
  }

  /// 指数退避（300ms, 600ms, ...）
  Future<void> _backoff(int attempt) async {
    final delay = Duration(milliseconds: 300 * (1 << attempt));
    await Future.delayed(delay);
  }

  Map<String, String> _headers({bool multipart = false}) {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (!multipart) {
      headers['Content-Type'] = 'application/json';
    }
    if (_token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Map<String, dynamic> _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return {};
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      // Check business error code: code=0 means success, non-zero means business error
      final code = body['code'];
      if (code != null && code != 0) {
        final message = body['message'] as String? ?? '请求失败';
        throw ApiException(message, statusCode: response.statusCode);
      }
      return body;
    } else if (response.statusCode == 401) {
      // 全局 401 处理：清除 token 并跳转登录
      clearToken();
      ErrorHandler.onUnauthorized?.call();
      throw ApiException('未授权，请重新登录', statusCode: 401);
    } else if (response.statusCode == 429) {
      throw ApiException('请求过于频繁，请稍后再试', statusCode: 429);
    } else {
      throw ApiException(
        '请求失败 (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
  }

}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException: $message (${statusCode ?? 'unknown'})';
}

/// 全局单例
ApiClient get apiClient => _instance;
late final ApiClient _instance;

void initApiClient({ApiClient? client}) {
  _instance = client ?? ApiClient();
}
