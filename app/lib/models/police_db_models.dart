import 'game_models.dart';
import 'stats_models.dart';

/// 警政資料庫的篩選條件（null＝不限）。
class PoliceDbFilter {
  const PoliceDbFilter({this.year, this.accidentClass, this.county, this.month, this.hourFrom, this.hourTo,
      this.weather, this.roadType, this.accidentType, this.primaryCause});

  final int? year;
  final String? accidentClass;
  final String? county;
  final int? month;
  final int? hourFrom;
  final int? hourTo;
  final String? weather;
  final String? roadType;
  final String? accidentType;
  final String? primaryCause;

  Map<String, dynamic> toJson() => {
        'year': ?year,
        'accidentClass': ?accidentClass,
        'county': ?county,
        'month': ?month,
        'hourFrom': ?hourFrom,
        'hourTo': ?hourTo,
        'weather': ?weather,
        'roadType': ?roadType,
        'accidentType': ?accidentType,
        'primaryCause': ?primaryCause,
      };
}

class GroupByOption {
  const GroupByOption(this.value, this.label);
  final String value;
  final String label;
}

class PoliceDbOptions {
  const PoliceDbOptions({required this.years, required this.accidentClasses, required this.counties,
      required this.weathers, required this.roadTypes, required this.accidentTypes, required this.primaryCauses,
      required this.groupBys, required this.minCell, required this.sources});

  final List<int> years;
  final List<String> accidentClasses;
  final List<String> counties;
  final List<String> weathers;
  final List<String> roadTypes;
  final List<String> accidentTypes;
  final List<String> primaryCauses;
  final List<GroupByOption> groupBys;
  final int minCell;
  final List<DataSource> sources;

  static List<String> _strings(Object? l) => [for (final s in (l as List? ?? const [])) s as String];

  factory PoliceDbOptions.fromJson(Map<String, dynamic> j) => PoliceDbOptions(
        years: [for (final y in j['years'] as List) (y as num).toInt()],
        accidentClasses: _strings(j['accidentClasses']),
        counties: _strings(j['counties']),
        weathers: _strings(j['weathers']),
        roadTypes: _strings(j['roadTypes']),
        accidentTypes: _strings(j['accidentTypes']),
        primaryCauses: _strings(j['primaryCauses']),
        groupBys: [
          for (final g in j['groupBys'] as List)
            GroupByOption((g as Map<String, dynamic>)['value'] as String, g['label'] as String),
        ],
        minCell: (j['minCell'] as num).toInt(),
        sources: [for (final s in (j['sources'] as List? ?? const [])) DataSource.fromJson(s as Map<String, dynamic>)],
      );
}

/// 一組統計；suppressed＝件數少於門檻，只顯示「少於 N 件」。
class PoliceDbGroup {
  const PoliceDbGroup({required this.label, this.accidents, this.deaths, this.injuries, required this.suppressed, this.sharePercent});
  final String label;
  final int? accidents;
  final int? deaths;
  final int? injuries;
  final bool suppressed;
  final double? sharePercent;

  factory PoliceDbGroup.fromJson(Map<String, dynamic> j) => PoliceDbGroup(
        label: j['label'] as String,
        accidents: (j['accidents'] as num?)?.toInt(),
        deaths: (j['deaths'] as num?)?.toInt(),
        injuries: (j['injuries'] as num?)?.toInt(),
        suppressed: j['suppressed'] as bool? ?? false,
        sharePercent: (j['sharePercent'] as num?)?.toDouble(),
      );
}

class PoliceDbResult {
  const PoliceDbResult({required this.description, this.accidents, this.deaths, this.injuries, required this.suppressed,
      this.sharePercent, required this.shareBase, this.groupByLabel, required this.groups, required this.totalGroups,
      required this.groupsTruncated, required this.minCell, required this.sources});

  final String description;
  final int? accidents;
  final int? deaths;
  final int? injuries;
  final bool suppressed;
  final double? sharePercent;
  final String shareBase;
  final String? groupByLabel;
  final List<PoliceDbGroup> groups;
  final int totalGroups;
  final bool groupsTruncated;
  final int minCell;
  final List<DataSource> sources;

