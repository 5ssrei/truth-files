import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../api/endpoints.dart';
import '../../config/case_assets.dart';
import '../../state/game_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/async_section.dart';
import '../../widgets/buttons.dart';
import '../../widgets/cork_board.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/evidence_slot.dart';
import '../../widgets/scene_card.dart';
import '../../widgets/sticky_note.dart';
import '../../models/case_models.dart';
import '../../models/game_models.dart';
import '../../widgets/polaroid.dart';
import 'accuse_screen.dart';
import 'analysis_dialog.dart';
import 'interrogation_screen.dart';
import 'game_dialogs.dart';
import 'result_screen.dart';
import '../police_db/data_checks_tab.dart';

/// 調查主畫面：現場調查、證據背包、線索牆、提示、指認。
/// 手機用分頁切換；平板左側為調查＋背包，右側為線索牆。
class InvestigationScreen extends StatelessWidget {
  const InvestigationScreen({super.key, required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => GameController(
          caseId: caseId, caseApi: ctx.read<CaseApi>(), gameApi: ctx.read<GameApi>(), policeDbApi: ctx.read<PoliceDbApi>())
        ..load(),
      child: const _InvestigationView(),
    );
  }
}

class _InvestigationView extends StatefulWidget {
  const _InvestigationView();

  @override
  State<_InvestigationView> createState() => _InvestigationViewState();
}

class _InvestigationViewState extends State<_InvestigationView> {
  int? _selectedEvidence;
  String? _searching;

  void _toast(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _search(String location) async {
    final game = context.read<GameController>();
    setState(() => _searching = location);
    try {
      final found = await game.investigate(location);
      if (mounted) await showFoundEvidence(context, location, found);
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _searching = null);
    }
  }

  Future<void> _hint() async {
    final game = context.read<GameController>();
    if (!await confirmHint(context, game.hints) || !mounted) return;
    try {
      final hint = await game.requestHint();
      if (mounted) await showHint(context, hint);
    } on ApiException catch (e) {
      _toast(e.message);
    }
  }

