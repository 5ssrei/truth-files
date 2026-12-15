import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/endpoints.dart';
import '../../models/case_models.dart';
import '../../state/auth_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/async_section.dart';
import '../../widgets/buttons.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/sticky_note.dart';
import '../cases/cases_screen.dart';
import '../guide/game_guide.dart';
import '../shell/home_shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenCases, required this.onOpenJournal});

  final VoidCallback onOpenCases;
  final VoidCallback onOpenJournal;

  @override
  Widget build(BuildContext context) {
    final name = context.select<AuthController, String?>((a) => a.profile?.displayName) ?? '偵探';
    final caseApi = context.read<CaseApi>();
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PaperCard(
            tape: true,
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
                  child: const Icon(Icons.policy_outlined, color: AppColors.gold, size: 36),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('WELCOME BACK, DETECTIVE',
                          style: AppFonts.typewriter(
                              const TextStyle(color: AppColors.red, fontSize: 12, letterSpacing: 2))),
                      const SizedBox(height: 4),
                      Text('歡迎回來，$name',
                          style: AppFonts.serif(const TextStyle(
                              color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w700))),
                      const SizedBox(height: 4),
                      Text('新的案件檔案已送達你的桌上。',
                          style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted))),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          RedButton(label: '開啟案件檔案', icon: Icons.folder_open, onPressed: onOpenCases),
                          GoldButton(label: '偵探日誌', icon: Icons.menu_book_outlined, onPressed: onOpenJournal),
                          FileOutlineButton(
                            key: const Key('guide-button'),
                            label: '遊戲說明',
                            icon: Icons.help_outline,
                            onPressed: () => Navigator.of(context)
                                .push(MaterialPageRoute<void>(builder: (_) => const GameGuideScreen())),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          LayoutBuilder(builder: (context, c) {
            const notes = [
              StickyNote(text: '現場調查\n搜索地點，收集證據。', rotation: -0.03),
              StickyNote.pink(text: 'AI 審問\n與嫌疑犯對話，找出破綻。', rotation: 0.02),
              StickyNote(text: '線索牆\n用紅線串起真相。', rotation: -0.01),
            ];
            final narrow = c.maxWidth < 560;
            if (narrow) {
              return Column(children: [
                for (final n in notes) Padding(padding: const EdgeInsets.only(bottom: 12), child: SizedBox(width: double.infinity, child: n)),
              ]);
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final n in notes) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: n)),
              ],
            );
          }),
          const SizedBox(height: 24),
          Text('案件資料夾', style: AppFonts.typewriter(const TextStyle(color: AppColors.gold, fontSize: 18))),
          const SizedBox(height: 12),
          AsyncSection<List<CaseSummary>>(
            load: caseApi.list,
            builder: (context, cases) => CaseGrid(cases: cases),
          ),
        ],
      ),
    );
  }
}
