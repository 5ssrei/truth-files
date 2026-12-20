import 'package:flutter/foundation.dart';

import 'local_store.dart';

/// JWT 儲存位置。
abstract class TokenStorage {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> delete();
}

/// 存在這台裝置：手機與桌面版用安全儲存，網頁版用 localStorage（見 [LocalStore.forPlatform]）。
class DeviceTokenStorage implements TokenStorage {
  DeviceTokenStorage([LocalStore? store]) : _store = store ?? LocalStore.forPlatform();

  static const _key = 'truth_files_jwt';
  final LocalStore _store;

  @override
  Future<String?> read() => _store.read(_key);

  @override
  Future<void> write(String token) => _store.write(_key, token);

  @override
  Future<void> delete() => _store.delete(_key);
}

/// 包住另一個儲存，任何操作都不會丟出例外；寫入失敗時退回記憶體
/// （這次仍可正常使用，重新整理或重開 APP 後需要重新登入）。
class FallbackTokenStorage implements TokenStorage {
  FallbackTokenStorage(this._primary);

  final TokenStorage _primary;
  String? _memory;

  @override
  Future<String?> read() async {
    if (_memory != null) return _memory;
    String? token;
    await _attempt('讀取', () async => token = await _primary.read());
    return token;
  }

  @override
  Future<void> write(String token) async {
    if (await _attempt('寫入', () => _primary.write(token))) {
      _memory = null;
      return;
    }
    _memory = token;
    // 清掉可能殘留的舊 token，避免下次啟動用舊帳號恢復登入
    await _attempt('清除', _primary.delete);
  }

  @override
  Future<void> delete() async {
    _memory = null;
    await _attempt('刪除', _primary.delete);
  }

  // 用 catch 而不是 on Exception：瀏覽器不支援時丟出的 UnsupportedError 屬於 Error
  Future<bool> _attempt(String action, Future<void> Function() run) async {
    try {
      await run();
      return true;
    } catch (e) {
      debugPrint('登入憑證$action失敗：$e');
      return false;
    }
  }
}

class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage([this._token]);

  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> write(String token) async => _token = token;

  @override
  Future<void> delete() async => _token = null;
}
