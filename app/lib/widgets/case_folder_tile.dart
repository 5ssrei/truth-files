import 'package:flutter/material.dart';

import '../models/case_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';
import 'stamp.dart';

/// 牛皮紙案件資料夾。
class CaseFolderTile extends StatelessWidget {
  const CaseFolderTile({super.key, required this.caseSummary, this.onTap, this.statusLabel = '未結案'});

  final CaseSummary caseSummary;
  final VoidCallback? onTap;
  final String statusLabel;

  // 封存檔案用褪色的牛皮紙，和可以開啟的案件區分
  Color get _folder => caseSummary.locked ? const Color(0xFFC4B594) : const Color(0xFFD9B871);
  Color get _folderEdge => caseSummary.locked ? const Color(0xFF978A6C) : const Color(0xFFB8964E);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '案件 ${caseSummary.title}${caseSummary.locked ? '，尚未解密' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(left: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: _folder,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
              child: Text(caseSummary.caseCode,
                  style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 12, letterSpacing: 1))),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              decoration: BoxDecoration(
                color: _folder,
                border: Border.all(color: _folderEdge),
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(4),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(4),
                ),
                boxShadow: const [BoxShadow(color: Color(0x80000000), blurRadius: 10, offset: Offset(0, 5))],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(caseSummary.title,
                            style: AppFonts.serif(const TextStyle(
                                color: AppColors.ink, fontSize: 18, fontWeight: FontWeight.w700))),
                        const SizedBox(height: 6),
                        Text(caseSummary.summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.serif(TextStyle(color: caseSummary.locked ? AppColors.ink : AppColors.inkMuted, fontSize: 13))),
                        const SizedBox(height: 8),
                        Text('難度 ${'★' * caseSummary.difficulty}${'☆' * (5 - caseSummary.difficulty).clamp(0, 5)}',
                            style: const TextStyle(color: AppColors.red, fontSize: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(children: [
                    Stamp(text: statusLabel, fontSize: 12, animate: false),
                    if (caseSummary.locked)
                      const Padding(
                        padding: EdgeInsets.only(top: 14),
                        child: Icon(Icons.lock_outline, color: AppColors.inkMuted, size: 20),
                      ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
