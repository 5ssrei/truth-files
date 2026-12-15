/// 案件素材對照（圖檔規格見 docs/ASSETS.md）。
/// 檔案不存在時，畫面會自動顯示佔位圖。
class CaseAssets {
  /// 「TF-001」→「c001」
  static String prefix(String caseCode) {
    final digits = caseCode.replaceAll(RegExp(r'[^0-9]'), '');
    return 'c${digits.padLeft(3, '0')}';
  }

  static String victim(String caseCode) => 'assets/characters/${prefix(caseCode)}_victim.webp';

  /// 調查地點 → 場景圖。新案件請在這裡加入對照。
  static const _scenes = <String, Map<String, String>>{
    'TF-001': {
      '事故現場（路口）': 'scene',
      '振宇貨運倉庫': 'warehouse',
      '公司辦公室': 'office',
      '林家': 'home',
    },
    'TF-002': {
      '資料室（現場）': 'archive',
      '研究中心大門': 'gate',
      '評審辦公室': 'office',
      '許文心住處': 'home',
    },
  };

  static String? scene(String caseCode, String location) {
    final key = _scenes[caseCode]?[location];
    return key == null ? null : 'assets/scenes/${prefix(caseCode)}_$key.webp';
  }
}
