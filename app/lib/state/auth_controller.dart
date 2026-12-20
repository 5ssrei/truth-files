import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../models/auth_models.dart';
import 'token_storage.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// 登入狀態：登入、註冊、登出、啟動時以保存的 token 恢復登入。
class AuthController extends ChangeNotifier {
  AuthController({required ApiClient api, required TokenStorage storage})
      : _api = api,
        _authApi = AuthApi(api),
        _storage = FallbackTokenStorage(storage) {
    _api.onUnauthorized = () => logout(message: '登入已過期，請重新登入');
  }

  final ApiClient _api;
  final AuthApi _authApi;
  final TokenStorage _storage;

  AuthStatus status = AuthStatus.unknown;
  Profile? profile;
  bool busy = false;
  String? error;

  Future<void> restore() async {
    final token = await _storage.read();
    if (token == null) {
      _set(AuthStatus.signedOut);
      return;
    }
    _api.token = token;
    try {
      profile = await _authApi.me();
      _set(AuthStatus.signedIn);
    } on ApiException catch (e) {
      _api.token = null;
      if (e.isUnauthorized) await _storage.delete();
      error = e.isUnauthorized ? null : e.message;
      _set(AuthStatus.signedOut);
    }
  }

  Future<bool> login(String username, String password) =>
      _signIn(() => _authApi.login(username.trim(), password));

  Future<bool> register({required String username, required String email, required String password, required String displayName}) =>
      _signIn(() => _authApi.register(
            username: username.trim(),
            email: email.trim(),
            password: password,
            displayName: displayName.trim(),
          ));

  Future<void> refreshProfile() async {
    profile = await _authApi.me();
    notifyListeners();
  }

  Future<void> logout({String? message}) async {
    _api.token = null;
    profile = null;
    error = message;
    await _storage.delete();
    _set(AuthStatus.signedOut);
  }

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  Future<bool> _signIn(Future<AuthSession> Function() call) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      final session = await call();
      _api.token = session.token;
      await _storage.write(session.token);
      profile = await _authApi.me();
      status = AuthStatus.signedIn;
      return true;
    } on ApiException catch (e) {
      _api.token = null;
      error = e.message;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  void _set(AuthStatus s) {
    status = s;
    notifyListeners();
  }
}
