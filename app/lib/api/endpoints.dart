import '../models/auth_models.dart';
import '../models/case_models.dart';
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
      [for (final j in await _api.get('/leaderboard') as List) LeaderboardEntry.fromJson(j as Map<String, dynamic>)];
}
