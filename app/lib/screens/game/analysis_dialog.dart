import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../state/game_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/buttons.dart';
import '../../widgets/paper_card.dart';

/// AI 證據分析：選 2～3 件證據，請鑑識顧問找出關聯與矛盾（不扣分，每案有次數上限）。
Future<void> showAnalysisDialog(BuildContext context) => showDialog<void>(
      context: context,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<GameController>(),
        child: const Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.all(20),
          child: _AnalysisPanel(),
        ),
      ),
    );

class _AnalysisPanel extends StatefulWidget {
  const _AnalysisPanel();

  @override
  State<_AnalysisPanel> createState() => _AnalysisPanelState();
}

class _AnalysisPanelState extends State<_AnalysisPanel> {
  final Set<int> _picked = {};
  int? _left;
  bool _busy = false;
  String? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    context.read<GameController>().analysesLeft().then((v) {
      if (mounted) setState(() => _left = v);
    }, onError: (_) {});
  }

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await context.read<GameController>().analyze(_picked.toList());
      if (mounted) {
        setState(() {
          _result = r.analysis;
          _left = r.analysesLeft;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.statusCode == 0 ? '連不上伺服器，請稍後再試' : e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final canRun = !_busy && _picked.length >= 2 && (_left ?? 1) > 0 && (game.progress?.inProgress ?? false);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: SingleChildScrollView(
        child: PaperCard(
          tape: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('鑑識顧問・證據分析', style: AppFonts.typewriter(const TextStyle(color: AppColors.red, letterSpacing: 1))),
              const SizedBox(height: 4),
              Text('選 2～3 件證據，找出它們的關聯與矛盾',
                  style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 18, fontWeight: FontWeight.w700))),
              const SizedBox(height: 4),
              Text(_left == null ? '不扣分' : '不扣分・本案還可分析 $_left 次',
                  key: const Key('analyses-left'), style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted, fontSize: 13))),
              const Divider(color: AppColors.paperShade, height: 20),
              if (game.inventory.length < 2)
                Text('至少需要 2 件證據才能分析。', style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted))),
              for (final e in game.inventory)
                CheckboxListTile(
                  key: Key('analyze-${e.caseEvidenceId}'),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.red,
                  value: _picked.contains(e.caseEvidenceId),
                  onChanged: _busy || (!_picked.contains(e.caseEvidenceId) && _picked.length >= 3)
                      ? null
                      : (v) => setState(() => v == true ? _picked.add(e.caseEvidenceId) : _picked.remove(e.caseEvidenceId)),
                  title: Text(e.name, style: AppFonts.serif(const TextStyle(color: AppColors.ink))),
                  subtitle: Text(e.foundLocation, style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted, fontSize: 12))),
                ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, key: const Key('analysis-error'), style: AppFonts.serif(const TextStyle(color: AppColors.red))),
              ],
              if (_result != null) ...[
                const SizedBox(height: 12),
                Container(
                  key: const Key('analysis-result'),
                  padding: const EdgeInsets.all(12),
                  color: const Color(0xFFF3E3A6),
                  child: Text(_result!, style: AppFonts.serif(const TextStyle(color: AppColors.ink, height: 1.7))),
                ),
              ],
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                FileOutlineButton(label: '關閉', onPaper: true, onPressed: () => Navigator.of(context).pop()),
                const SizedBox(width: 10),
                RedButton(
                  key: const Key('analyze-submit'),
                  label: _busy ? '分析中…' : '分析',
                  icon: Icons.biotech_outlined,
                  onPressed: canRun ? _run : null,
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