  factory PoliceDbResult.fromJson(Map<String, dynamic> j) => PoliceDbResult(
        description: j['description'] as String,
        accidents: (j['accidents'] as num?)?.toInt(),
        deaths: (j['deaths'] as num?)?.toInt(),
        injuries: (j['injuries'] as num?)?.toInt(),
        suppressed: j['suppressed'] as bool? ?? false,
        sharePercent: (j['sharePercent'] as num?)?.toDouble(),
        shareBase: (j['shareBase'] as String?) ?? '',
        groupByLabel: j['groupByLabel'] as String?,
        groups: [for (final g in (j['groups'] as List? ?? const [])) PoliceDbGroup.fromJson(g as Map<String, dynamic>)],
        totalGroups: (j['totalGroups'] as num?)?.toInt() ?? 0,
        groupsTruncated: j['groupsTruncated'] as bool? ?? false,
        minCell: (j['minCell'] as num?)?.toInt() ?? 3,
        sources: [for (final s in (j['sources'] as List? ?? const [])) DataSource.fromJson(s as Map<String, dynamic>)],
      );
}

/// 查證任務（不含標準答案）。
class DataCheck {
  const DataCheck({required this.checkId, required this.order, required this.title, required this.question,
      required this.answerType, required this.completed, required this.attempts, this.solvedAnswer, this.choices});

  final int checkId;
  final int order;
  final String title;
  final String question;
  final String answerType; // INTEGER／PERCENT／CATEGORY
  final bool completed;
  final int attempts;
  final String? solvedAnswer;
  final List<String>? choices;

  factory DataCheck.fromJson(Map<String, dynamic> j) => DataCheck(
        checkId: (j['checkId'] as num).toInt(),
        order: (j['order'] as num).toInt(),
        title: j['title'] as String,
        question: j['question'] as String,
        answerType: j['answerType'] as String,
        completed: j['completed'] as bool? ?? false,
        attempts: (j['attempts'] as num?)?.toInt() ?? 0,
        solvedAnswer: j['solvedAnswer'] as String?,
        choices: j['choices'] == null ? null : [for (final c in j['choices'] as List) c as String],
      );
}

class DataChecks {
  const DataChecks({required this.checks, required this.completed, required this.total, required this.sources});
  final List<DataCheck> checks;
  final int completed;
  final int total;
  final List<DataSource> sources;

  bool get allDone => total > 0 && completed >= total;

  factory DataChecks.fromJson(Map<String, dynamic> j) => DataChecks(
        checks: [for (final c in j['checks'] as List) DataCheck.fromJson(c as Map<String, dynamic>)],
        completed: (j['completed'] as num).toInt(),
        total: (j['total'] as num).toInt(),
        sources: [for (final s in (j['sources'] as List? ?? const [])) DataSource.fromJson(s as Map<String, dynamic>)],
      );
}

class DataCheckResult {
  const DataCheckResult({required this.correct, required this.alreadySolved, required this.attempts, this.solvedAnswer,
      this.unlockedEvidence, required this.completed, required this.total, required this.message});
  final bool correct;
  final bool alreadySolved;
  final int attempts;
  final String? solvedAnswer;
  final EvidenceItem? unlockedEvidence;
  final int completed;
  final int total;
  final String message;

  factory DataCheckResult.fromJson(Map<String, dynamic> j) => DataCheckResult(
        correct: j['correct'] as bool,
        alreadySolved: j['alreadySolved'] as bool? ?? false,
        attempts: (j['attempts'] as num).toInt(),
        solvedAnswer: j['solvedAnswer'] as String?,
        unlockedEvidence: j['unlockedEvidence'] == null
            ? null
            : EvidenceItem.fromJson(j['unlockedEvidence'] as Map<String, dynamic>),
        completed: (j['completed'] as num).toInt(),
        total: (j['total'] as num).toInt(),
        message: (j['message'] as String?) ?? '',
      );
}
