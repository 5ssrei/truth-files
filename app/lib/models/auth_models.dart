class AuthSession {
  const AuthSession({required this.token, required this.userId, required this.username, required this.displayName, required this.role});

  final String token;
  final int userId;
  final String username;
  final String displayName;
  final String role;

  factory AuthSession.fromJson(Map<String, dynamic> j) => AuthSession(
        token: j['token'] as String,
        userId: (j['userId'] as num).toInt(),
        username: j['username'] as String,
        displayName: j['displayName'] as String,
        role: j['role'] as String,
      );
}

class GameRecord {
  const GameRecord({required this.progressId, required this.caseId, required this.caseTitle, required this.status, required this.score, required this.attempts, required this.hintsUsed});

  final int progressId;
  final int caseId;
  final String caseTitle;
  final String status;
  final int score;
  final int attempts;
  final int hintsUsed;

  factory GameRecord.fromJson(Map<String, dynamic> j) => GameRecord(
        progressId: (j['progressId'] as num).toInt(),
        caseId: (j['caseId'] as num).toInt(),
        caseTitle: j['caseTitle'] as String,
        status: j['status'] as String,
        score: (j['score'] as num).toInt(),
        attempts: (j['attempts'] as num).toInt(),
        hintsUsed: (j['hintsUsed'] as num).toInt(),
      );
}

class Profile {
  const Profile({required this.userId, required this.username, required this.email, required this.displayName, required this.role, required this.records});

  final int userId;
  final String username;
  final String email;
  final String displayName;
  final String role;
  final List<GameRecord> records;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        userId: (j['userId'] as num).toInt(),
        username: j['username'] as String,
        email: j['email'] as String,
        displayName: j['displayName'] as String,
        role: j['role'] as String,
        records: [for (final r in (j['records'] as List? ?? const [])) GameRecord.fromJson(r as Map<String, dynamic>)],
      );
}
