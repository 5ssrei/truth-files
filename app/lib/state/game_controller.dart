import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../api/endpoints.dart';
import '../models/case_models.dart';
import '../models/game_models.dart';
import '../models/police_db_models.dart';

/// 一個案件的遊戲狀態：進度、地點、證據背包、提示、線索牆連線。
class GameController extends ChangeNotifier {
  GameController({required this.caseId, required CaseApi caseApi, required GameApi gameApi, PoliceDbApi? policeDbApi})
      : _caseApi = caseApi,
        _gameApi = gameApi,
        _policeDbApi = policeDbApi;

  final int caseId;
  final CaseApi _caseApi;
  final GameApi _gameApi;
  final PoliceDbApi? _policeDbApi;

  /// 警政資料庫查證任務（本案沒有查證時為 null）。
  DataChecks? dataChecks;

  /// 還有查證沒完成時不能指認。
  bool get dataChecksPending => dataChecks != null && !dataChecks!.allDone;

  CaseDetail? detail;
  List<Suspect> suspects = const [];
  List<LocationInfo> locations = const [];
  Progress? progress;
  List<EvidenceItem> inventory = [];
  List<Hint> hints = [];

  /// 線索牆連線（目前只存在記憶體，離開案件後重置）。
  final Set<BoardLink> links = {};

  bool loading = true;
  bool busy = false;
  String? loadError;

  int get totalEvidence => locations.fold(0, (s, l) => s + l.evidenceCount) + (detail?.dataChecks ?? 0);

  int collectedAt(String location) => inventory.where((e) => e.foundLocation == location).length;

  bool isSearched(LocationInfo l) => collectedAt(l.location) >= l.evidenceCount;

  Future<void> load() async {
    loading = true;
    loadError = null;
    notifyListeners();
    try {
      final started = _gameApi.start(caseId);
      final results = await Future.wait([
        _caseApi.detail(caseId),
        _caseApi.suspects(caseId),
        _gameApi.locations(caseId),
        started,
      ]);
      detail = results[0] as CaseDetail;
      suspects = results[1] as List<Suspect>;
      locations = results[2] as List<LocationInfo>;
      progress = results[3] as Progress;
      final pid = progress!.progressId;
      final more = await Future.wait([_gameApi.inventory(pid), _gameApi.usedHints(pid)]);
      inventory = more[0] as List<EvidenceItem>;
      hints = more[1] as List<Hint>;
      if ((detail?.dataChecks ?? 0) > 0 && _policeDbApi != null) {
        dataChecks = await _policeDbApi.dataChecks(pid);
      }
    } on ApiException catch (e) {
      loadError = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// 搜查地點，回傳這次新取得的證據。
  Future<List<EvidenceItem>> investigate(String location) =>
      _busy(() async {
        final found = await _gameApi.investigate(progress!.progressId, location);
        inventory = [...inventory, ...found];
        return found;
      });

  Future<Hint> requestHint() => _busy(() async {
        final (hint, used) = await _gameApi.hint(progress!.progressId);
        hints = [...hints, hint];
        progress = progress!.copyWith(hintsUsed: used);
        return hint;
      });

  Future<AccusationResult> accuse(int caseSuspectId, String? reasoning) => _busy(() async {
        final result = await _gameApi.accuse(progress!.progressId, caseSuspectId, reasoning);
        progress = await _gameApi.progress(progress!.progressId);
        return result;
      });

  // ---- 警政資料庫查證 ----

  PoliceDbApi? get policeDbApi => _policeDbApi;

  /// 送出查證答案；答對時把解鎖的證據放進背包並更新查證進度。
  Future<DataCheckResult> answerDataCheck(int checkId, String answer) => _busy(() async {
        final r = await _policeDbApi!.answer(progress!.progressId, checkId, answer);
        final unlocked = r.unlockedEvidence;
        if (unlocked != null) inventory = [...inventory, unlocked];
        dataChecks = await _policeDbApi.dataChecks(progress!.progressId);
        return r;
      });

  Future<SolutionReveal> solution() => _gameApi.solution(progress!.progressId);

  Future<List<CaseRankEntry>> caseLeaderboard() => _gameApi.caseLeaderboard(caseId);

  // ---- AI 審問與證據分析 ----

  Future<DialogueHistory> dialogueHistory(int caseSuspectId) =>
      _gameApi.dialogueHistory(progress!.progressId, caseSuspectId);

  Future<DialogueTurn> talk(int caseSuspectId, String message, {int? presentedEvidenceId}) =>
      _gameApi.talk(progress!.progressId, caseSuspectId, message, presentedEvidenceId: presentedEvidenceId);

  Future<int> analysesLeft() => _gameApi.analysesLeft(progress!.progressId);

  Future<AnalysisResult> analyze(List<int> caseEvidenceIds) => _gameApi.analyze(progress!.progressId, caseEvidenceIds);

  void toggleLink(int evidenceId, int suspectId) {
    final link = (evidenceId: evidenceId, suspectId: suspectId);
    if (!links.remove(link)) links.add(link);
    notifyListeners();
  }

  Future<T> _busy<T>(Future<T> Function() action) async {
    busy = true;
    notifyListeners();
    try {
      return await action();
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