  Future<void> _accuse() async {
    final game = context.read<GameController>();
    final checks = game.dataChecks;
    if (game.dataChecksPending && checks != null) {
      _toast('還缺少關鍵查證：請先到「警政資料庫」完成查證任務（已完成 ${checks.completed}／${checks.total}）');
      return;
    }
    final ended = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(value: game, child: const AccuseScreen()),
    ));
    if (ended == true && mounted) _openResult(game, replace: true);
  }

  void _openResult(GameController game, {bool replace = false}) {
    final route = MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider.value(value: game, child: const ResultScreen()),
    );
    replace ? Navigator.of(context).pushReplacement(route) : Navigator.of(context).push(route);
  }

  void _interrogate(Suspect s) {
    final game = context.read<GameController>();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ChangeNotifierProvider.value(value: game, child: InterrogationScreen(suspect: s)),
    ));
  }

  void _boardTapEvidence(int id) => setState(() => _selectedEvidence = _selectedEvidence == id ? null : id);

  void _boardTapSuspect(int suspectId) {
    final e = _selectedEvidence;
    if (e == null) {
      _toast('先點一張證據便利貼，再點嫌疑犯照片拉紅線');
      return;
    }
    setState(() => _selectedEvidence = null);
    _toggleLink((evidenceId: e, suspectId: suspectId));
  }

  Future<void> _toggleLink(BoardLink link) async {
    try {
      await context.read<GameController>().toggleLink(link);
    } on ApiException catch (e) {
      if (mounted) _toast('紅線沒有儲存：${e.message}');
    }
  }

  void _boardOpenEvidence(int id) {
    final item = context.read<GameController>().inventory.firstWhere((e) => e.caseEvidenceId == id);
    showEvidenceDetail(context, item);
  }

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    if (game.loading) {
      return const Scaffold(body: DeskBackground(child: Center(child: CircularProgressIndicator())));
    }
    if (game.loadError != null || game.progress == null) {
      return Scaffold(
        appBar: AppBar(),
        body: DeskBackground(
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              StickyNote.pink(text: game.loadError ?? '載入失敗'),
              const SizedBox(height: 16),
              FileOutlineButton(label: '重試', icon: Icons.refresh, onPressed: game.load),
            ]),
          ),
        ),
      );
    }
    final p = game.progress!;
    final detail = game.detail!;
    return LayoutBuilder(builder: (context, c) {
      final tablet = Breakpoints.isTablet(c.maxWidth);
      final actions = <Widget>[
        if (p.inProgress) ...[
          TextButton.icon(
            key: const Key('hint-button'),
            onPressed: game.busy ? null : _hint,
            icon: const Icon(Icons.lightbulb_outline, color: AppColors.gold),
            label: Text('提示 ${p.hintsUsed}', style: const TextStyle(color: AppColors.gold)),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 4),
            child: RedButton(key: const Key('accuse-button'), label: '指認', icon: Icons.gavel, onPressed: game.busy ? null : _accuse),
          ),
        ],
      ];
      final banner = p.inProgress
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(children: [
                Expanded(child: StickyNote(text: p.solved ? '這個案件你已經破案了。' : '這個案件已結束（指認次數用完）。')),
                const SizedBox(width: 12),
                GoldButton(label: '查看結果', onPressed: () => _openResult(game)),
              ]),
            );

      final searchTab = _SearchTab(caseCode: detail.caseCode, searching: _searching, onSearch: p.inProgress ? _search : null);
      const bagTab = _InventoryTab();
      final hasDb = detail.dataChecks > 0;
      final suspectsTab = _SuspectsTab(onTap: _interrogate);
      final boardTab = _BoardTab(
        selected: _selectedEvidence,
        onEvidenceTap: _boardTapEvidence,
        onEvidenceDoubleTap: _boardOpenEvidence,
        onSuspectTap: _boardTapSuspect,
        onLinkTap: _toggleLink,
        onCancel: () => setState(() => _selectedEvidence = null),
      );

      if (tablet) {
        return Scaffold(
          appBar: AppBar(title: Text(detail.title), actions: actions),
          body: DeskBackground(
            child: Column(children: [
              ?banner,
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 420,
                      child: DefaultTabController(
                        length: hasDb ? 4 : 3,
                        child: Column(children: [
                          TabBar(
                            key: const Key('side-tabs'),
                            labelColor: AppColors.gold,
                            unselectedLabelColor: AppColors.paper.withValues(alpha: 0.6),
                            indicatorColor: AppColors.gold,
                            tabs: [
                              const Tab(text: '現場調查'),
                              const Tab(text: '審問'),
                              Tab(text: '證據 ${game.inventory.length}/${game.totalEvidence}'),
                              if (hasDb) const Tab(key: Key('tab-police-db'), text: '警政資料庫'),
                            ],
                          ),
                          Expanded(
                            child: TabBarView(children: [
                              ListView(padding: const EdgeInsets.all(16), children: [searchTab.buildList(context, game)]),
                              ListView(padding: const EdgeInsets.all(16), children: [suspectsTab]),
                              ListView(padding: const EdgeInsets.all(16), children: const [bagTab]),
                              if (hasDb) ListView(padding: const EdgeInsets.all(16), children: const [DataChecksTab()]),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                    Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: boardTab)),
                  ],
                ),
              ),
            ]),
          ),
        );
      }
      return DefaultTabController(
        length: hasDb ? 5 : 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text(detail.title, overflow: TextOverflow.ellipsis),
            actions: actions,
            bottom: TabBar(
              isScrollable: hasDb,
              tabAlignment: hasDb ? TabAlignment.start : null,
              labelColor: AppColors.gold,
              unselectedLabelColor: AppColors.paper.withValues(alpha: 0.6),
              indicatorColor: AppColors.gold,
              tabs: [
                const Tab(text: '現場調查'),
                const Tab(text: '審問'),
                Tab(text: '證據 ${game.inventory.length}/${game.totalEvidence}'),
                const Tab(text: '線索牆'),
                if (hasDb) const Tab(key: Key('tab-police-db'), text: '警政資料庫'),
              ],
            ),
          ),
          body: DeskBackground(
            child: Column(children: [
              ?banner,
              Expanded(
                child: TabBarView(children: [
                  ListView(padding: const EdgeInsets.all(16), children: [searchTab.buildList(context, game)]),
                  ListView(padding: const EdgeInsets.all(16), children: [suspectsTab]),
                  ListView(padding: const EdgeInsets.all(16), children: const [bagTab]),
                  SingleChildScrollView(padding: const EdgeInsets.all(12), child: boardTab),
                  if (hasDb) ListView(padding: const EdgeInsets.all(16), children: const [DataChecksTab()]),
                ]),
              ),
            ]),
          ),
        ),
      );
    });
  }

}

class _SearchTab {
  const _SearchTab({required this.caseCode, required this.searching, this.onSearch});

  final String caseCode;
  final String? searching;
  final void Function(String location)? onSearch;

  Widget buildList(BuildContext context, GameController game) => Column(
        children: [
          for (final l in game.locations)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: SceneCard(
                key: Key('scene-${l.location}'),
                location: l.location,
                collected: game.collectedAt(l.location),
                total: l.evidenceCount,
                sceneAsset: CaseAssets.scene(caseCode, l.location),
                busy: searching == l.location,
                onSearch: onSearch == null || searching != null ? null : () => onSearch!(l.location),
              ),
            ),
        ],
      );
}

