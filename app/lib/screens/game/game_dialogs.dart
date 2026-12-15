import 'package:flutter/material.dart';

import '../../models/game_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/buttons.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/sticky_note.dart';

Future<void> _paperDialog(BuildContext context, {required Widget child}) => showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(child: PaperCard(tape: true, child: child)),
        ),
      ),
    );

Widget _close(BuildContext context, [String label = '關閉']) => Align(
      alignment: Alignment.centerRight,
      child: FileOutlineButton(label: label, onPaper: true, onPressed: () => Navigator.of(context).pop()),
    );

/// 證據詳情。
Future<void> showEvidenceDetail(BuildContext context, EvidenceItem e) => _paperDialog(
      context,
      child: Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${e.categoryLabel} · ${e.foundLocation}',
                style: AppFonts.typewriter(const TextStyle(color: AppColors.red, fontSize: 12))),
            const SizedBox(height: 4),
            Text(e.name, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w700))),
            const Divider(color: AppColors.paperShade, height: 24),
            Text(e.description, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 15, height: 1.7))),
            const SizedBox(height: 16),
            _close(ctx),
          ],
        ),
      ),
    );

/// 搜查結果：列出新發現的證據。
Future<void> showFoundEvidence(BuildContext context, String location, List<EvidenceItem> found) => _paperDialog(
      context,
      child: Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(location, style: AppFonts.typewriter(const TextStyle(color: AppColors.red, letterSpacing: 1))),
            const SizedBox(height: 4),
            Text(found.isEmpty ? '這裡已經沒有新的發現。' : '發現 ${found.length} 件新證據！',
                style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w700))),
            const SizedBox(height: 12),
            for (var i = 0; i < found.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StickyNote(
                  color: i.isEven ? AppColors.stickyYellow : AppColors.stickyPink,
                  rotation: i.isEven ? -0.01 : 0.01,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${found[i].categoryLabel}｜${found[i].name}',
                          style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700))),
                      const SizedBox(height: 4),
                      Text(found[i].description, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 13, height: 1.5))),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 6),
            _close(ctx, '收進證據背包'),
          ],
        ),
      ),
    );

/// 使用提示前確認扣分；回傳 true 表示確定。
Future<bool> confirmHint(BuildContext context, List<Hint> used) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: PaperCard(
            tape: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('偵探提示', style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 20, fontWeight: FontWeight.w700))),
                const SizedBox(height: 6),
                Text('每使用一次提示，破案分數扣 50 分。收集更多證據可以解鎖更明確的提示。',
                    style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted, height: 1.5))),
                if (used.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text('已取得的提示', style: AppFonts.typewriter(const TextStyle(color: AppColors.red, fontSize: 12))),
                  const SizedBox(height: 6),
                  for (final h in used)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('• ${h.content}', style: AppFonts.serif(const TextStyle(color: AppColors.ink, height: 1.5))),
                    ),
                ],
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    FileOutlineButton(label: '先不用', onPaper: true, onPressed: () => Navigator.of(ctx).pop(false)),
                    RedButton(key: const Key('hint-confirm'), label: '使用提示（−50）', icon: Icons.lightbulb_outline, onPressed: () => Navigator.of(ctx).pop(true)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  return ok ?? false;
}

Future<void> showHint(BuildContext context, Hint hint) => _paperDialog(
      context,
      child: Builder(
        builder: (ctx) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('HINT  LEVEL ${hint.hintLevel}', style: AppFonts.typewriter(const TextStyle(color: AppColors.red, letterSpacing: 2))),
            const SizedBox(height: 10),
            StickyNote(text: hint.content, rotation: -0.01),
            const SizedBox(height: 16),
            _close(ctx, '記下了'),
          ],
        ),
      ),
    );
