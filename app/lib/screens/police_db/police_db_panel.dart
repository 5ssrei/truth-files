import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/endpoints.dart';
import '../../models/police_db_models.dart';
import '../../models/stats_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/async_section.dart';
import '../../widgets/buttons.dart';
import '../../widgets/data_attribution.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/paper_card.dart';

/// 警政資料庫查詢面板：選條件 → 查詢 → 只顯示統計數字。底部固定顯示資料來源與授權聲明。
/// progressId 有值時（在案件中查詢），後端會把查詢記入調查紀錄。
class PoliceDbPanel extends StatelessWidget {
  const PoliceDbPanel({super.key, this.progressId});

  final int? progressId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<PoliceDbApi>();
    return AsyncSection<PoliceDbOptions>(
      load: api.options,
      builder: (context, options) => _QueryForm(options: options, progressId: progressId),
    );
  }
}

class _QueryForm extends StatefulWidget {
  const _QueryForm({required this.options, this.progressId});

  final PoliceDbOptions options;
  final int? progressId;

  @override
  State<_QueryForm> createState() => _QueryFormState();
}

class _QueryFormState extends State<_QueryForm> {
  int? _year;
  String? _class;
  String? _county;
  int? _month;
  int? _hourFrom;
  int? _hourTo;
  String? _weather;
  String? _road;
  String? _type;
  String? _cause;
  String? _groupBy;

  bool _loading = false;
  String? _error;
  PoliceDbResult? _result;

  @override
  void initState() {
    super.initState();
    if (widget.options.years.isNotEmpty) _year = widget.options.years.last;
  }

  PoliceDbFilter get _filter => PoliceDbFilter(
        year: _year,
        accidentClass: _class,
        county: _county,
        month: _month,
        hourFrom: _hourFrom ?? (_hourTo == null ? null : 0),
        hourTo: _hourTo ?? (_hourFrom == null ? null : 23),
        weather: _weather,
        roadType: _road,
        accidentType: _type,
        primaryCause: _cause,
      );

