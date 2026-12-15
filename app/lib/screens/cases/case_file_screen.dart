import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/endpoints.dart';
import '../../config/case_assets.dart';
import '../../models/case_models.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/async_section.dart';
import '../../widgets/buttons.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/polaroid.dart';
import '../../widgets/stamp.dart';
import '../game/investigation_screen.dart';
import '../guide/game_guide.dart';

/// 案件檔案：紅木框＋金邊、檔案紙、未結案印章、嫌疑犯拍立得。
class CaseFileScreen extends StatelessWidget {
  const CaseFileScreen({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context) {
    final api = context.read<CaseApi>();
    return Scaffold(
      appBar: AppBar(title: const Text('CASE FILE')),
      body: DeskBackground(
        child: AsyncSection<(CaseDetail, List<Suspect>)>(
          load: () async => (await api.detail(caseId), await api.suspects(caseId)),
          builder: (context, data) => _CaseFileBody(detail: data.$1, suspects: data.$2),
        ),
      ),
    );
  }
}

class _CaseFileBody extends StatelessWidget {
  const _CaseFileBody({required this.detail, required this.suspects});

  final CaseDetail detail;
  final List<Suspect> suspects;

  /// 開始前先顯示遊戲說明（第一次玩）與本案特別規則（第一次進入有查證任務的案件）。
  Future<void> _openInvestigation(BuildContext context) async {
    if (!await showBriefingIfNeeded(context, detail) || !context.mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => InvestigationScreen(caseId: detail.caseId)));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final tablet = Breakpoints.isTablet(c.maxWidth);
      final file = _WoodFrame(
        child: PaperCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('FILE NO. ${detail.caseCode}',
                            style: AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted, letterSpacing: 2))),
                        const SizedBox(height: 4),
                        Text(detail.title,
                            style: AppFonts.serif(const TextStyle(
                                color: AppColors.ink, fontSize: 24, fontWeight: FontWeight.w700))),
                      ],
                    ),
                  ),
                  const Stamp(text: '未結案'),
                ],
              ),
              const Divider(color: AppColors.paperShade, height: 28),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Polaroid(
                    name: '死者',
                    imageAsset: CaseAssets.victim(detail.caseCode),
                    width: tablet ? 130 : 110,
                    rotation: -0.05,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _field('地點', detail.location ?? '—'),
                        _field('難度', '★' * detail.difficulty),
                        _field('滿分', '${detail.maxScore}'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(detail.background,
                  style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 15, height: 1.7))),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  RedButton(
                    key: const Key('open-investigation'),
                    label: '接受委託・開始調查',
                    icon: Icons.search,
                    onPressed: () => _openInvestigation(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      final suspectWall = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('嫌疑犯檔案', style: AppFonts.typewriter(const TextStyle(color: AppColors.gold, fontSize: 18))),
          const SizedBox(height: 16),
          Wrap(
            spacing: 18,
            runSpacing: 24,
            children: [
              for (var i = 0; i < suspects.length; i++)
                Polaroid(
                  name: suspects[i].name,
                  caption: suspects[i].occupation,
                  imageAsset: suspects[i].assetPath,
                  width: tablet ? 150 : 140,
                  rotation: (i.isEven ? -1 : 1) * 0.04,
                  onTap: () => _showSuspect(context, suspects[i]),
                ),
            ],
          ),
        ],
      );
      return SingleChildScrollView(
        padding: EdgeInsets.all(tablet ? 32 : 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Breakpoints.contentMaxWidth),
            child: tablet
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: file),
                      const SizedBox(width: 32),
                      Expanded(flex: 2, child: suspectWall),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [file, const SizedBox(height: 28), suspectWall],
                  ),
          ),
        ),
      );
    });
  }

  Widget _field(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Text(label, style: AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted))),
            ),
            Expanded(child: Text(value, style: AppFonts.serif(const TextStyle(color: AppColors.ink)))),
          ],
        ),
      );

  void _showSuspect(BuildContext context, Suspect s) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: PaperCard(
            tape: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w700))),
                const SizedBox(height: 8),
                if (s.age != null) _field('年齡', '${s.age}'),
                if (s.occupation != null) _field('職業', s.occupation!),
                if (s.relationToVictim != null) _field('關係', s.relationToVictim!),
                if (s.personality != null) _field('個性', s.personality!),
                if (s.publicAlibi != null) _field('說詞', s.publicAlibi!),
                if (s.publicProfile != null) ...[
                  const SizedBox(height: 8),
                  Text(s.publicProfile!, style: AppFonts.serif(const TextStyle(color: AppColors.ink, height: 1.6))),
                ],
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: FileOutlineButton(label: '關閉', onPaper: true, onPressed: () => Navigator.of(context).pop()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 紅木框＋金邊。
class _WoodFrame extends StatelessWidget {
  const _WoodFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF5A2418), Color(0xFF3B160E), Color(0xFF5A2418)]),
        border: Border.all(color: AppColors.goldDeep, width: 2),
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 16, offset: Offset(0, 8))],
      ),
      child: child,
    );
  }
}
