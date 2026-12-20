import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// API 錯誤。[statusCode] 為 0 代表連線失敗。
class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  bool get isUnauthorized => statusCode == 401;
  bool get isNetwork => statusCode == 0;

  @override
  String toString() => 'ApiException($statusCode, $message)';
}

/// 呼叫 Spring Boot 後端。自動帶 JWT、以 UTF-8 解碼、把錯誤轉為 [ApiException]。
class ApiClient {
  ApiClient({required this.baseUrl, http.Client? client, this.timeout = const Duration(seconds: 15)})
      : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  final Duration timeout;

  /// 目前的 JWT；由 AuthController 設定。
  String? token;

  /// 已登入狀態下收到 401（token 過期）時呼叫。
  void Function()? onUnauthorized;

  Future<dynamic> get(String path) => _send('GET', path);

  Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body);

  Future<dynamic> put(String path, [Object? body]) => _send('PUT', path, body);

  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<dynamic> _send(String method, String path, [Object? body]) async {
    final uri = Uri.parse('$baseUrl$path');
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }

    final http.Response res;
    try {
      res = await http.Response.fromStream(await _client.send(request).timeout(timeout));
    } on TimeoutException {
      throw const ApiException(0, '伺服器回應逾時，請稍後再試');
    } catch (_) {
      throw const ApiException(0, '無法連線到伺服器，請確認後端已啟動');
    }

    // Spring 回傳的 application/json 沒有 charset，必須自行以 UTF-8 解碼，否則中文會亂碼。
    final text = utf8.decode(res.bodyBytes, allowMalformed: true);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return text.isEmpty ? null : jsonDecode(text);
    }
    if (res.statusCode == 401 && token != null) onUnauthorized?.call();
    throw ApiException(res.statusCode, _errorMessage(res.statusCode, text));
  }

  static String _errorMessage(int status, String text) {
    try {
      final j = jsonDecode(text);
      if (j is Map && j['message'] is String && (j['message'] as String).isNotEmpty) return j['message'] as String;
    } catch (_) {}
    return switch (status) {
      401 => '請先登入',
      403 => '沒有權限',
      404 => '找不到資料',
      >= 500 => '伺服器錯誤，請稍後再試',
      _ => '請求失敗（$status）',
    };
  }
}
