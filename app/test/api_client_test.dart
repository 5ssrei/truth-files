import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/api/api_client.dart';
import 'package:truth_files/api/endpoints.dart';

import 'fake_backend.dart';

void main() {
  late FakeBackend backend;
  late ApiClient api;

  setUp(() {
    backend = FakeBackend();
    api = ApiClient(baseUrl: 'http://test/api', client: backend.client);
  });

  test('decodes UTF-8 Chinese even without charset header', () async {
    final cases = await CaseApi(api).list();
    expect(cases.single.title, '雨夜畫廊');
  });

  test('sends bearer token only when set', () async {
    await CaseApi(api).list();
    expect(backend.requests.last.headers.containsKey('Authorization'), isFalse);
    api.token = 'abc';
    await CaseApi(api).list();
    expect(backend.requests.last.headers['Authorization'], 'Bearer abc');
  });

  test('turns backend error JSON into ApiException with its message', () async {
    await expectLater(
      AuthApi(api).login('holmes', 'wrong'),
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'status', 401)
          .having((e) => e.message, 'message', '帳號或密碼錯誤')),
    );
  });

  test('network failure becomes statusCode 0 with friendly message', () async {
    backend.offline = true;
    await expectLater(
      CaseApi(api).list(),
      throwsA(isA<ApiException>().having((e) => e.isNetwork, 'isNetwork', true)),
    );
  });

  test('401 while signed in triggers onUnauthorized', () async {
    var called = false;
    api.onUnauthorized = () => called = true;
    api.token = 'token-nobody';
    await expectLater(AuthApi(api).me(), throwsA(isA<ApiException>()));
    expect(called, isTrue);
  });
}