class _InventoryTab extends StatelessWidget {
  const _InventoryTab();

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final empty = (game.totalEvidence - game.inventory.length).clamp(0, 99);
    final canAnalyze = game.inventory.length >= 2 && (game.progress?.inProgress ?? false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GoldButton(
            key: const Key('analysis-button'),
            label: 'AI 證據分析',
            icon: Icons.biotech_outlined,
            onPressed: canAnalyze ? () => showAnalysisDialog(context) : null,
          ),
        ),
        if (game.inventory.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: StickyNote(text: '背包還是空的。到現場搜查，收集證據吧！'),
          ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final e in game.inventory)
              EvidenceSlot(label: e.name, icon: _icon(e.category), onTap: () => showEvidenceDetail(context, e)),
            for (var i = 0; i < empty; i++) const EvidenceSlot(),
          ],
        ),
      ],
    );
  }

  static IconData _icon(String category) => switch (category) {
        'FORENSIC' => Icons.biotech_outlined,
        'DIGITAL' => Icons.phone_android,
        'DOCUMENT' => Icons.description_outlined,
        'TESTIMONY' => Icons.record_voice_over_outlined,
        _ => Icons.search,
      };
}

class _SuspectsTab extends StatelessWidget {
  const _SuspectsTab({required this.onTap});

  final ValueChanged<Suspect> onTap;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('點照片進入審問室。嫌疑犯只知道自己的事，也只會對你已掌握的證據有反應。',
            style: AppFonts.serif(TextStyle(color: AppColors.paper.withValues(alpha: 0.8), fontSize: 13))),
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            for (final (i, s) in game.suspects.indexed)
              Polaroid(
                key: Key('interrogate-${s.caseSuspectId}'),
                name: s.name,
                imageAsset: s.assetPath,
                caption: s.relationToVictim,
                width: 120,
                rotation: i.isEven ? -0.03 : 0.03,
                onTap: () => onTap(s),
              ),
          ],
        ),
      ],
    );
  }
}

class _BoardTab extends StatelessWidget {
  const _BoardTab({
    required this.selected,
    required this.onEvidenceTap,
    required this.onEvidenceDoubleTap,
    required this.onSuspectTap,
    required this.onLinkTap,
    required this.onCancel,
  });

  final int? selected;
  final ValueChanged<int> onEvidenceTap;
  final ValueChanged<int> onEvidenceDoubleTap;
  final ValueChanged<int> onSuspectTap;
  final ValueChanged<BoardLink> onLinkTap;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 高度固定，選取便利貼時線索牆不會上下跳動
        SizedBox(
          height: 60,
          child: selected == null
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: Text('點一下便利貼，再點嫌疑犯照片拉紅線；點紅線可取消。點兩下便利貼看完整內容。',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.serif(TextStyle(color: AppColors.paper.withValues(alpha: 0.8), fontSize: 13))),
                )
              : Container(
                  key: const Key('linking-banner'),
                  padding: const EdgeInsets.only(left: 12),
                  decoration: BoxDecoration(
                    color: AppColors.stickyYellow,
                    border: Border.all(color: AppColors.stamp, width: 2),
                  ),
                  child: Row(children: [
                    const Icon(Icons.timeline, color: AppColors.stamp, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '連線中：${game.inventory.firstWhere((e) => e.caseEvidenceId == selected).name}\n請點一位嫌疑犯',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.serif(
                            const TextStyle(color: AppColors.ink, fontSize: 13, height: 1.35, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    TextButton(
                      key: const Key('linking-cancel'),
                      onPressed: onCancel,
                      child: Text('取消', style: AppFonts.serif(const TextStyle(color: AppColors.red))),
                    ),
                  ]),
                ),
        ),
        const SizedBox(height: 10),
        CorkBoard(
          suspects: game.suspects,
          evidence: game.inventory,
          links: game.links,
          selectedEvidenceId: selected,
          onEvidenceTap: onEvidenceTap,
          onEvidenceDoubleTap: onEvidenceDoubleTap,
          onSuspectTap: onSuspectTap,
          onLinkTap: onLinkTap,
        ),
      ],
    );
  }
}

/// 案件排行（結果頁使用）。
class CaseRankList extends StatelessWidget {
  const CaseRankList({super.key});

  @override
  Widget build(BuildContext context) {
    final game = context.read<GameController>();
    return AsyncSection(
      load: game.caseLeaderboard,
      builder: (context, rows) => Column(
        children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(width: 44, child: Text('#${r.rank}', style: AppFonts.serif(const TextStyle(color: AppColors.red, fontWeight: FontWeight.w700)))),
                Expanded(child: Text(r.displayName, style: AppFonts.serif(const TextStyle(color: AppColors.ink)))),
                Text('${r.score} 分', style: AppFonts.serif(const TextStyle(color: AppColors.ink))),
              ]),
            ),
          if (rows.isEmpty) Text('尚無紀錄', style: AppFonts.serif(const TextStyle(color: AppColors.inkMuted))),
        ],
      ),
    );
  }
}
