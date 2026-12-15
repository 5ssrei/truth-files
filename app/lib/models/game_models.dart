class Progress {
  const Progress({required this.progressId, required this.caseId, required this.status, required this.score, required this.hintsUsed, required this.attempts, required this.attemptsLeft});

  final int progressId;
  final int caseId;

  /// IN_PROGRESS／SOLVED／FAILED
  final String status;
  final int score;
  final int hintsUsed;
  final int attempts;
  final int attemptsLeft;

  bool get inProgress => status == 'IN_PROGRESS';
  bool get solved => status == 'SOLVED';

  Progress copyWith({int? hintsUsed}) => Progress(
        progressId: progressId,
        caseId: caseId,
        status: status,
        score: score,
        hintsUsed: hintsUsed ?? this.hintsUsed,
        attempts: attempts,
        attemptsLeft: attemptsLeft,
      );

  factory Progress.fromJson(Map<String, dynamic> j) => Progress(
        progressId: (j['progressId'] as num).toInt(),
        caseId: (j['caseId'] as num).toInt(),
        status: j['status'] as String,
        score: (j['score'] as num).toInt(),
        hintsUsed: (j['hintsUsed'] as num).toInt(),
        attempts: (j['attempts'] as num).toInt(),
        attemptsLeft: (j['attemptsLeft'] as num).toInt(),
      );
}

class LocationInfo {
  const LocationInfo({required this.location, required this.evidenceCount});

  final String location;
  final int evidenceCount;

  factory LocationInfo.fromJson(Map<String, dynamic> j) =>
      LocationInfo(location: j['location'] as String, evidenceCount: (j['evidenceCount'] as num).toInt());
}

class EvidenceItem {
  const EvidenceItem({required this.caseEvidenceId, required this.name, required this.category, required this.description, this.imageUrl, required this.foundLocation});

  final int caseEvidenceId;
  final String name;
  final String category;
  final String description;
  final String? imageUrl;
  final String foundLocation;

  static const categoryText = {
    'PHYSICAL': '物證',
    'DOCUMENT': '文件',
    'DIGITAL': '數位',
    'TESTIMONY': '證詞',
    'FORENSIC': '鑑識',
  };

  String get categoryLabel => categoryText[category] ?? category;

  factory EvidenceItem.fromJson(Map<String, dynamic> j) => EvidenceItem(
        caseEvidenceId: (j['caseEvidenceId'] as num).toInt(),
        name: j['name'] as String,
        category: j['category'] as String,
        description: j['description'] as String,
        imageUrl: j['imageUrl'] as String?,
        foundLocation: j['foundLocation'] as String,
      );
}

class Hint {
  const Hint({required this.content, required this.hintLevel});

  final String content;
  final int hintLevel;

  factory Hint.fromJson(Map<String, dynamic> j) =>
      Hint(content: j['content'] as String, hintLevel: (j['hintLevel'] as num).toInt());
}

class SolutionReveal {
  const SolutionReveal({required this.murdererCaseSuspectId, this.murdererName, required this.motive, required this.method, required this.explanation});

  final int murdererCaseSuspectId;
  final String? murdererName;
  final String motive;
  final String method;
  final String explanation;

  factory SolutionReveal.fromJson(Map<String, dynamic> j) => SolutionReveal(
        murdererCaseSuspectId: (j['murdererCaseSuspectId'] as num).toInt(),
        murdererName: j['murdererName'] as String?,
        motive: j['motive'] as String,
        method: j['method'] as String,
        explanation: j['explanation'] as String,
      );
}

class AccusationResult {
  const AccusationResult({required this.correct, required this.scoreAwarded, required this.status, required this.attempts, required this.attemptsLeft, this.solution});

  final bool correct;
  final int scoreAwarded;
  final String status;
  final int attempts;
  final int attemptsLeft;
  final SolutionReveal? solution;

  bool get finished => status != 'IN_PROGRESS';

  factory AccusationResult.fromJson(Map<String, dynamic> j) => AccusationResult(
        correct: j['correct'] as bool,
        scoreAwarded: (j['scoreAwarded'] as num).toInt(),
        status: j['status'] as String,
        attempts: (j['attempts'] as num).toInt(),
        attemptsLeft: (j['attemptsLeft'] as num).toInt(),
        solution: j['solution'] == null ? null : SolutionReveal.fromJson(j['solution'] as Map<String, dynamic>),
      );
}

class CaseRankEntry {
  const CaseRankEntry({required this.rank, required this.displayName, required this.score, required this.hintsUsed});

  final int rank;
  final String displayName;
  final int score;
  final int hintsUsed;

  factory CaseRankEntry.fromJson(Map<String, dynamic> j) => CaseRankEntry(
        rank: (j['rank'] as num).toInt(),
        displayName: j['displayName'] as String,
        score: (j['score'] as num).toInt(),
        hintsUsed: (j['hintsUsed'] as num).toInt(),
      );
}

/// 線索牆上玩家自己拉的紅線：證據 ↔ 嫌疑犯。
typedef BoardLink = ({int evidenceId, int suspectId});


/// 審問對話中的一句話（PLAYER＝偵探、SUSPECT＝嫌疑犯）。
class DialogueLine {
  const DialogueLine({required this.id, required this.sender, required this.content});

  final int id;
  final String sender;
  final String content;

  bool get isPlayer => sender == 'PLAYER';

  factory DialogueLine.fromJson(Map<String, dynamic> j) => DialogueLine(
        id: (j['messageId'] as num).toInt(),
        sender: j['sender'] as String,
        content: j['content'] as String,
      );
}

class DialogueHistory {
  const DialogueHistory({required this.messages, required this.questionsLeft});

  final List<DialogueLine> messages;
  final int questionsLeft;

  factory DialogueHistory.fromJson(Map<String, dynamic> j) => DialogueHistory(
        messages: [for (final m in j['messages'] as List) DialogueLine.fromJson(m as Map<String, dynamic>)],
        questionsLeft: (j['questionsLeft'] as num).toInt(),
      );
}

class DialogueTurn {
  const DialogueTurn({required this.question, required this.reply, required this.questionsLeft});

  final DialogueLine question;
  final DialogueLine reply;
  final int questionsLeft;

  factory DialogueTurn.fromJson(Map<String, dynamic> j) => DialogueTurn(
        question: DialogueLine.fromJson(j['question'] as Map<String, dynamic>),
        reply: DialogueLine.fromJson(j['reply'] as Map<String, dynamic>),
        questionsLeft: (j['questionsLeft'] as num).toInt(),
      );
}

class AnalysisResult {
  const AnalysisResult({required this.analysis, required this.analysesLeft});

  final String analysis;
  final int analysesLeft;

  factory AnalysisResult.fromJson(Map<String, dynamic> j) => AnalysisResult(
        analysis: j['analysis'] as String,
        analysesLeft: (j['analysesLeft'] as num).toInt(),
      );
}
