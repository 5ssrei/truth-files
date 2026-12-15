import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/game_models.dart';
import '../../state/game_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/async_section.dart';
import '../../widgets/buttons.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/polaroid.dart';
import '../../widgets/stamp.dart';
import 'investigation_screen.dart';

/// 破案結果：SOLVED 顯示「案件終結」、兇手、計分明細、推理說明與本案排行；
/// FAILED 只顯示「未破案」，不揭露答案。
class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key});

  static const basePoints = 500;
  static const hintPenalty = 50;
  static const wrongPenalty = 100;

  @override
  Widget build(BuildContext context) {
    final game = context.read<GameController>();
    final p = game.progress!;
    return Scaffold(
      appBar: AppBar(title: const Text('CASE RESULT')),
      body: DeskBackground(
        child: LayoutBuilder(builder: (context, c) {
          final tablet = Breakpoints.isTablet(c.maxWidth);
          final body = p.solved
              ? AsyncSection<SolutionReveal>(load: game.solution, builder: (context, s) => _Solved(progress: p, solution: s, tablet: tablet))
              : _Failed(progress: p);
          return SingleChildScrollView(
            padding: EdgeInsets.all(tablet ? 32 : 16),
            child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 960), child: body)),
          );
        }),
      ),
    );
  }
}

class _Solved extends StatelessWidget {
  const _Solved({required this.progress, required this.solution, required this.tablet});

  final Progress progress;
  final SolutionReveal solution;
  final bool tablet;

  @override
  Widget build(BuildContext context) {
    final game = context.read<GameController>();
    final murderer = game.suspects.where((s) => s.caseSuspectId == solution.murdererCaseSuspectId).firstOrNull;
    final wrong = progress.attempts - 1;
    final hintCost = progress.hintsUsed * ResultScreen.hintPenalty;
    final wrongCost = wrong * ResultScreen.wrongPenalty;
    final evidenceBonus = progress.score - ResultScreen.basePoints + hintCost + wrongCost;
    final breakdownValid = evidenceBonus >= 0 && progress.score > 0;

    final file = PaperCard(
      tape: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('FILE NO. ${game.detail!.caseCode}', style: AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted, letterSpacing: 2))),
                  const SizedBox(height: 4),
                  Text(game.detail!.title, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w700))),
                ]),
              ),
              const Stamp(text: '案件終結', fontSize: 20),
            ],
          ),
          const Divider(color: AppColors.paperShade, height: 28),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Polaroid(
                name: solution.murdererName ?? murderer?.name ?? '兇手',
                caption: '兇手',
                imageAsset: murderer?.assetPath,
                width: tablet ? 160 : 120,
                rotation: -0.04,
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _label('動機'),
                  Text(solution.motive, style: _body),
                  const SizedBox(height: 10),
                  _label('手法'),
                  Text(solution.method, style: _body),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _label('破案推理'),
          Text(solution.explanation, style: _body),
        ],
      ),
    );

    final score = PaperCard(
      rotation: 0.01,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('計分明細', style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 18, fontWeight: FontWeight.w700))),
          const SizedBox(height: 8),
          if (breakdownValid) ...[
            _scoreRow('基本分', '+${ResultScreen.basePoints}'),
            _scoreRow('關鍵證據', '+$evidenceBonus'),
            _scoreRow('提示 ${progress.hintsUsed} 次', '−$hintCost'),
            _scoreRow('錯誤指認 $wrong 次', '−$wrongCost'),
            const Divider(color: AppColors.inkMuted),
          ],
          _scoreRow('總分', '${progress.score}', bold: true),
          const SizedBox(height: 16),
          Text('本案排行', style: AppFonts.typewriter(const TextStyle(color: AppColors.red))),
          const SizedBox(height: 6),
          const CaseRankList(),
        ],
      ),
    );

    final done = Center(
      child: GoldButton(label: '回到案件檔案室', icon: Icons.folder_open, onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)),
    );

    if (tablet) {
      return Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: file),
          const SizedBox(width: 24),
          Expanded(flex: 2, child: score),
        ]),
        const SizedBox(height: 24),
        done,
      ]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [file, const SizedBox(height: 20), score, const SizedBox(height: 24), done]);
  }

  static final _body = AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 15, height: 1.7));

  static Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Text(t, style: AppFonts.typewriter(const TextStyle(color: AppColors.red, fontSize: 12, letterSpacing: 1))),
      );

  static Widget _scoreRow(String label, String value, {bool bold = false}) {
    final style = AppFonts.serif(TextStyle(color: AppColors.ink, fontSize: bold ? 18 : 15, fontWeight: bold ? FontWeight.w700 : FontWeight.normal));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [Expanded(child: Text(label, style: style)), Text(value, style: style)]),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.progress});

  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final game = context.read<GameController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PaperCard(
          tape: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(child: Text(game.detail!.title, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 22, fontWeight: FontWeight.w700)))),
                const Stamp(text: '未破案', color: AppColors.inkMuted, fontSize: 20),
              ]),
              const SizedBox(height: 16),
              Text('${progress.attempts} 次指認都沒有找到真兇，這個案件只能先封存了。真相仍然隱藏在檔案裡……',
                  style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 15, height: 1.7))),
              const SizedBox(height: 8),
              Text('得分：0', style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w700))),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Center(child: GoldButton(label: '回到案件檔案室', icon: Icons.folder_open, onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst))),
      ],
    );
  }
}
