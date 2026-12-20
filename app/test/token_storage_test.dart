import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:truth_files/api/api_client.dart';
import 'package:truth_files/state/auth_controller.dart';
import 'package:truth_files/state/guide_prefs.dart';
import 'package:truth_files/state/local_store.dart';
import 'package:truth_files/state/token_storage.dart';

import 'fake_backend.dart';

/// 模擬 http://區網IP 下的瀏覽器：丟出的是 Error（不是 Exception），與外掛實際行為相同。
class BrokenTokenStorage implements TokenStorage {
  @override
  Future<String?> read() async => throw UnsupportedError('secure context only');

  @override
  Future<void> write(String token) async => throw UnsupportedError('secure context only');

  @override
  Future<void> delete() async => throw UnsupportedError('secure context only');
}

/// 讀取與刪除正常，只有寫入失敗（例如空間已滿）。
class ReadOnlyTokenStorage extends MemoryTokenStorage {
  ReadOnlyTokenStorage(super.token);

  @override
  Future<void> write(String token) async => throw Exception('quota exceeded');
}

void main() {
  group('儲存失敗時登入流程不中斷', () {
    late ApiClient api;
    late FakeBackend backend;
    late AuthController auth;

    setUp(() {
      backend = FakeBackend();
      api = ApiClient(baseUrl: 'http://test/api', client: backend.client);
      auth = AuthController(api: api, storage: BrokenTokenStorage());
    });

    test('讀取失敗 → 進登入頁，不會卡在啟動畫面', () async {
      await auth.restore();
      expect(auth.status, AuthStatus.signedOut);
    });

    test('寫入失敗 → 登入仍成功，並有呼叫 /me', () async {
      expect(await auth.login('holmes', 'password123'), isTrue);
      expect(auth.status, AuthStatus.signedIn);
      expect(auth.profile!.displayName, '福爾摩斯');
      expect(auth.busy, isFalse);
      expect(api.token, FakeBackend.validToken);
      expect(backend.requests.map((r) => r.url.path), contains('/api/me'));
    });

    test('寫入失敗 → 註冊仍成功', () async {
      final ok = await auth.register(
          username: 'watson', email: 'w@example.com', password: 'password123', displayName: '華生');
      expect(ok, isTrue);
      expect(auth.status, AuthStatus.signedIn);
    });

    test('刪除失敗 → 仍可登出', () async {
      await auth.login('holmes', 'password123');
      await auth.logout();
      expect(auth.status, AuthStatus.signedOut);
      expect(api.token, isNull);
    });
  });

  group('FallbackTokenStorage', () {
    test('寫入失敗退回記憶體，刪除後清空', () async {
      final storage = FallbackTokenStorage(BrokenTokenStorage());
      await storage.write('new');
      expect(await storage.read(), 'new');
      await storage.delete();
      expect(await storage.read(), isNull);
    });

    test('寫入失敗時清掉殘留的舊 token', () async {
      final primary = ReadOnlyTokenStorage('old');
      final storage = FallbackTokenStorage(primary);
      await storage.write('new');
      expect(await storage.read(), 'new');
      expect(await primary.read(), isNull);
    });

    test('正常時寫入原本的儲存', () async {
      final primary = MemoryTokenStorage();
      await FallbackTokenStorage(primary).write('t');
      expect(await primary.read(), 't');
    });
  });

  group('LocalStore', () {
    test('網頁版不用安全儲存；手機與桌面版維持安全儲存', () {
      expect(LocalStore.forPlatform(isWeb: true), isA<PrefsLocalStore>());
      expect(LocalStore.forPlatform(isWeb: false), isA<SecureLocalStore>());
    });

    test('網頁版儲存：token 與說明紀錄可寫入、重新讀取、刪除', () async {
      SharedPreferences.setMockInitialValues({});
      await DeviceTokenStorage(PrefsLocalStore()).write('t');
      expect(await DeviceTokenStorage(PrefsLocalStore()).read(), 't');
      await DeviceTokenStorage(PrefsLocalStore()).delete();
      expect(await DeviceTokenStorage(PrefsLocalStore()).read(), isNull);

      await DeviceGuidePrefs(PrefsLocalStore()).setGuideSeen(true);
      await DeviceGuidePrefs(PrefsLocalStore()).markCaseRulesSeen('TF-002');
      expect(await DeviceGuidePrefs(PrefsLocalStore()).guideSeen(), isTrue);
      expect(await DeviceGuidePrefs(PrefsLocalStore()).caseRulesSeen('TF-002'), isTrue);
    });
  });
}
