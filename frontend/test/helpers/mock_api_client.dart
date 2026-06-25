/// 月下 · 测试辅助 — Mock ApiClient
///
/// 在单元测试和 Widget 测试中替换真实 ApiClient，
/// 避免发起真实网络请求。

import 'package:flutter_test/flutter_test.dart';

/// Mock ApiClient — 可预设返回值或抛出异常
class MockApiClient {
  /// 预设的 GET 响应
  final Map<String, dynamic> Function(String path, {Map<String, String>? query})? getHandler;

  /// 预设的 POST 响应
  final Map<String, dynamic> Function(String path, {Map<String, dynamic>? body})? postHandler;

  /// 预设的 PUT 响应
  final Map<String, dynamic> Function(String path, {Map<String, dynamic>? body})? putHandler;

  /// 预设的 DELETE 响应
  final Map<String, dynamic> Function(String path)? deleteHandler;

  /// 是否已认证
  bool _isAuthenticated = false;

  /// Token 记录（可通过 getter 读取，用于测试断言）
  String? _token;
  String? get token => _token;

  MockApiClient({
    this.getHandler,
    this.postHandler,
    this.putHandler,
    this.deleteHandler,
    bool isAuthenticated = false,
  }) : _isAuthenticated = isAuthenticated;

  bool get isAuthenticated => _isAuthenticated;

  Future<void> init() async {}

  Future<void> setToken(String token) async {
    _token = token;
    _isAuthenticated = true;
  }

  Future<void> clearToken() async {
    _token = null;
    _isAuthenticated = false;
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) async {
    if (getHandler != null) return getHandler!(path, query: query);
    throw UnimplementedError('MockApiClient.get not stubbed for $path');
  }

  Future<Map<String, dynamic>> post(String path, {Map<String, dynamic>? body}) async {
    if (postHandler != null) return postHandler!(path, body: body);
    throw UnimplementedError('MockApiClient.post not stubbed for $path');
  }

  Future<Map<String, dynamic>> put(String path, {Map<String, dynamic>? body}) async {
    if (putHandler != null) return putHandler!(path, body: body);
    throw UnimplementedError('MockApiClient.put not stubbed for $path');
  }

  Future<Map<String, dynamic>> delete(String path) async {
    if (deleteHandler != null) return deleteHandler!(path);
    throw UnimplementedError('MockApiClient.delete not stubbed for $path');
  }

  void dispose() {}
}
