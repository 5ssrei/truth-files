import '../models/auth_models.dart';
import '../models/case_models.dart';
import '../models/game_models.dart';
import '../models/police_db_models.dart';
import '../models/stats_models.dart';
import 'api_client.dart';

class AuthApi {
  AuthApi(this._api);

  final ApiClient _api;

  Future<AuthSession> login(String username, String password) async =>
      AuthSession.fromJson(await _api.post('/auth/login', {'username': username, 'password': password}));

  Future<AuthSession> register({required String username, required String email, required String password, required String displayName}) async =>
      AuthSession.fromJson(await _api.post('/auth/register', {
        'username': username,
        'email': email,
        'password': password,
        'displayName': displayName,
      }));

  Future<Profile> me() async => Profile.fromJson(await _api.get('/me'));
}

class CaseApi {
  CaseApi(this._api);

  final ApiClient _api;

  Future<List<CaseSummary>> list() async =>
      [for (final j in await _api.get('/cases') as List) CaseSummary.fromJson(j as Map<String, dynamic>)];

  Future<CaseDetail> detail(int caseId) async => CaseDetail.fromJson(await _api.get('/cases/$caseId'));

  Future<List<Suspect>> suspects(int caseId) async =>
      [for (final j in await _api.get('/cases/$caseId/suspects') as List) Suspect.fromJson(j as Map<String, dynamic>)];

  Future<List<LeaderboardEntry>> leaderboard() async =>
      [for (final j in await _api.get('/leaderboard?limit=100') as List) LeaderboardEntry.fromJson(j as Map<String, dynamic>)];

  /// 警政署交通事故公開資料統計（含來源與顯名聲明，不需登入）。
  Future<TrafficStats> trafficStats() async =>
      TrafficStats.fromJson(await _api.get('/stats/traffic') as Map<String, dynamic>);
}

class GameApi {
  GameApi(this._api);

  final ApiClient _api;

  Future<Progress> start(int caseId) async => Progress.fromJson(await _api.post('/cases/$caseId/start'));

  Future<Progress> progress(int progressId) async => Progress.fromJson(await _api.get('/progress/$progressId'));

  Future<List<LocationInfo>> locations(int caseId) async =>
      [for (final j in await _api.get('/cases/$caseId/evidence') as List) LocationInfo.fromJson(j as Map<String, dynamic>)];

  Future<List<EvidenceItem>> investigate(int progressId, String location) async {
    final res = await _api.post('/progress/$progressId/investigate', {'location': location}) as Map<String, dynamic>;
    return [for (final j in res['newlyCollected'] as List) EvidenceItem.fromJson(j as Map<String, dynamic>)];
  }

  Future<List<EvidenceItem>> inventory(int progressId) async =>
      [for (final j in await _api.get('/progress/$progressId/inventory') as List) EvidenceItem.fromJson(j as Map<String, dynamic>)];

  Future<(Hint, int)> hint(int progressId) async {
    final j = await _api.post('/progress/$progressId/hint') as Map<String, dynamic>;
    return (Hint.fromJson(j), (j['hintsUsed'] as num).toInt());
  }

  Future<List<Hint>> usedHints(int progressId) async =>
      [for (final j in await _api.get('/progress/$progressId/hints') as List) Hint.fromJson(j as Map<String, dynamic>)];

  Future<AccusationResult> accuse(int progressId, int caseSuspectId, String? reasoning) async =>
      AccusationResult.fromJson(await _api.post('/progress/$progressId/accuse', {
        'caseSuspectId': caseSuspectId,
        if (reasoning != null && reasoning.trim().isNotEmpty) 'reasoning': reasoning.trim(),
      }));

  Future<SolutionReveal> solution(int progressId) async =>
      SolutionReveal.fromJson(await _api.get('/progress/$progressId/solution'));

  Future<List<CaseRankEntry>> caseLeaderboard(int caseId) async =>
      [for (final j in await _api.get('/leaderboard?caseId=$caseId&limit=10') as List) CaseRankEntry.fromJson(j as Map<String, dynamic>)];

  // ---- 線索牆紅線 ----

  Future<Set<BoardLink>> boardLinks(int progressId) async => {
        for (final j in await _api.get('/progress/$progressId/board-links') as List)
          (evidenceId: (j['caseEvidenceId'] as num).toInt(), suspectId: (j['caseSuspectId'] as num).toInt()),
      };

  Future<void> setBoardLink(int progressId, BoardLink link, {required bool linked}) async {
    final path = '/progress/$progressId/board-links/${link.evidenceId}/${link.suspectId}';
    linked ? await _api.put(path) : await _api.delete(path);
  }

  // ---- AI（Phase 6）：AI 只在後端呼叫，APP 不持有任何 AI Key ----

  Future<DialogueHistory> dialogueHistory(int progressId, int caseSuspectId) async =>
      DialogueHistory.fromJson(await _api.get('/progress/$progressId/dialogue/$caseSuspectId'));

  Future<DialogueTurn> talk(int progressId, int caseSuspectId, String message, {int? presentedEvidenceId}) async =>
      DialogueTurn.fromJson(await _api.post('/progress/$progressId/dialogue', {
        'caseSuspectId': caseSuspectId,
        'message': message,
        'presentedEvidenceId': ?presentedEvidenceId,
      }));

  Future<AnalysisResult> analyze(int progressId, List<int> caseEvidenceIds) async =>
      AnalysisResult.fromJson(await _api.post('/progress/$progressId/analyze', {'caseEvidenceIds': caseEvidenceIds}));

  Future<int> analysesLeft(int progressId) async =>
      ((await _api.get('/progress/$progressId/analyze') as Map<String, dynamic>)['analysesLeft'] as num).toInt();
}

/// 遊戲內的警政資料庫（需登入；只回傳統計，附資料來源與顯名聲明）。
class PoliceDbApi {
  PoliceDbApi(this._api);

  final ApiClient _api;

  Future<PoliceDbOptions> options() async =>
      PoliceDbOptions.fromJson(await _api.get('/police-db/options') as Map<String, dynamic>);

  Future<PoliceDbResult> query(PoliceDbFilter filter, {String? groupBy, int? progressId}) async =>
      PoliceDbResult.fromJson(await _api.post('/police-db/query', {
        'filter': filter.toJson(),
        'groupBy': ?groupBy,
        'progressId': ?progressId,
      }) as Map<String, dynamic>);

  Future<DataChecks> dataChecks(int progressId) async =>
      DataChecks.fromJson(await _api.get('/progress/$progressId/data-checks') as Map<String, dynamic>);

  Future<DataCheckResult> answer(int progressId, int checkId, String answer) async => DataCheckResult.fromJson(
      await _api.post('/progress/$progressId/data-checks/$checkId', {'answer': answer}) as Map<String, dynamic>);
}
