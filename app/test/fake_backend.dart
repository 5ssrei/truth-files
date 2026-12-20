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
  bool statsDown = false;

  /// 案件列表中的封存檔案數量（TF-003 起）。
  int lockedCases = 0;

  // ---- 線索牆紅線（存在後端）----
  final boardLinks = <(int, int)>{};
  bool boardLinksDown = false;

  // ---- 警政資料庫與查證任務（測試用的假數字，不是真實資料）----
  int caseDataChecks = 0;
  bool policeDbLimited = false;
  final policeDbQueries = <Map<String, dynamic>>[];
  final solvedChecks = <int, String>{};
  final checkAttempts = <int, int>{};
  static const _checkAnswers = {1: '15217', 2: '10.5', 3: '分心駕駛'};
  static const _checkDisplay = {1: '15,217 件', 2: '10.5%', 3: '分心駕駛（297 件）'};
  final dataCheckEvidence = <int, Map<String, dynamic>>{
    for (final i in [1, 2, 3])
      i: {'caseEvidenceId': 200 + i, 'name': '查證結果$i', 'category': 'DOCUMENT', 'description': '查證說明$i',
          'imageUrl': null, 'foundLocation': '警政資料庫', 'collectedAt': null},
  };
  static const _sources = [
    {
      'datasetName': '測試資料集', 'agency': '內政部警政署', 'sourceUrl': 'https://data.gov.tw/dataset/0',
      'licenseName': '政府資料開放授權條款－第1版', 'licenseUrl': 'https://data.gov.tw/license',
      'attribution': ['內政部警政署 測試資料集', '此開放資料依政府資料開放授權條款 (Open Government Data License) 進行公眾釋出，使用者於遵守本條款各項規定之前提下，得利用之。', '政府資料開放授權條款：https://data.gov.tw/license'],
    },
  ];

  Map<String, dynamic> _dataChecks() => {
        'checks': [
          for (final i in [1, 2, 3])
            {
              'checkId': i, 'order': i, 'title': '查證題$i', 'question': '題目說明$i',
              'answerType': ['INTEGER', 'PERCENT', 'CATEGORY'][i - 1],
              'completed': solvedChecks.containsKey(i), 'attempts': checkAttempts[i] ?? 0,
              'solvedAnswer': solvedChecks[i],
              'choices': i == 3 ? ['分心駕駛', '酒醉(後)駕駛', '未注意車前狀態'] : null,
            },
        ],
        'completed': solvedChecks.length, 'total': 3, 'sources': _sources,
      };

  // ---- 交通統計（測試用的小數字，不是真實資料）----
  final trafficStats = <String, dynamic>{
    'totalRows': 1234,
    'earliest': '2025-01-01T00:05:00',
    'latest': '2025-12-31T23:59:00',
    'byYear': [
      {'year': 2025, 'accidentClass': 'A1', 'accidents': 4, 'deaths': 5, 'injuries': 1},
      {'year': 2025, 'accidentClass': 'A2', 'accidents': 1230, 'deaths': 0, 'injuries': 1500},
    ],
    'byCounty': [
      {'county': '測試市', 'accidents': 1000, 'avgCasualty': 1.2},
      {'county': '範例縣', 'accidents': 234, 'avgCasualty': 1.1},
    ],
    'byHour': [
      for (var h = 0; h < 24; h++) {'hour': h, 'accidents': h == 17 ? 200 : 40},
    ],
    'topCauses': [
      {'cause': '測試肇因甲', 'accidents': 600},
      {'cause': '測試肇因乙', 'accidents': 300},
    ],
    'sources': [
      {
        'datasetName': '測試資料集',
        'agency': '內政部警政署',
        'sourceUrl': 'https://data.gov.tw/dataset/0',
        'licenseName': '政府資料開放授權條款－第1版',
        'licenseUrl': 'https://data.gov.tw/license',
        'attribution': ['內政部警政署 測試資料集', '此開放資料依政府資料開放授權條款 (Open Government Data License) 進行公眾釋出，使用者於遵守本條款各項規定之前提下，得利用之。', '政府資料開放授權條款：https://data.gov.tw/license'],
      },
    ],
    'computedAt': '2026-12-15T10:00:00',
  };

  static const validToken = 'token-holmes';

  // ---- 遊戲狀態（案件 1、進度 1）----
  static const murdererId = 12;
  String status = 'IN_PROGRESS';
  int score = 0;
  int hintsUsed = 0;
  int attempts = 0;
  final collected = <int>{};

  // ---- AI（模擬，不連外）----
  bool aiDown = false;
  int questionLimit = 3;
  int analysesLeft = 2;
  final dialogues = <int, List<Map<String, dynamic>>>{};
  int _msgId = 0;
  final hintTexts = ['提示一：看看地板。', '提示二：監視器時間有缺口。'];
  final locationEvidence = <String, List<Map<String, dynamic>>>{
    '畫廊大廳': [
      {'caseEvidenceId': 101, 'name': '沾泥鞋印', 'category': 'FORENSIC', 'description': '大廳地板上的鞋印。', 'imageUrl': null, 'foundLocation': '畫廊大廳', 'collectedAt': null},
      {'caseEvidenceId': 102, 'name': '破碎相框', 'category': 'PHYSICAL', 'description': '大廳的相框。', 'imageUrl': null, 'foundLocation': '畫廊大廳', 'collectedAt': null},
    ],
    '辦公室': [
      {'caseEvidenceId': 103, 'name': '監視器紀錄', 'category': 'DIGITAL', 'description': '辦公室監視器畫面。', 'imageUrl': null, 'foundLocation': '辦公室', 'collectedAt': null},
    ],
  };
  static const _solution = {
    'murdererCaseSuspectId': murdererId, 'murdererName': '嫌疑人2',
    'motive': '動機說明', 'method': '手法說明', 'explanation': '破案推理說明',
  };

  Map<String, dynamic> _progress() => {
        'progressId': 1, 'caseId': 1, 'status': status, 'score': score, 'hintsUsed': hintsUsed,
        'attempts': attempts, 'attemptsLeft': status == 'IN_PROGRESS' ? 3 - attempts : 0,
        'startedAt': '2026-12-15T10:00:00', 'completedAt': null,
      };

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
               'location': '台北', 'difficulty': 2, 'maxScore': 1000, 'status': 'PUBLISHED'},
              for (var i = 0; i < lockedCases; i++)
                {'caseId': 3 + i, 'caseCode': 'TF-00${3 + i}', 'title': '封存案件${3 + i}', 'summary': '封存摘要${3 + i}',
                 'location': null, 'difficulty': 2, 'maxScore': null, 'status': 'LOCKED'},
            ]);
          case ('GET', '/cases/1'):
            return _json({'caseId': 1, 'caseCode': 'TF-001', 'title': '雨夜畫廊', 'summary': '館長在閉館後身亡。',
                'background': '背景說明', 'location': '台北', 'difficulty': 2, 'maxScore': 1000, 'dataChecks': caseDataChecks});
          case ('GET', '/cases/1/suspects'):
            return _json([
              for (var i = 1; i <= 4; i++)
                {'caseSuspectId': 10 + i, 'name': '嫌疑人$i', 'age': 30 + i, 'occupation': '職業$i',
                 'personality': null, 'publicProfile': null, 'avatarUrl': null,
                 'relationToVictim': '同事', 'publicAlibi': '在家'},
            ]);
          case ('POST', '/cases/1/start'):
            return _json(_progress());
          case ('GET', '/cases/1/evidence'):
            return _json([
              for (final loc in locationEvidence.keys) {'location': loc, 'evidenceCount': locationEvidence[loc]!.length},
            ]);
          case ('GET', '/progress/1'):
            return _json(_progress());
          case ('POST', '/progress/1/investigate'):
            if (status != 'IN_PROGRESS') return _error(409, '此案件已結束');
            final loc = body()['location'] as String;
            final items = locationEvidence[loc];
            if (items == null) return _error(404, '找不到此調查地點');
            final fresh = items.where((e) => !collected.contains(e['caseEvidenceId'])).toList();
            for (final e in fresh) {
              collected.add(e['caseEvidenceId'] as int);
            }
            return _json({'location': loc, 'newlyCollected': fresh, 'totalCollected': collected.length});
          case ('GET', '/progress/1/inventory'):
            return _json([
              for (final items in locationEvidence.values)
                for (final e in items)
                  if (collected.contains(e['caseEvidenceId'])) e,
              for (final e in dataCheckEvidence.values)
                if (collected.contains(e['caseEvidenceId'])) e,
            ]);
          case ('POST', '/progress/1/hint'):
            if (hintsUsed >= hintTexts.length) return _error(409, '目前沒有新的提示，請先收集更多證據');
            hintsUsed++;
            return _json({'content': hintTexts[hintsUsed - 1], 'hintLevel': hintsUsed, 'hintsUsed': hintsUsed, 'scorePenaltyPerHint': 50});
          case ('GET', '/progress/1/hints'):
            return _json([for (var i = 0; i < hintsUsed; i++) {'caseClueId': i + 1, 'content': hintTexts[i], 'hintLevel': i + 1}]);
          case ('POST', '/progress/1/accuse'):
            if (status != 'IN_PROGRESS') return _error(409, '此案件已結束');
            if (caseDataChecks > 0 && solvedChecks.length < 3) {
              return _error(409, '還缺少關鍵查證：請先到「警政資料庫」完成查證任務（已完成 ${solvedChecks.length}／3）');
            }
            final suspect = body()['caseSuspectId'] as int;
            final correct = suspect == murdererId;
            final wrongBefore = attempts;
            attempts++;
            var awarded = 0;
            if (correct) {
              awarded = (500 + 100 * collected.length - 50 * hintsUsed - 100 * wrongBefore).clamp(0, 1000);
              score = awarded;
              status = 'SOLVED';
            } else if (attempts >= 3) {
              status = 'FAILED';
            }
            return _json({
              'correct': correct, 'scoreAwarded': awarded, 'status': status, 'attempts': attempts,
              'attemptsLeft': status == 'IN_PROGRESS' ? 3 - attempts : 0,
              'solution': status == 'SOLVED' ? _solution : null,
            });
          case ('GET', '/progress/1/solution'):
            if (status != 'SOLVED') return _error(409, '案件尚未破案');
            return _json(_solution);
          case ('POST', '/progress/1/dialogue'):
            if (status != 'IN_PROGRESS') return _error(409, '此案件已結束');
            final b = body();
            final sid = b['caseSuspectId'] as int;
            final log = dialogues.putIfAbsent(sid, () => []);
            final asked = log.where((m) => m['sender'] == 'PLAYER').length;
            if (asked >= questionLimit) return _error(429, '對這位嫌疑犯的審問次數已用完');
            final ev = b['presentedEvidenceId'] as int?;
            if (ev != null && !collected.contains(ev)) return _error(400, '只能出示已取得的證據');
            if (aiDown) return _error(503, 'AI 暫時無法使用，請稍後再試');
            final evName = ev == null ? null : locationEvidence.values.expand((l) => l).firstWhere((e) => e['caseEvidenceId'] == ev)['name'];
            final q = {'messageId': ++_msgId, 'sender': 'PLAYER', 'content': '${evName == null ? '' : '〔出示證據：$evName〕'}${b['message']}', 'createdAt': null};
            final a = {'messageId': ++_msgId, 'sender': 'SUSPECT', 'content': evName == null ? '我那晚一直在家。' : '那個……$evName我不清楚。', 'createdAt': null};
            log.addAll([q, a]);
            return _json({'question': q, 'reply': a, 'questionsLeft': questionLimit - asked - 1});
          case ('GET', final p) when p.startsWith('/progress/1/dialogue/'):
            final sid = int.parse(p.split('/').last);
            final log = dialogues[sid] ?? [];
            return _json({'caseSuspectId': sid, 'messages': log,
                'questionsLeft': questionLimit - log.where((m) => m['sender'] == 'PLAYER').length});
          case ('GET', '/progress/1/analyze'):
            return _json({'analysesLeft': analysesLeft});
          case ('POST', '/progress/1/analyze'):
            final ids = (body()['caseEvidenceIds'] as List).cast<int>();
            if (ids.any((i) => !collected.contains(i))) return _error(400, '只能分析已取得的證據');
            if (analysesLeft <= 0) return _error(429, '本案的 AI 分析次數已用完');
            if (aiDown) return _error(503, 'AI 暫時無法使用，請稍後再試');
            analysesLeft--;
            return _json({'caseEvidenceIds': ids, 'analysis': '鞋印與相框的位置互相矛盾。', 'analysesLeft': analysesLeft});
          case ('GET', '/leaderboard') when req.url.queryParameters.containsKey('caseId'):
            return _json([
              if (status == 'SOLVED') {'rank': 1, 'displayName': '福爾摩斯', 'score': score, 'hintsUsed': hintsUsed, 'completedAt': null},
            ]);
          case ('GET', '/police-db/options'):
            return _json({
              'years': [2025], 'accidentClasses': ['A1', 'A2'], 'counties': ['測試市', '花蓮縣'],
              'weathers': ['晴', '雨'], 'roadTypes': ['市區道路'], 'accidentTypes': ['車與車／側撞'],
              'primaryCauses': ['分心駕駛', '酒醉(後)駕駛'],
              'groupBys': [{'value': 'COUNTY', 'label': '縣市'}, {'value': 'HOUR', 'label': '時段（時）'}],
              'minCell': 3, 'sources': _sources,
            });
          case ('POST', '/police-db/query'):
            if (policeDbLimited) return _error(429, '查詢太頻繁了，請稍候一分鐘再查');
            final b = body();
            policeDbQueries.add(b);
            final f = (b['filter'] as Map?)?.cast<String, dynamic>() ?? {};
            final small = f['county'] == '花蓮縣';
            return _json({
              'description': '${f['year'] ?? ''} 年・${f['county'] ?? '全國'}', 'accidents': small ? null : 1234,
              'deaths': small ? null : 5, 'injuries': small ? null : 1500, 'suppressed': small,
              'sharePercent': small ? null : 10.5, 'shareBase': '占 2025 年全部事故',
              'groupBy': b['groupBy'], 'groupByLabel': b['groupBy'] == null ? null : '縣市',
              'groups': b['groupBy'] == null
                  ? []
                  : [
                      {'label': '測試市', 'accidents': 1233, 'deaths': 5, 'injuries': 1499, 'suppressed': false, 'sharePercent': 99.9},
                      {'label': '花蓮縣', 'accidents': null, 'deaths': null, 'injuries': null, 'suppressed': true, 'sharePercent': null},
                    ],
              'totalGroups': b['groupBy'] == null ? 0 : 2, 'groupsTruncated': false, 'minCell': 3, 'sources': _sources,
            });
          case ('GET', '/progress/1/data-checks'):
            return _json(_dataChecks());
          case ('POST', final p) when p.startsWith('/progress/1/data-checks/'):
            if (status != 'IN_PROGRESS') return _error(409, '此案件已結束');
            final id = int.parse(p.split('/').last);
            final ans = (body()['answer'] as String).replaceAll(',', '').replaceAll('%', '').trim();
            if (id != 3 && double.tryParse(ans) == null) return _error(400, '請填入數字');
            checkAttempts[id] = (checkAttempts[id] ?? 0) + 1;
            final correct = ans == _checkAnswers[id];
            Map<String, dynamic>? unlocked;
            if (correct && !solvedChecks.containsKey(id)) {
              solvedChecks[id] = _checkDisplay[id]!;
              collected.add(200 + id);
              unlocked = dataCheckEvidence[id];
            }
            return _json({
              'correct': correct, 'alreadySolved': false, 'attempts': checkAttempts[id],
              'solvedAnswer': correct ? _checkDisplay[id] : null, 'unlockedEvidence': unlocked,
              'completed': solvedChecks.length, 'total': 3,
              'message': correct ? '查證成功！已解鎖新證據。' : '和警政資料不符，請再查一次。',
            });
          case ('GET', '/progress/1/board-links'):
            return _json([for (final (e, s) in boardLinks) {'caseEvidenceId': e, 'caseSuspectId': s}]);
          case ('PUT' || 'DELETE', final p) when p.startsWith('/progress/1/board-links/'):
            if (boardLinksDown) return _error(500, '伺服器錯誤');
            final ids = p.split('/').skip(4).map(int.parse).toList();
            if (req.method == 'PUT') {
              if (!collected.contains(ids[0])) return _error(400, '只能連接已取得的證據');
              boardLinks.add((ids[0], ids[1]));
            } else {
              boardLinks.remove((ids[0], ids[1]));
            }
            return http.Response('', 204);
          case ('GET', '/stats/traffic'):
            if (statsDown) return _error(500, '統計暫時無法使用');
            return _json(trafficStats);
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
