import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:truth_files/screens/game/investigation_screen.dart';
import 'package:truth_files/screens/game/result_screen.dart';
import 'package:truth_files/state/game_controller.dart';
import 'package:truth_files/theme/app_fonts.dart';
import 'package:truth_files/widgets/cork_board.dart';
import 'package:truth_files/widgets/scene_card.dart';

import 'app_flow_test.dart' show pumpApp, phone, tablet;
import 'fake_backend.dart';

/// 從首頁進入案件 → 開始調查。
Future<FakeBackend> openInvestigation(WidgetTester tester, {Size size = phone}) async {
  final backend = await pumpApp(tester, size: size, storedToken: FakeBackend.validToken);
  // 小螢幕上案件資料夾可能在可視範圍外，先捲動到畫面內
  await tester.ensureVisible(find.text('雨夜畫廊').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('雨夜畫廊').first);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('open-investigation')));
  await tester.tap(find.byKey(const Key('open-investigation')));
  await tester.pumpAndSettle();
  expect(find.byType(InvestigationScreen), findsOneWidget);
  return backend;
}

Future<void> search(WidgetTester tester, String location) async {
  final card = find.byKey(Key('scene-$location'));
  await tester.ensureVisible(card);
  await tester.tap(find.descendant(of: card, matching: find.text('搜查')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('收進證據背包'));
  await tester.pumpAndSettle();
}

Future<void> accuse(WidgetTester tester, int suspectId) async {
  await tester.tap(find.byKey(const Key('accuse-button')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(Key('accuse-$suspectId')));
  await tester.tap(find.byKey(Key('accuse-$suspectId')));
  await tester.pump();
  await tester.ensureVisible(find.byKey(const Key('accuse-submit')));
  await tester.tap(find.byKey(const Key('accuse-submit')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('accuse-confirm')));
  await tester.pumpAndSettle();
}

GameController controllerOf(WidgetTester tester) =>
    Provider.of<GameController>(tester.element(find.byType(CorkBoard, skipOffstage: false).first), listen: false);

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  testWidgets('search a location shows found evidence and fills the bag', (tester) async {
    final backend = await openInvestigation(tester);
    expect(find.byType(SceneCard), findsNWidgets(2));
    final card = find.byKey(const Key('scene-畫廊大廳'));
    await tester.tap(find.descendant(of: card, matching: find.text('搜查')));
    await tester.pumpAndSettle();
    expect(find.text('發現 2 件新證據！'), findsOneWidget);
    await tester.tap(find.text('收進證據背包'));
    await tester.pumpAndSettle();
    expect(backend.collected, {101, 102});
    expect(find.text('證據 2/3'), findsOneWidget); // 分頁標題
    expect(find.descendant(of: card, matching: find.text('已搜查')), findsOneWidget);
  });

  testWidgets('hint asks for confirmation then shows the hint', (tester) async {
    final backend = await openInvestigation(tester);
    await tester.tap(find.byKey(const Key('hint-button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('扣 50 分'), findsOneWidget);
    await tester.tap(find.byKey(const Key('hint-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('提示一：看看地板。'), findsOneWidget);
    expect(backend.hintsUsed, 1);
    await tester.tap(find.text('記下了'));
    await tester.pumpAndSettle();
    expect(find.text('提示 1'), findsOneWidget);
  });

  testWidgets('cork board: select evidence then suspect to add and remove a red string', (tester) async {
    await openInvestigation(tester);
    await search(tester, '畫廊大廳');
    await tester.tap(find.text('線索牆'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('沾泥鞋印'));
    await tester.pump();
    expect(find.text('已選取證據，請點一位嫌疑犯。'), findsOneWidget);
    await tester.tap(find.text('嫌疑人2').last);
    await tester.pump();
    expect(controllerOf(tester).links, {(evidenceId: 101, suspectId: 12)});

    await tester.tap(find.text('沾泥鞋印'));
    await tester.tap(find.text('嫌疑人2').last);
    await tester.pump();
    expect(controllerOf(tester).links, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('wrong accusation keeps case open; right one shows solved result with breakdown', (tester) async {
    await openInvestigation(tester);
    await search(tester, '畫廊大廳');
    await search(tester, '辦公室');

    await accuse(tester, 11);
    expect(find.byKey(const Key('accuse-message')), findsOneWidget);
    expect(find.textContaining('還剩 2 次機會'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('accuse-12')));
    await tester.tap(find.byKey(const Key('accuse-12')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('accuse-submit')));
    await tester.tap(find.byKey(const Key('accuse-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('accuse-confirm')));
    await tester.pumpAndSettle();

    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('案件終結'), findsOneWidget);
    expect(find.text('破案推理說明'), findsOneWidget);
    // 500 + 3 件 × 100 − 錯誤 1 次 × 100 = 700
    expect(find.text('700'), findsOneWidget);
    expect(find.text('+300'), findsOneWidget);
    expect(find.text('−100'), findsOneWidget);
  });

  testWidgets('three wrong accusations → failed result without revealing the answer', (tester) async {
    await openInvestigation(tester);
    for (final s in [11, 13]) {
      await accuse(tester, s);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    await accuse(tester, 14);
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('未破案'), findsOneWidget);
    expect(find.text('破案推理說明'), findsNothing);
    expect(find.text('動機說明'), findsNothing);
  });

  testWidgets('tablet shows scenes, bag and cork board side by side without overflow', (tester) async {
    await openInvestigation(tester, size: tablet);
    expect(find.byKey(const Key('side-tabs')), findsOneWidget); // 平板：左欄分頁，右側線索牆常駐
    expect(find.byType(SceneCard), findsNWidgets(2));
    expect(find.byType(CorkBoard), findsOneWidget);
    await search(tester, '辦公室');
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone layouts have no overflow (360 and 390 wide)', (tester) async {
    for (final size in [const Size(360, 640), phone]) {
      await openInvestigation(tester, size: size);
      await search(tester, '畫廊大廳');
      await tester.tap(find.text('線索牆'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'overflow at $size');
    }
  });
}
