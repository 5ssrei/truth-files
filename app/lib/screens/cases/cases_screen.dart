import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/endpoints.dart';
import '../../models/case_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/async_section.dart';
import '../../widgets/buttons.dart';
import '../../widgets/case_folder_tile.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/sticky_note.dart';
import '../shell/home_shell.dart';
import 'case_file_screen.dart';

class CasesScreen extends StatelessWidget {
  const CasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final caseApi = context.read<CaseApi>();
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('案件檔案室', style: AppFonts.typewriter(const TextStyle(color: AppColors.gold, fontSize: 22))),
          const SizedBox(height: 16),
          AsyncSection<List<CaseSummary>>(load: caseApi.list, builder: (context, cases) => CaseGrid(cases: cases)),
        ],
      ),
    );
  }
}

/// 封存檔案：只顯示「此檔案尚未解密」，不呼叫任何案件 API。
Future<void> showLockedCase(BuildContext context, CaseSummary cs) => showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        key: const Key('locked-case-dialog'),
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: SingleChildScrollView(
            child: PaperCard(
              tape: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_outline, color: AppColors.red, size: 36),
                  const SizedBox(height: 8),
                  Text(cs.caseCode, style: AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted, fontSize: 13))),
                  const SizedBox(height: 8),
                  Text('此檔案尚未解密',
                      style: AppFonts.serif(
                          const TextStyle(color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w700))),
                  const SizedBox(height: 16),
                  FileOutlineButton(label: '關閉', onPaper: true, onPressed: () => Navigator.of(ctx).pop()),
                ],
              ),
            ),
          ),
        ),
      ),
    );

/// 案件資料夾格線：手機 1 欄、寬螢幕 2～3 欄。
class CaseGrid extends StatelessWidget {
  const CaseGrid({super.key, required this.cases});

  final List<CaseSummary> cases;

  @override
  Widget build(BuildContext context) {
    if (cases.isEmpty) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: StickyNote(text: '目前沒有已發布的案件。\n案件資料將於 Phase 5 加入。', width: 280),
      );
    }
    return LayoutBuilder(builder: (context, c) {
      final columns = c.maxWidth >= 900 ? 3 : (c.maxWidth >= 560 ? 2 : 1);
      const gap = 16.0;
      final width = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap + 4,
        children: [
          for (final cs in cases)
            SizedBox(
              width: width,
              child: CaseFolderTile(
                key: Key('case-${cs.caseCode}'),
                caseSummary: cs,
                statusLabel: cs.locked ? '尚未解密' : '未結案',
                onTap: cs.locked
                    ? () => showLockedCase(context, cs)
                    : () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => CaseFileScreen(caseId: cs.caseId)),
                        ),
              ),
            ),
        ],
      );
    });
  }
}
