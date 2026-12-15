import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/endpoints.dart';
import '../../models/stats_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/async_section.dart';
import '../../widgets/paper_card.dart';
import '../shell/home_shell.dart';

/// 交通事故檔案：警政署公開資料統計＋顯名聲明（授權條款要求，不可省略）。
class TrafficStatsScreen extends StatelessWidget {
  const TrafficStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<CaseApi>();
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('交通事故檔案', style: AppFonts.typewriter(const TextStyle(color: AppColors.gold, fontSize: 22))),
          const SizedBox(height: 4),
          Text('真實道路交通事故的公開統計，作為辦案的背景資料。',
              style: AppFonts.serif(const TextStyle(color: AppColors.paperShade, fontSize: 13))),
          const SizedBox(height: 16),
          AsyncSection<TrafficStats>(
            load: api.trafficStats,
            builder: (context, s) => _StatsBody(stats: s),
          ),
        ],
      ),
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({required this.stats});

  final TrafficStats stats;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final tablet = Breakpoints.isTablet(MediaQuery.sizeOf(context).width);
    final counties = _ranked(context, '縣市事故件數（前 10 名）',
        [for (final c in s.byCounty.take(10)) (c.county, c.accidents)], key: const Key('county-chart'));
    final causes = _ranked(context, '主要肇因（前 10 名）', [for (final c in s.topCauses) (c.cause, c.accidents)],
        key: const Key('cause-chart'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PaperCard(
          tape: true,
          child: Wrap(
            spacing: 28,
            runSpacing: 14,
            children: [
              _figure('事故總數', groupDigits(s.totalRows), key: const Key('stat-total')),
              _figure('A1 死亡事故', groupDigits(s.classCount('A1'))),
              _figure('A2 受傷事故', groupDigits(s.classCount('A2'))),
              _figure('死亡人數', groupDigits(s.deaths)),
              _figure('受傷人數', groupDigits(s.injuries)),
            ],
          ),
        ),
        if (s.earliest != null && s.latest != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Text('統計期間：${_date(s.earliest!)} ～ ${_date(s.latest!)}',
                style: AppFonts.serif(const TextStyle(color: AppColors.paperShade, fontSize: 13))),
          ),
        const SizedBox(height: 16),
        PaperCard(child: _HourChart(hours: s.byHour)),
        const SizedBox(height: 16),
        if (tablet)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: counties),
            const SizedBox(width: 16),
            Expanded(child: causes),
          ])
        else ...[
          counties,
          const SizedBox(height: 16),
          causes,
        ],
        const SizedBox(height: 16),
        _Attribution(sources: s.sources),
      ],
    );
  }

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Widget _figure(String label, String value, {Key? key}) => Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted, fontSize: 12))),
          Text(value, style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w700))),
        ],
      );

  /// 橫向長條（單一數列：單色，數值直接標在旁邊，不需圖例）。
  Widget _ranked(BuildContext context, String title, List<(String, int)> rows, {Key? key}) {
    final max = rows.isEmpty ? 1 : rows.map((r) => r.$2).reduce((a, b) => a > b ? a : b);
    return PaperCard(
      key: key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(title),
          const SizedBox(height: 10),
          for (final (label, n) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Tooltip(
                message: '$label：${groupDigits(n)} 件',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(label,
                              style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 13)),
                              overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 8),
                      Text(groupDigits(n), style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 12))),
                    ]),
                    const SizedBox(height: 2),
                    LayoutBuilder(
                      builder: (context, c) => Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: (c.maxWidth * n / max).clamp(2.0, c.maxWidth),
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.red,
                            borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Widget _title(String t) => Text(t, style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 15)));

/// 0–23 時事故件數：直向長條，每 3 小時標一次刻度，點住長條看數字。
class _HourChart extends StatelessWidget {
  const _HourChart({required this.hours});

  final List<HourStat> hours;

  @override
  Widget build(BuildContext context) {
    final byHour = {for (final h in hours) h.hour: h.accidents};
    final max = byHour.values.fold(1, (a, b) => a > b ? a : b);
    final peak = byHour.entries.isEmpty ? null : byHour.entries.reduce((a, b) => a.value >= b.value ? a : b);
    return Column(
      key: const Key('hour-chart'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('一天中各時段的事故件數'),
        if (peak != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text('最多：${peak.key} 時（${groupDigits(peak.value)} 件）',
                style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted, fontSize: 12))),
          ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var h = 0; h < 24; h++)
                Expanded(
                  child: Tooltip(
                    message: '$h 時：${groupDigits(byHour[h] ?? 0)} 件',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1), // 長條間 2px 間隔
                      child: Container(
                        height: 120 * (byHour[h] ?? 0) / max,
                        decoration: const BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.inkMuted),
        const SizedBox(height: 4),
        Row(children: [
          for (var h = 0; h < 24; h++)
            Expanded(
              child: Text(h % 3 == 0 ? '$h' : '',
                  textAlign: TextAlign.center,
                  style: AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted, fontSize: 10))),
            ),
        ]),
      ],
    );
  }
}

/// 顯名聲明：依政府資料開放授權條款，顯示資料時必須標示來源。
class _Attribution extends StatelessWidget {
  const _Attribution({required this.sources});

  final List<DataSource> sources;

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 12, height: 1.5));
    return PaperCard(
      key: const Key('traffic-attribution'),
      color: AppColors.paperShade,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('資料來源與授權', style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 13))),
          const SizedBox(height: 6),
          if (sources.isEmpty)
            Text('資料來源：內政部警政署道路交通事故資料（政府資料開放平臺 data.gov.tw）', style: style)
          else
            for (final src in sources) ...[
              for (final line in src.attribution) SelectableText(line, style: style),
              if (src.sourceUrl != null) SelectableText('資料集網址：${src.sourceUrl}', style: style),
              const SizedBox(height: 6),
            ],
          Text('統計數字由本遊戲依原始資料彙整計算，事故以「件」計（原始資料每列為一位當事人）。', style: style.copyWith(color: AppColors.inkMuted)),
        ],
      ),
    );
  }
}
