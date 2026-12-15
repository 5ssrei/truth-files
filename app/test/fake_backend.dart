import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// 模擬 Spring Boot 後端（只在測試使用）。
class FakeBackend {
  final users = <String, Map<String, String>>{
    'holmes': {'password': 'password123', 'email': 'holmes@example.com', 'displayName': '福爾摩斯'},
  };
  final requests = <http.Request>[];
  bool offline = false;

  static const validToken = 'token-holmes';

  MockClient get client => MockClient((req) async {
        requests.add(req);
        if (offline) throw http.ClientException('offline');
        final path = req.url.path.replaceFirst('/api', '');
        final auth = req.headers['Authorization'];
        Map<String, dynamic> body() => jsonDecode(utf8.decode(req.bodyBytes)) as Map<String, dynamic>;

        switch ((req.method, path)) {
          case ('POST', '/auth/login'):
            final b = body();
            final u = users[b['username']];
            if (u == null || u['password'] != b['password']) return _error(401, '帳號或密碼錯誤');
            return _json(_session(b['username'] as String, u));
          case ('POST', '/auth/register'):
            final b = body();
            if (users.containsKey(b['username'])) return _error(409, '帳號已被使用');
            users[b['username'] as String] = {
              'password': b['password'] as String,
              'email': b['email'] as String,
              'displayName': b['displayName'] as String,
            };
            return _json(_session(b['username'] as String, users[b['username']]!), 201);
          case ('GET', '/me'):
            final name = auth?.replaceFirst('Bearer token-', '');
            final u = users[name];
            if (u == null) return _error(401, '請先登入');
            return _json({
              'userId': 1, 'username': name, 'email': u['email'], 'displayName': u['displayName'],
              'role': 'PLAYER', 'createdAt': '2026-12-15T10:00:00', 'records': [],
            });
          case ('GET', '/cases'):
            return _json([
              {'caseId': 1, 'caseCode': 'TF-001', 'title': '雨夜畫廊', 'summary': '館長在閉館後身亡。',
               'location': '台北', 'difficulty': 2, 'maxScore': 1000},
            ]);
          case ('GET', '/cases/1'):
            return _json({'caseId': 1, 'caseCode': 'TF-001', 'title': '雨夜畫廊', 'summary': '館長在閉館後身亡。',
                'background': '背景說明', 'location': '台北', 'difficulty': 2, 'maxScore': 1000});
          case ('GET', '/cases/1/suspects'):
            return _json([
              for (var i = 1; i <= 4; i++)
                {'caseSuspectId': 10 + i, 'name': '嫌疑人$i', 'age': 30 + i, 'occupation': '職業$i',
                 'personality': null, 'publicProfile': null, 'avatarUrl': null,
                 'relationToVictim': '同事', 'publicAlibi': '在家'},
            ]);
          case ('GET', '/leaderboard'):
            return _json([
              {'rank': 1, 'userId': 1, 'displayName': '福爾摩斯', 'totalScore': 700, 'casesSolved': 1, 'totalHints': 1},
            ]);
        }
        return _error(404, '找不到資源');
      });

  static Map<String, dynamic> _session(String username, Map<String, String> u) => {
        'token': 'token-$username', 'userId': 1, 'username': username,
        'displayName': u['displayName'], 'role': 'PLAYER',
      };

  /// 與 Spring 相同：Content-Type 不帶 charset，內容為 UTF-8。
  static http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

  static http.Response _error(int status, String message) =>
      _json({'status': status, 'error': 'x', 'message': message, 'timestamp': '2026-12-15T10:00:00'}, status);
}
