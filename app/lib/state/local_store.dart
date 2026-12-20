import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 這台裝置上的 key-value 儲存。讀寫失敗時會丟出例外，由呼叫端決定如何處理。
abstract class LocalStore {
  /// 手機與桌面版用安全儲存；網頁版用 localStorage。
  ///
  /// flutter_secure_storage 的網頁版需要 WebCrypto，瀏覽器只在 HTTPS 或 localhost 提供，
  /// 用 http://區網IP 開啟時一寫入就會丟出 UnsupportedError。
  factory LocalStore.forPlatform({bool isWeb = kIsWeb}) => isWeb ? PrefsLocalStore() : SecureLocalStore();

  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Android Keystore／iOS Keychain／Windows 加密儲存。
class SecureLocalStore implements LocalStore {
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// shared_preferences：網頁版即 localStorage，沒有加密，不需要 WebCrypto。
class PrefsLocalStore implements LocalStore {
  @override
  Future<String?> read(String key) async => (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String key, String value) async {
    if (!await (await SharedPreferences.getInstance()).setString(key, value)) {
      throw StateError('shared_preferences 寫入失敗：$key');
    }
  }

  @override
  Future<void> delete(String key) async {
    if (!await (await SharedPreferences.getInstance()).remove(key)) {
      throw StateError('shared_preferences 刪除失敗：$key');
    }
  }
}
