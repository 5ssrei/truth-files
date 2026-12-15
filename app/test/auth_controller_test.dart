import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/api/api_client.dart';
import 'package:truth_files/state/auth_controller.dart';
import 'package:truth_files/state/token_storage.dart';
import 'package:truth_files/state/validators.dart';

import 'fake_backend.dart';

void main() {
  late FakeBackend backend;
  late ApiClient api;

  setUp(() {
    backend = FakeBackend();
    api = ApiClient(baseUrl: 'http://test/api', client: backend.client);
  });

  test('restore without stored token → signedOut', () async {
    final auth = AuthController(api: api, storage: MemoryTokenStorage());
    await auth.restore();
    expect(auth.status, AuthStatus.signedOut);
  });

  test('restore with valid stored token → signedIn with profile', () async {
    final auth = AuthController(api: api, storage: MemoryTokenStorage(FakeBackend.validToken));
    await auth.restore();
    expect(auth.status, AuthStatus.signedIn);
    expect(auth.profile!.displayName, '福爾摩斯');
  });

  test('restore with expired token clears storage', () async {
    final storage = MemoryTokenStorage('token-expired');
    final auth = AuthController(api: api, storage: storage);
    await auth.restore();
    expect(auth.status, AuthStatus.signedOut);
    expect(await storage.read(), isNull);
  });

  test('login success stores token; logout clears it', () async {
    final storage = MemoryTokenStorage();
    final auth = AuthController(api: api, storage: storage);
    expect(await auth.login('holmes', 'password123'), isTrue);
    expect(auth.status, AuthStatus.signedIn);
    expect(await storage.read(), FakeBackend.validToken);
    expect(api.token, FakeBackend.validToken);

    await auth.logout();
    expect(auth.status, AuthStatus.signedOut);
    expect(await storage.read(), isNull);
    expect(api.token, isNull);
  });

  test('login failure shows backend message', () async {
    final auth = AuthController(api: api, storage: MemoryTokenStorage());
    await auth.restore();
    expect(await auth.login('holmes', 'bad-password'), isFalse);
    expect(auth.error, '帳號或密碼錯誤');
    expect(auth.status, AuthStatus.signedOut);
  });

  test('register creates account and signs in', () async {
    final auth = AuthController(api: api, storage: MemoryTokenStorage());
    final ok = await auth.register(username: 'watson', email: 'w@example.com', password: 'password123', displayName: '華生');
    expect(ok, isTrue);
    expect(auth.profile!.displayName, '華生');
  });

  group('validators match backend rules', () {
    test('username', () {
      expect(Validators.username('ab'), isNotNull);
      expect(Validators.username('有中文'), isNotNull);
      expect(Validators.username('holmes_221b'), isNull);
    });
    test('password length 8–72', () {
      expect(Validators.password('1234567'), isNotNull);
      expect(Validators.password('12345678'), isNull);
      expect(Validators.password('x' * 73), isNotNull);
    });
    test('email', () {
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('a@b.co'), isNull);
    });
  });
}
