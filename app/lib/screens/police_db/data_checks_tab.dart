import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/police_db_models.dart';
import '../../state/game_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/buttons.dart';
import '../../widgets/paper_card.dart';
import '../../widgets/sticky_note.dart';
import 'police_db_panel.dart';

/// 案件中的「警政資料庫」分頁：上方是查證任務，下方是查詢面板（含資料來源聲明）。
class DataChecksTab extends StatelessWidget {
  const DataChecksTab({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final checks = game.dataChecks;
    final inProgress = game.progress?.inProgress ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (checks != null) ...[
          StickyNote(
            text: checks.allDone
                ? '查證全部完成（${checks.completed}／${checks.total}），可以指認兇手了。'
                : '本案要先完成 ${checks.total} 題查證才能指認（已完成 ${checks.completed}／${checks.total}）。'
                    '在下方的警政資料庫設定條件查詢，再把答案填進題目。',
          ),
          const SizedBox(height: 12),
          for (final c in checks.checks) ...[
            _CheckCard(check: c, enabled: inProgress && !game.busy),
            const SizedBox(height: 10),
          ],
        ],
        const SizedBox(height: 6),
        Text('警政資料庫', style: AppFonts.typewriter(const TextStyle(color: AppColors.gold, fontSize: 18))),
        const SizedBox(height: 8),
        PoliceDbPanel(progressId: game.progress?.progressId),
      ],
    );
  }
}

class _CheckCard extends StatefulWidget {
  const _CheckCard({required this.check, required this.enabled});

  final DataCheck check;
  final bool enabled;

  @override
  State<_CheckCard> createState() => _CheckCardState();
}

class _CheckCardState extends State<_CheckCard> {
  final _text = TextEditingController();
  String? _choice;
  String? _feedback;
  bool _wrong = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final c = widget.check;
    final answer = c.answerType == 'CATEGORY' ? _choice : _text.text.trim();
    if (answer == null || answer.isEmpty) {
      setState(() {
        _feedback = c.answerType == 'CATEGORY' ? '請先選一個肇因' : '請先填入答案';
        _wrong = true;
      });
      return;
    }
    try {
      final r = await context.read<GameController>().answerDataCheck(c.checkId, answer);
      if (!mounted) return;
      setState(() {
        _wrong = !r.correct;
        _feedback = r.correct
            ? '${r.message}${r.unlockedEvidence == null ? '' : '（${r.unlockedEvidence!.name}）'}'
            : r.message;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _wrong = true;
          _feedback = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.check;
    final ink = AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 14, height: 1.5));
    return PaperCard(
      key: Key('data-check-${c.order}'),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Text('查證 ${c.order}｜${c.title}',
                  style: AppFonts.typewriter(const TextStyle(color: AppColors.ink, fontSize: 15))),
            ),
            if (c.completed)
              Text('已查證', style: AppFonts.typewriter(const TextStyle(color: AppColors.stamp, fontSize: 14, fontWeight: FontWeight.w700))),
          ]),
          const SizedBox(height: 6),
          Text(c.question, style: ink),
          const SizedBox(height: 10),
          if (c.completed)
            Text('你查到的答案：${c.solvedAnswer ?? ''}', key: Key('data-check-answer-${c.order}'),
                style: ink.copyWith(fontWeight: FontWeight.w700))
          else
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: c.answerType == 'CATEGORY' ? 320 : 180,
                  child: c.answerType == 'CATEGORY'
                      ? DropdownButtonFormField<String>(
                          key: Key('data-check-choice-${c.order}'),
                          initialValue: _choice,
                          isExpanded: true,
                          menuMaxHeight: 360,
                          decoration: const InputDecoration(
                              labelText: '選擇肇因', isDense: true, filled: true, fillColor: AppColors.photoFrame,
                              border: OutlineInputBorder()),
                          items: [
                            for (final o in c.choices ?? const <String>[])
                              DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
                          ],
                          onChanged: widget.enabled ? (v) => setState(() => _choice = v) : null,
                        )
                      : TextField(
                          key: Key('data-check-input-${c.order}'),
                          controller: _text,
                          enabled: widget.enabled,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: c.answerType == 'PERCENT' ? '百分比（小數一位）' : '件數（整數）',
                            suffixText: c.answerType == 'PERCENT' ? '%' : '件',
                            isDense: true,
                            filled: true,
                            fillColor: AppColors.photoFrame,
                            border: const OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _submit(),
                        ),
                ),
                GoldButton(
                    key: Key('data-check-submit-${c.order}'),
                    label: '送出查證',
                    onPressed: widget.enabled ? _submit : null),
              ],
            ),
          if (_feedback != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_feedback!, key: Key('data-check-feedback-${c.order}'),
                  style: ink.copyWith(color: _wrong ? AppColors.red : AppColors.inkMuted, fontSize: 13)),
            ),
        ],
      ),
    );
  }
}
