import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/endpoints.dart';
import '../../models/case_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/async_section.dart';
import '../../widgets/paper_card.dart';
import '../shell/home_shell.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = context.read<CaseApi>();
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('偵探排行榜', style: AppFonts.typewriter(const TextStyle(color: AppColors.gold, fontSize: 22))),
          const SizedBox(height: 16),
          AsyncSection<List<LeaderboardEntry>>(
            load: api.leaderboard,
            builder: (context, rows) => PaperCard(
              child: rows.isEmpty
                  ? Text('尚無破案紀錄，成為第一位上榜的偵探吧！', style: AppFonts.serif(const TextStyle(color: AppColors.ink)))
                  : Column(
                      children: [
                        _row('名次', '偵探', '破案', '總分', header: true),
                        const Divider(color: AppColors.inkMuted),
                        for (final r in rows) _row('#${r.rank}', r.displayName, '${r.casesSolved}', '${r.totalScore}'),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String rank, String name, String solved, String score, {bool header = false}) {
    final style = header
        ? AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted))
        : AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 15));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 56, child: Text(rank, style: header ? style : style.copyWith(color: AppColors.red, fontWeight: FontWeight.w700))),
          Expanded(child: Text(name, style: style, overflow: TextOverflow.ellipsis)),
          SizedBox(width: 56, child: Text(solved, style: style, textAlign: TextAlign.right)),
          SizedBox(width: 72, child: Text(score, style: style, textAlign: TextAlign.right)),
        ],
      ),
    );
  }
}
