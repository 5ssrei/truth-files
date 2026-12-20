class CaseSummary {
  const CaseSummary({required this.caseId, required this.caseCode, required this.title, required this.summary, this.location, required this.difficulty, required this.maxScore, this.locked = false});

  final int caseId;
  final String caseCode;
  final String title;
  final String summary;
  final String? location;
  final int difficulty;
  final int maxScore;

  /// 封存檔案：只能看到列表上的公開摘要，不能開啟或遊玩。
  final bool locked;

  factory CaseSummary.fromJson(Map<String, dynamic> j) => CaseSummary(
        caseId: (j['caseId'] as num).toInt(),
        caseCode: j['caseCode'] as String,
        title: j['title'] as String,
        summary: j['summary'] as String,
        location: j['location'] as String?,
        difficulty: (j['difficulty'] as num).toInt(),
        maxScore: (j['maxScore'] as num?)?.toInt() ?? 0, // 封存檔案不提供滿分
        locked: j['status'] == 'LOCKED',
      );
}

class CaseDetail extends CaseSummary {
  const CaseDetail({required super.caseId, required super.caseCode, required super.title, required super.summary, super.location, required super.difficulty, required super.maxScore, required this.background, this.dataChecks = 0});

  final String background;

  /// 警政資料庫查證任務數；大於 0 時全部完成才能指認。
  final int dataChecks;

  factory CaseDetail.fromJson(Map<String, dynamic> j) {
    final s = CaseSummary.fromJson(j);
    return CaseDetail(
      caseId: s.caseId,
      caseCode: s.caseCode,
      title: s.title,
      summary: s.summary,
      location: s.location,
      difficulty: s.difficulty,
      maxScore: s.maxScore,
      background: j['background'] as String,
      dataChecks: (j['dataChecks'] as num?)?.toInt() ?? 0,
    );
  }
}

class Suspect {
  const Suspect({required this.caseSuspectId, required this.name, this.age, this.occupation, this.personality, this.publicProfile, this.avatarUrl, this.relationToVictim, this.publicAlibi});

  final int caseSuspectId;
  final String name;
  final int? age;
  final String? occupation;
  final String? personality;
  final String? publicProfile;

  /// 圖檔路徑（相對於 assets/），例如 characters/c001_s01.webp；null 時顯示佔位圖。
  final String? avatarUrl;
  final String? relationToVictim;
  final String? publicAlibi;

  /// 轉成 Flutter asset 路徑；不是本機素材（例如 http 網址）時回傳 null。
  String? get assetPath {
    final a = avatarUrl;
    if (a == null || a.isEmpty || a.startsWith('http')) return null;
    return a.startsWith('assets/') ? a : 'assets/$a';
  }

  factory Suspect.fromJson(Map<String, dynamic> j) => Suspect(
        caseSuspectId: (j['caseSuspectId'] as num).toInt(),
        name: j['name'] as String,
        age: (j['age'] as num?)?.toInt(),
        occupation: j['occupation'] as String?,
        personality: j['personality'] as String?,
        publicProfile: j['publicProfile'] as String?,
        avatarUrl: j['avatarUrl'] as String?,
        relationToVictim: j['relationToVictim'] as String?,
        publicAlibi: j['publicAlibi'] as String?,
      );
}

class LeaderboardEntry {
  const LeaderboardEntry({required this.rank, required this.displayName, required this.totalScore, required this.casesSolved, required this.totalHints});

  final int rank;
  final String displayName;
  final int totalScore;
  final int casesSolved;
  final int totalHints;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
        rank: (j['rank'] as num).toInt(),
        displayName: j['displayName'] as String,
        totalScore: (j['totalScore'] as num).toInt(),
        casesSolved: (j['casesSolved'] as num).toInt(),
        totalHints: (j['totalHints'] as num).toInt(),
      );
}
