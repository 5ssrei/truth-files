import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../state/game_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/buttons.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/polaroid.dart';
import '../../widgets/sticky_note.dart';

/// 指認兇手。結束案件（破案或次數用完）時以 `true` 返回。
class AccuseScreen extends StatefulWidget {
  const AccuseScreen({super.key});

  @override
  State<AccuseScreen> createState() => _AccuseScreenState();
}

class _AccuseScreenState extends State<AccuseScreen> {
  int? _selected;
  final _reasoning = TextEditingController();
  String? _message;

  @override
  void dispose() {
    _reasoning.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final game = context.read<GameController>();
    final suspect = game.suspects.firstWhere((s) => s.caseSuspectId == _selected);
    final left = game.progress!.attemptsLeft;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.paper,
        title: Text('確定指認 ${suspect.name}？', style: AppFonts.serif(const TextStyle(color: AppColors.ink))),
        content: Text('你還有 $left 次指認機會，指認錯誤會扣分。',
            style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted))),
        actions: [
          FileOutlineButton(label: '再想想', onPaper: true, onPressed: () => Navigator.of(ctx).pop(false)),
          RedButton(key: const Key('accuse-confirm'), label: '就是他／她', onPressed: () => Navigator.of(ctx).pop(true)),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final result = await game.accuse(suspect.caseSuspectId, _reasoning.text);
      if (!mounted) return;
      if (result.finished) {
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _selected = null;
          _message = '指認錯誤！${suspect.name} 不是兇手。還剩 ${result.attemptsLeft} 次機會，再回去找找證據吧。';
        });
      }
    } on ApiException catch (e) {
      setState(() => _message = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final p = game.progress!;
    return Scaffold(
      appBar: AppBar(title: const Text('ACCUSE')),
      body: DeskBackground(
        child: LayoutBuilder(builder: (context, c) {
          final tablet = Breakpoints.isTablet(c.maxWidth);
          return SingleChildScrollView(
            padding: EdgeInsets.all(tablet ? 32 : 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('誰是兇手？', style: AppFonts.serif(const TextStyle(color: AppColors.paper, fontSize: 26, fontWeight: FontWeight.w700))),
                    const SizedBox(height: 4),
                    Text('剩餘指認次數：${p.attemptsLeft}　已用提示：${p.hintsUsed}',
                        style: AppFonts.typewriter(const TextStyle(color: AppColors.gold))),
                    if (_message != null) ...[
                      const SizedBox(height: 14),
                      StickyNote.pink(key: const Key('accuse-message'), text: _message!),
                    ],
                    const SizedBox(height: 24),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 20,
                      runSpacing: 24,
                      children: [
                        for (final s in game.suspects)
                          AnimatedScale(
                            scale: _selected == s.caseSuspectId ? 1.08 : 1,
                            duration: const Duration(milliseconds: 150),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: _selected == s.caseSuspectId ? AppColors.stamp : Colors.transparent,
                                  width: 3,
                                ),
                              ),
                              child: Polaroid(
                                key: Key('accuse-${s.caseSuspectId}'),
                                name: s.name,
                                caption: s.relationToVictim,
                                imageAsset: s.assetPath,
                                width: tablet ? 170 : 140,
                                onTap: () => setState(() => _selected = s.caseSuspectId),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    PaperCard(
                      child: TextField(
                        controller: _reasoning,
                        maxLength: 1000,
                        maxLines: 4,
                        minLines: 2,
                        style: AppFonts.serif(const TextStyle(color: AppColors.ink)),
                        decoration: InputDecoration(
                          labelText: '你的推理（選填）',
                          labelStyle: AppFonts.typewriter(const TextStyle(color: AppColors.inkMuted)),
                          border: InputBorder.none,
                          counterStyle: const TextStyle(color: AppColors.inkMuted),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: RedButton(
                        key: const Key('accuse-submit'),
                        label: '提出指認',
                        icon: Icons.gavel,
                        loading: game.busy,
                        onPressed: _selected == null || !p.inProgress ? null : _submit,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
