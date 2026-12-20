import 'local_store.dart';

/// 記錄玩家是否看過遊戲說明、看過哪些案件的特別規則（只存在這台裝置）。
abstract class GuidePrefs {
  Future<bool> guideSeen();
  Future<void> setGuideSeen(bool seen);
  Future<bool> caseRulesSeen(String caseCode);
  Future<void> markCaseRulesSeen(String caseCode);
}

class DeviceGuidePrefs implements GuidePrefs {
  DeviceGuidePrefs([LocalStore? store]) : _store = store ?? LocalStore.forPlatform();

  static const _guideKey = 'truth_files_guide_seen';
  static const _rulesKey = 'truth_files_case_rules_seen';
  final LocalStore _store;

  @override
  Future<bool> guideSeen() async => await _read(_guideKey) == '1';

  @override
  Future<void> setGuideSeen(bool seen) => _write(_guideKey, seen ? '1' : '0');

  @override
  Future<bool> caseRulesSeen(String caseCode) async =>
      ((await _read(_rulesKey)) ?? '').split(',').contains(caseCode);

  @override
  Future<void> markCaseRulesSeen(String caseCode) async {
    final seen = ((await _read(_rulesKey)) ?? '').split(',').where((s) => s.isNotEmpty).toSet()..add(caseCode);
    await _write(_rulesKey, seen.join(','));
  }

  // 儲存失敗（例如瀏覽器不支援）時當作沒看過，最多就是再顯示一次說明
  Future<String?> _read(String key) async {
    try {
      return await _store.read(key);
    } catch (_) {
      return null;
    }
  }

  Future<void> _write(String key, String value) async {
    try {
      await _store.write(key, value);
    } catch (_) {}
  }
}

class MemoryGuidePrefs implements GuidePrefs {
  MemoryGuidePrefs({bool guideSeen = false}) : _guideSeen = guideSeen;

  bool _guideSeen;
  final _rules = <String>{};

  @override
  Future<bool> guideSeen() async => _guideSeen;

  @override
  Future<void> setGuideSeen(bool seen) async => _guideSeen = seen;

  @override
  Future<bool> caseRulesSeen(String caseCode) async => _rules.contains(caseCode);

  @override
  Future<void> markCaseRulesSeen(String caseCode) async => _rules.add(caseCode);
}
