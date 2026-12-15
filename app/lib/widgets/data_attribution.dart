import 'package:flutter/material.dart';

import '../models/stats_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';
import 'paper_card.dart';

/// 顯名聲明：依政府資料開放授權條款，顯示資料時必須標示來源。
class DataAttribution extends StatelessWidget {
  const DataAttribution({super.key, required this.sources});

  final List<DataSource> sources;

  @override
  Widget build(BuildContext context) {
    final style = AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 12, height: 1.5));
    return PaperCard(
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
