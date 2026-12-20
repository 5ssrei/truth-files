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

  /// 線索牆連線（存在後端，重新整理或換裝置後仍在）。
  Set<BoardLink> links = {};
  Future<void> _linkQueue = Future.value();
  bool _disposed = false;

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
      final more = await Future.wait([_gameApi.inventory(pid), _gameApi.usedHints(pid), _gameApi.boardLinks(pid)]);
      inventory = more[0] as List<EvidenceItem>;
      hints = more[1] as List<Hint>;
      links = more[2] as Set<BoardLink>;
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

  /// 新增或移除一條紅線。畫面立刻更新；儲存失敗時還原並丟出 [ApiException]。
  Future<void> toggleLink(BoardLink link) async {
    final linked = !links.contains(link);
    _setLink(link, linked);
    // 依點擊順序逐一送出，連續點同一條線時結果才會和畫面一致
    final saved = _linkQueue.then((_) => _gameApi.setBoardLink(progress!.progressId, link, linked: linked));
    _linkQueue = saved.catchError((Object _) {});
    try {
      await saved;
    } catch (_) {
      _setLink(link, !linked);
      rethrow;
    }
  }

  void _setLink(BoardLink link, bool linked) {
    links = linked ? {...links, link} : links.difference({link});
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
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
