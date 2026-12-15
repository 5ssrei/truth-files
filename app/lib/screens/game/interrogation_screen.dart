import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../models/case_models.dart';
import '../../models/game_models.dart';
import '../../state/game_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../widgets/buttons.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/polaroid.dart';
import '../../widgets/sticky_note.dart';

/// AI 審問室：與一位嫌疑犯對話，可出示已取得的證據。
class InterrogationScreen extends StatefulWidget {
  const InterrogationScreen({super.key, required this.suspect});

  final Suspect suspect;

  @override
  State<InterrogationScreen> createState() => _InterrogationScreenState();
}

class _InterrogationScreenState extends State<InterrogationScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<DialogueLine> _lines = [];
  int? _left;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  EvidenceItem? _presenting;

  static const _maxLength = 200;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final h = await context.read<GameController>().dialogueHistory(widget.suspect.caseSuspectId);
      if (!mounted) return;
      setState(() {
        _lines
          ..clear()
          ..addAll(h.messages);
        _left = h.questionsLeft;
      });
      _toBottom();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    final game = context.read<GameController>();
    setState(() => _sending = true);
    try {
      final turn = await game.talk(widget.suspect.caseSuspectId, text, presentedEvidenceId: _presenting?.caseEvidenceId);
      if (!mounted) return;
      setState(() {
        _lines.addAll([turn.question, turn.reply]);
        _left = turn.questionsLeft;
        _presenting = null;
        _input.clear();
      });
      _toBottom();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          key: const Key('interrogation-error'),
          content: Text(e.statusCode == 0 ? '連不上伺服器，請稍後再試' : e.message),
        ));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _pickEvidence() async {
    final game = context.read<GameController>();
    final picked = await showModalBottomSheet<EvidenceItem>(
      context: context,
      backgroundColor: AppColors.paper,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text('出示哪一件證據？', style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 18, fontWeight: FontWeight.w700))),
            ),
            if (game.inventory.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text('還沒有任何證據。', style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted))),
              ),
            for (final e in game.inventory)
              ListTile(
                key: Key('present-${e.caseEvidenceId}'),
                leading: const Icon(Icons.push_pin_outlined, color: AppColors.red),
                title: Text(e.name, style: AppFonts.serif(const TextStyle(color: AppColors.ink))),
                subtitle: Text(e.foundLocation, style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted, fontSize: 12))),
                onTap: () => Navigator.of(ctx).pop(e),
              ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) setState(() => _presenting = picked);
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final s = widget.suspect;
    final open = game.progress?.inProgress ?? false;
    final exhausted = _left != null && _left! <= 0;
    return Scaffold(
      appBar: AppBar(
        title: Text('審問：${s.name}', overflow: TextOverflow.ellipsis),
        actions: [
          if (_left != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text('剩 $_left 題', key: const Key('questions-left'),
                    style: AppFonts.typewriter(const TextStyle(color: AppColors.gold))),
              ),
            ),
        ],
      ),
      body: DeskBackground(
        child: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(children: [
                Expanded(child: _body(s)),
                if (!open)
                  const Padding(padding: EdgeInsets.all(12), child: StickyNote(text: '案件已結束，無法再審問。'))
                else if (exhausted)
                  const Padding(padding: EdgeInsets.all(12), child: StickyNote(text: '對這位嫌疑犯的提問次數已用完。'))
                else
                  _composer(),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(Suspect s) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          StickyNote.pink(text: _error!),
          const SizedBox(height: 12),
          FileOutlineButton(label: '重試', icon: Icons.refresh, onPressed: _load),
        ]),
      );
    }
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Polaroid(name: s.name, imageAsset: s.assetPath, caption: s.relationToVictim, width: 110, rotation: -0.03),
          const SizedBox(width: 14),
          Expanded(
            child: StickyNote(
              text: '${s.publicAlibi ?? ''}\n\n'
                  '提示：直接提問，或先「出示證據」再問，觀察對方的反應。說詞前後矛盾的地方值得記下來。',
            ),
          ),
        ]),
        const SizedBox(height: 16),
        if (_lines.isEmpty)
          Text('（${s.name}坐在審問桌對面，等你開口。）',
              style: AppFonts.serif(TextStyle(color: AppColors.paper.withValues(alpha: 0.7), fontStyle: FontStyle.italic))),
        for (final l in _lines) _Bubble(line: l, suspectName: s.name),
        if (_sending)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('${s.name}正在思考……', key: const Key('suspect-thinking'),
                style: AppFonts.serif(TextStyle(color: AppColors.paper.withValues(alpha: 0.7)))),
          ),
      ],
    );
  }

  Widget _composer() => Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        decoration: BoxDecoration(color: AppColors.desk1.withValues(alpha: 0.95)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_presenting != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InputChip(
                  key: const Key('presenting-chip'),
                  avatar: const Icon(Icons.push_pin, size: 16, color: AppColors.red),
                  label: Text('出示：${_presenting!.name}'),
                  onDeleted: () => setState(() => _presenting = null),
                ),
              ),
            Row(children: [
              IconButton(
                key: const Key('present-evidence'),
                tooltip: '出示證據',
                onPressed: _sending ? null : _pickEvidence,
                icon: const Icon(Icons.folder_open, color: AppColors.gold),
              ),
              Expanded(
                child: TextField(
                  key: const Key('question-input'),
                  controller: _input,
                  maxLength: _maxLength,
                  minLines: 1,
                  maxLines: 3,
                  enabled: !_sending,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  style: AppFonts.serif(const TextStyle(color: AppColors.ink)),
                  decoration: InputDecoration(
                    hintText: '輸入你的問題……',
                    counterText: '',
                    filled: true,
                    fillColor: AppColors.paper,
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(6)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              RedButton(key: const Key('send-question'), label: '提問', icon: Icons.send, onPressed: _sending ? null : _send),
            ]),
          ],
        ),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.line, required this.suspectName});

  final DialogueLine line;
  final String suspectName;

  @override
  Widget build(BuildContext context) {
    final me = line.isPlayer;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            color: me ? AppColors.paper : const Color(0xFFF3E3A6),
            borderRadius: BorderRadius.circular(4),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(1, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(me ? '偵探' : suspectName,
                  style: AppFonts.typewriter(TextStyle(color: me ? AppColors.inkMuted : AppColors.red, fontSize: 11))),
              const SizedBox(height: 4),
              Text(line.content, style: AppFonts.serif(const TextStyle(color: AppColors.ink, fontSize: 15, height: 1.6))),
            ],
          ),
        ),
      ),
    );
  }
}