  Future<void> _query() async {
    if (_hourFrom != null && _hourTo != null && _hourFrom! > _hourTo!) {
      setState(() => _error = '起始時段不可大於結束時段');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await context.read<PoliceDbApi>().query(_filter, groupBy: _groupBy, progressId: widget.progressId);
      if (mounted) setState(() => _result = r);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _clear() => setState(() {
        _year = widget.options.years.isEmpty ? null : widget.options.years.last;
        _class = _county = _weather = _road = _type = _cause = _groupBy = null;
        _month = _hourFrom = _hourTo = null;
        _result = null;
        _error = null;
      });

  @override
  Widget build(BuildContext context) {
    final o = widget.options;
    final hours = List<int>.generate(24, (i) => i);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PaperCard(
          key: const Key('police-db-form'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('查詢條件', style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 15))),
              const SizedBox(height: 4),
              Text('不選＝不限。只會得到統計數字，不會顯示任何一件事故的地點。',
                  style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted, fontSize: 12))),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _drop<int>('年度', 'pdb-year', _year, o.years, (v) => '$v 年', (v) => setState(() => _year = v)),
                  _drop<String>('事故類別', 'pdb-class', _class, o.accidentClasses, _classLabel, (v) => setState(() => _class = v)),
                  _drop<String>('縣市', 'pdb-county', _county, o.counties, (v) => v, (v) => setState(() => _county = v),
                      anyLabel: '全國'),
                  _drop<int>('月份', 'pdb-month', _month, List.generate(12, (i) => i + 1), (v) => '$v 月',
                      (v) => setState(() => _month = v)),
                  _drop<int>('時段（起）', 'pdb-hour-from', _hourFrom, hours, (v) => '$v 時', (v) => setState(() => _hourFrom = v)),
                  _drop<int>('時段（迄）', 'pdb-hour-to', _hourTo, hours, (v) => '$v 時', (v) => setState(() => _hourTo = v)),
                  _drop<String>('天候', 'pdb-weather', _weather, o.weathers, (v) => v, (v) => setState(() => _weather = v)),
                  _drop<String>('道路類別', 'pdb-road', _road, o.roadTypes, (v) => v, (v) => setState(() => _road = v)),
                  _drop<String>('事故類型', 'pdb-type', _type, o.accidentTypes, (v) => v, (v) => setState(() => _type = v),
                      width: 260),
                  _drop<String>('主要肇因', 'pdb-cause', _cause, o.primaryCauses, (v) => v, (v) => setState(() => _cause = v),
                      width: 320),
                  _drop<String>('分組方式', 'pdb-group', _groupBy, [for (final g in o.groupBys) g.value],
                      (v) => o.groupBys.firstWhere((g) => g.value == v).label, (v) => setState(() => _groupBy = v),
                      anyLabel: '不分組'),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(spacing: 12, runSpacing: 8, children: [
                RedButton(
                    key: const Key('police-db-query'),
                    label: '查詢',
                    icon: Icons.manage_search,
                    loading: _loading,
                    onPressed: _loading ? null : _query),
                FileOutlineButton(label: '清除條件', onPaper: true, onPressed: _loading ? null : _clear),
              ]),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_error!, key: const Key('police-db-error'),
                      style: AppFonts.serif(const TextStyle(color: AppColors.red, fontSize: 13))),
                ),
            ],
          ),
        ),
        if (_result != null) ...[
          const SizedBox(height: 12),
          _ResultCard(result: _result!),
        ],
        const SizedBox(height: 12),
        DataAttribution(key: const Key('police-db-attribution'), sources: _result?.sources ?? o.sources),
      ],
    );
  }

  static String _classLabel(String c) => switch (c) {
        'A1' => 'A1（24 小時內死亡）',
        'A2' => 'A2（受傷或超過 24 小時死亡）',
        _ => c,
      };

  Widget _drop<T>(String label, String key, T? value, List<T> items, String Function(T) text, ValueChanged<T?> onChanged,
      {String anyLabel = '不限', double width = 170}) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T?>(
        key: Key(key),
        initialValue: value,
        isExpanded: true,
        menuMaxHeight: 360,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          filled: true,
          fillColor: AppColors.photoFrame,
          border: const OutlineInputBorder(),
        ),
        style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 14)),
        dropdownColor: AppColors.photoFrame,
        items: [
          DropdownMenuItem<T?>(value: null, child: Text(anyLabel)),
          for (final v in items) DropdownMenuItem<T?>(value: v, child: Text(text(v), overflow: TextOverflow.ellipsis)),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

/// 查詢結果：總件數（少於門檻時只說「少於 N 件」）＋分組長條（單色，數字直接標示）。
class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result});

  final PoliceDbResult result;

  @override
  Widget build(BuildContext context) {
    final r = result;
    final ink = AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 13));
    final shown = r.groups.where((g) => !g.suppressed && g.accidents != null).map((g) => g.accidents!);
    final max = shown.isEmpty ? 1 : shown.reduce((a, b) => a > b ? a : b);
    return PaperCard(
      key: const Key('police-db-result'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('查詢結果', style: AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted, fontSize: 12))),
          Text(r.description, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 14))),
          const SizedBox(height: 8),
          Text(
            r.suppressed ? '少於 ${r.minCell} 件' : '${groupDigits(r.accidents ?? 0)} 件',
            key: const Key('police-db-total'),
            style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 28, fontWeight: FontWeight.w700)),
          ),
          if (r.suppressed)
            Text('為避免指向單一真實事故，少於 ${r.minCell} 件只顯示範圍。', style: ink.copyWith(color: AppColors.inkMuted, fontSize: 12))
          else
            Wrap(spacing: 18, children: [
              Text('死亡 ${groupDigits(r.deaths ?? 0)} 人', style: ink),
              Text('受傷 ${groupDigits(r.injuries ?? 0)} 人', style: ink),
              if (r.sharePercent != null)
                Text('${r.shareBase} ${r.sharePercent!.toStringAsFixed(1)}%', key: const Key('police-db-share'), style: ink),
            ]),
          if (r.groupByLabel != null && r.groups.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text('依${r.groupByLabel}分組${r.groupsTruncated ? '（前 ${r.groups.length} 組，共 ${r.totalGroups} 組）' : ''}',
                style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 14))),
            const SizedBox(height: 6),
            for (final g in r.groups)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Tooltip(
                  message: g.suppressed ? '${g.label}：少於 ${r.minCell} 件' : '${g.label}：${groupDigits(g.accidents!)} 件',
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(child: Text(g.label, style: ink, overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 8),
                      Text(
                        g.suppressed
                            ? '少於 ${r.minCell} 件'
                            : '${groupDigits(g.accidents!)}${g.sharePercent == null ? '' : '（${g.sharePercent!.toStringAsFixed(1)}%）'}',
                        style: AppFonts.typewriter(TextStyle(
                            color: g.suppressed ? AppColors.inkMuted : AppColors.ink, fontSize: 12)),
                      ),
                    ]),
                    const SizedBox(height: 2),
                    LayoutBuilder(
                      builder: (context, c) => Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: g.suppressed ? 2 : (c.maxWidth * g.accidents! / max).clamp(2.0, c.maxWidth),
                          height: 8,
                          decoration: BoxDecoration(
                            color: g.suppressed ? AppColors.placeholder : AppColors.red,
                            borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                          ),
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// 自由查詢用的獨立頁面（從「交通檔案」進入，不在案件中）。
class PoliceDbScreen extends StatelessWidget {
  const PoliceDbScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('警政資料庫')),
      body: DeskBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: const PoliceDbPanel(),
            ),
          ),
        ),
      ),
    );
  }
}
