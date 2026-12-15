/// /api/stats/traffic：警政署道路交通事故公開資料統計（背景資料，與案件無關）。
class TrafficStats {
  const TrafficStats({
    required this.totalRows,
    required this.earliest,
    required this.latest,
    required this.byYear,
    required this.byCounty,
    required this.byHour,
    required this.topCauses,
    required this.sources,
  });

  final int totalRows;
  final DateTime? earliest;
  final DateTime? latest;
  final List<YearClassStat> byYear;
  final List<CountyStat> byCounty;
  final List<HourStat> byHour;
  final List<CauseStat> topCauses;
  final List<DataSource> sources;

  int get deaths => byYear.fold(0, (s, y) => s + y.deaths);
  int get injuries => byYear.fold(0, (s, y) => s + y.injuries);
  int classCount(String c) => byYear.where((y) => y.accidentClass == c).fold(0, (s, y) => s + y.accidents);

  factory TrafficStats.fromJson(Map<String, dynamic> j) => TrafficStats(
        totalRows: (j['totalRows'] as num).toInt(),
        earliest: j['earliest'] == null ? null : DateTime.parse(j['earliest'] as String),
        latest: j['latest'] == null ? null : DateTime.parse(j['latest'] as String),
        byYear: [for (final e in j['byYear'] as List) YearClassStat.fromJson(e as Map<String, dynamic>)],
        byCounty: [for (final e in j['byCounty'] as List) CountyStat.fromJson(e as Map<String, dynamic>)],
        byHour: [for (final e in j['byHour'] as List) HourStat.fromJson(e as Map<String, dynamic>)],
        topCauses: [for (final e in j['topCauses'] as List) CauseStat.fromJson(e as Map<String, dynamic>)],
        sources: [for (final e in (j['sources'] as List? ?? const [])) DataSource.fromJson(e as Map<String, dynamic>)],
      );
}

class YearClassStat {
  const YearClassStat(this.year, this.accidentClass, this.accidents, this.deaths, this.injuries);
  final int year;
  final String accidentClass;
  final int accidents;
  final int deaths;
  final int injuries;

  factory YearClassStat.fromJson(Map<String, dynamic> j) => YearClassStat((j['year'] as num).toInt(),
      j['accidentClass'] as String, (j['accidents'] as num).toInt(), (j['deaths'] as num).toInt(), (j['injuries'] as num).toInt());
}

class CountyStat {
  const CountyStat(this.county, this.accidents);
  final String county;
  final int accidents;

  factory CountyStat.fromJson(Map<String, dynamic> j) => CountyStat(j['county'] as String, (j['accidents'] as num).toInt());
}

class HourStat {
  const HourStat(this.hour, this.accidents);
  final int hour;
  final int accidents;

  factory HourStat.fromJson(Map<String, dynamic> j) => HourStat((j['hour'] as num).toInt(), (j['accidents'] as num).toInt());
}

class CauseStat {
  const CauseStat(this.cause, this.accidents);
  final String cause;
  final int accidents;

  factory CauseStat.fromJson(Map<String, dynamic> j) => CauseStat(j['cause'] as String, (j['accidents'] as num).toInt());
}

/// 資料來源與顯名聲明（政府資料開放授權條款要求顯示）。
class DataSource {
  const DataSource({required this.datasetName, required this.agency, required this.sourceUrl, required this.licenseName,
      required this.licenseUrl, required this.attribution});
  final String datasetName;
  final String agency;
  final String? sourceUrl;
  final String? licenseName;
  final String? licenseUrl;
  final List<String> attribution;

  factory DataSource.fromJson(Map<String, dynamic> j) => DataSource(
        datasetName: j['datasetName'] as String,
        agency: (j['agency'] as String?) ?? '',
        sourceUrl: j['sourceUrl'] as String?,
        licenseName: j['licenseName'] as String?,
        licenseUrl: j['licenseUrl'] as String?,
        attribution: [for (final a in (j['attribution'] as List? ?? const [])) a as String],
      );
}

/// 千分位：403393 → 403,393。
String groupDigits(int n) {
  final s = n.abs().toString();
  final b = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}
