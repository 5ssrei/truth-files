import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/case_models.dart';
import '../../state/guide_prefs.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/buttons.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/paper_card.dart';

/// 遊戲說明的內容（首頁「遊戲說明」與開始案件前的說明共用）。
/// 數字與後端 application.yml 的預設值一致（app.game、app.ai）。
const guideSections = <(String, String)>[
  ('你的任務', '閱讀案情後到各地點搜查證據、審問嫌疑犯，找出真兇並指認。每個案件的兇手只有一位。'),
  ('現場調查', '點選調查地點就會搜查，找到的證據會放進「證據」背包。每個地點只要搜查一次。'),
  ('審問嫌疑犯（AI）', '嫌疑犯由 AI 扮演，只知道自己的設定和你已經取得的證據。每位最多問 20 個問題；'
      '可以「出示證據」施壓。兇手不會輕易認罪，要從說詞的矛盾中找破綻。'),
  ('AI 證據分析', '在證據背包選 2～3 件證據，請 AI 鑑識顧問找出矛盾。每個案件可以分析 5 次。'),
  ('線索牆', '點一下證據便利貼、再點嫌疑犯照片，就能拉一條紅線；點紅線可以取消。點兩下便利貼看完整內容。'),
  ('提示', '卡關時可以請求提示，每次扣 50 分，提示會依序解鎖。'),
  ('指認與計分', '每案最多指認 3 次。分數 = 基本分 500 ＋ 取得的關鍵證據分數 − 每次提示 50 − 每次指認錯誤 100。'
      '錯 3 次案件就結束，得 0 分。'),
  ('警政資料庫', '收錄內政部警政署公開的真實道路交通事故資料（40 萬件）。可以依年度、縣市、時段、天候、肇因等條件查統計，'
      '但只會顯示統計數字，不會顯示任何一件事故的地點；少於 3 件只顯示「少於 3 件」。'
      '部分案件必須先用它完成「查證任務」才能指認。案件故事是虛構的，只有統計數字是真實資料。'),
];

/// 案件的特別規則（例如 TF-002 的警政資料庫查證）；沒有特別規則時回傳 null。
String? specialRules(CaseDetail detail) {
  if (detail.dataChecks <= 0) return null;
  return '本案需要完成 ${detail.dataChecks} 題「警政資料庫查證」才能指認：\n'
      '1. 在調查畫面打開「警政資料庫」分頁。\n'
      '2. 依題目設定條件查詢真實統計。\n'
      '3. 把查到的答案填進題目送出，答對會解鎖新證據；答錯不扣分，可以重查再填。\n'
      '答案由後端即時從資料庫計算。';
}

class GuideContent extends StatelessWidget {
  const GuideContent({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, (title, body)) in guideSections.indexed) ...[
          Text('${i + 1}. $title', style: AppFonts.typewriter(const TextStyle(color: AppColors.red, fontSize: 15))),
          const SizedBox(height: 2),
          Text(body, style: AppFonts.serif(TextStyle(color: AppColors.ink, fontSize: compact ? 13 : 14, height: 1.6))),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// 首頁「遊戲說明」：完整說明頁。
class GameGuideScreen extends StatelessWidget {
  const GameGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('遊戲說明')),
      body: DeskBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: const PaperCard(key: Key('guide-page'), tape: true, child: GuideContent()),
            ),
          ),
        ),
      ),
    );
  }
}

/// 開始案件前的說明。第一次玩會顯示完整遊戲說明；案件有特別規則（查證任務）時，
/// 第一次進入該案件會顯示特別規則。都看過就直接開始。回傳 true＝開始調查。
Future<bool> showBriefingIfNeeded(BuildContext context, CaseDetail detail) async {
  final prefs = context.read<GuidePrefs>();
  final showGuide = !await prefs.guideSeen();
  final rules = specialRules(detail);
  final showRules = rules != null && !await prefs.caseRulesSeen(detail.caseCode);
  if (!showGuide && !showRules) return true;
  if (!context.mounted) return false;

  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => _BriefingDialog(showGuide: showGuide, rules: showRules ? rules : null),
  );
  if (go == true) {
    if (showGuide) await prefs.setGuideSeen(true);
    if (showRules) await prefs.markCaseRulesSeen(detail.caseCode);
  }
  return go == true;
}

class _BriefingDialog extends StatelessWidget {
  const _BriefingDialog({required this.showGuide, this.rules});

  final bool showGuide;
  final String? rules;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('briefing-dialog'),
      backgroundColor: AppColors.paper,
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Text(showGuide ? '開始之前：遊戲說明' : '本案特別規則',
                  style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 20))),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (rules != null)
                      Container(
                        key: const Key('case-rules'),
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.stickyYellow,
                          border: Border.all(color: AppColors.red, width: 1.5),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('本案特別規則', style: AppFonts.typewriter(const TextStyle(color: AppColors.red, fontSize: 15))),
                          const SizedBox(height: 4),
                          Text(rules!, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 14, height: 1.6))),
                        ]),
                      ),
                    if (showGuide) const GuideContent(compact: true),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  FileOutlineButton(label: '返回', onPaper: true, onPressed: () => Navigator.of(context).pop(false)),
                  RedButton(
                      key: const Key('briefing-start'),
                      label: '我了解了，開始調查',
                      icon: Icons.search,
                      onPressed: () => Navigator.of(context).pop(true)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
