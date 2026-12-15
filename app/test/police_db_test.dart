import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/screens/game/investigation_screen.dart';
import 'package:provider/provider.dart';
import 'package:truth_files/screens/police_db/data_checks_tab.dart';
import 'package:truth_files/screens/police_db/police_db_panel.dart';
import 'package:truth_files/state/game_controller.dart';
import 'package:truth_files/theme/app_fonts.dart';

import 'app_flow_test.dart' show phone, pumpApp, tablet;
import 'fake_backend.dart';

/// 開啟有 3 題查證任務的案件（第一次進入會先看到本案特別規則）。
Future<FakeBackend> openDataCheckCase(WidgetTester tester, {Size size = phone}) async {
  final backend = await pumpApp(tester, size: size, storedToken: FakeBackend.validToken);
  backend.caseDataChecks = 3;
  await tester.ensureVisible(find.text('雨夜畫廊').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('雨夜畫廊').first);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('open-investigation')));
  await tester.tap(find.byKey(const Key('open-investigation')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('case-rules')), findsOneWidget);
  expect(find.textContaining('需要完成 3 題「警政資料庫查證」'), findsOneWidget);
  await tester.tap(find.byKey(const Key('briefing-start')));
  await tester.pumpAndSettle();
  expect(find.byType(InvestigationScreen), findsOneWidget);
  return backend;
}

GameController controllerOf(WidgetTester tester) =>
    Provider.of<GameController>(tester.element(find.byType(DataChecksTab)), listen: false);

/// 捲到畫面中間再點（按鈕常在小螢幕的可視範圍外）。
Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> openDbTab(WidgetTester tester) async {
  // 手機的分頁列可以左右捲動，「警政資料庫」可能在畫面外
  await tester.ensureVisible(find.byKey(const Key('tab-police-db')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('tab-police-db')));
  await tester.pumpAndSettle();
}

Future<void> answerCheck(WidgetTester tester, int order, String text) async {
  final input = find.byKey(Key('data-check-input-$order'));
  await tester.ensureVisible(input);
  await tester.enterText(input, text);
  await tapKey(tester, Key('data-check-submit-$order'));
}

Future<void> pick(WidgetTester tester, Key dropdown, String item) async {
  await tester.ensureVisible(find.byKey(dropdown));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(dropdown));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  testWidgets('phone: data checks must be solved before accusing; answers unlock evidence', (tester) async {
    final backend = await openDataCheckCase(tester);
    expect(find.text('證據 0/6'), findsOneWidget); // 3 件搜查 ＋ 3 件查證
    await openDbTab(tester);
    expect(find.textContaining('已完成 0／3'), findsOneWidget);

    // 查證未完成 → 不能進入指認
    await tester.tap(find.byKey(const Key('accuse-button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('還缺少關鍵查證'), findsWidgets);
    expect(find.byKey(const Key('accuse-submit')), findsNothing);

    await answerCheck(tester, 1, '60000');
    expect(find.text('和警政資料不符，請再查一次。'), findsOneWidget);
    expect(controllerOf(tester).inventory, isEmpty);

    await answerCheck(tester, 1, '15,217');
    expect(find.text('你查到的答案：15,217 件'), findsOneWidget);
    expect(controllerOf(tester).inventory.map((e) => e.name), ['查證結果1']);

    await answerCheck(tester, 2, '10.5');
    await pick(tester, const Key('data-check-choice-3'), '分心駕駛');
    await tapKey(tester, const Key('data-check-submit-3'));
    expect(find.textContaining('查證全部完成（3／3）'), findsOneWidget);
    expect(backend.collected, containsAll([201, 202, 203]));
    expect(find.text('證據 3/6'), findsOneWidget);

    // 全部完成 → 可以指認
    await tester.tap(find.byKey(const Key('accuse-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('accuse-submit')), findsOneWidget);
  });

  testWidgets('police db query shows aggregates only, suppression, grouping and the attribution', (tester) async {
    final backend = await openDataCheckCase(tester);
    await openDbTab(tester);
    await tester.ensureVisible(find.byKey(const Key('police-db-attribution')));
    expect(find.text('內政部警政署 測試資料集'), findsOneWidget); // 查詢前就顯示來源

    await tapKey(tester, const Key('police-db-query'));
    expect(find.text('1,234 件'), findsOneWidget);
    expect(find.text('占 2025 年全部事故 10.5%'), findsOneWidget);
    expect(backend.policeDbQueries.last['progressId'], 1); // 案件中的查詢會記入調查紀錄
    expect(backend.policeDbQueries.last['filter'], {'year': 2025});

    await pick(tester, const Key('pdb-county'), '花蓮縣');
    await tapKey(tester, const Key('police-db-query'));
    expect(find.text('少於 3 件'), findsOneWidget);
    expect(find.textContaining('避免指向單一真實事故'), findsOneWidget);

    await pick(tester, const Key('pdb-group'), '縣市');
    await tapKey(tester, const Key('police-db-query'));
    expect(find.textContaining('依縣市分組'), findsOneWidget);
    expect(find.text('1,233（99.9%）'), findsOneWidget);

    backend.policeDbLimited = true;
    await tapKey(tester, const Key('police-db-query'));
    expect(find.text('查詢太頻繁了，請稍候一分鐘再查'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('police-db-attribution')));
    expect(find.textContaining('政府資料開放授權條款 (Open Government Data License)'), findsOneWidget);
  });

  testWidgets('tablet: police db is a side tab', (tester) async {
    await openDataCheckCase(tester, size: tablet);
    expect(find.byKey(const Key('tab-police-db')), findsOneWidget);
    await openDbTab(tester);
    expect(find.byKey(const Key('data-check-1')), findsOneWidget);
  });

  testWidgets('cases without data checks have no police db tab', (tester) async {
    await pumpApp(tester, storedToken: FakeBackend.validToken);
    await tester.tap(find.text('雨夜畫廊').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-investigation')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('briefing-dialog')), findsNothing);
    expect(find.byKey(const Key('tab-police-db')), findsNothing);
  });

  testWidgets('free query from the traffic page (no progress id)', (tester) async {
    final backend = await pumpApp(tester, storedToken: FakeBackend.validToken);
    await tester.tap(find.text('交通檔案'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-police-db')));
    await tester.pumpAndSettle();
    expect(find.byType(PoliceDbScreen), findsOneWidget);
    await tapKey(tester, const Key('police-db-query'));
    expect(find.text('1,234 件'), findsOneWidget);
    expect(backend.policeDbQueries.last.containsKey('progressId'), isFalse);
    await tester.ensureVisible(find.byKey(const Key('police-db-attribution')));
    expect(find.text('內政部警政署 測試資料集'), findsOneWidget);
  });
}
