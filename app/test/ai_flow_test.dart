import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/screens/game/interrogation_screen.dart';
import 'package:truth_files/theme/app_fonts.dart';
import 'package:truth_files/widgets/buttons.dart';

import 'app_flow_test.dart' show tablet;
import 'game_flow_test.dart' show openInvestigation, search;

/// 開啟「審問」分頁並進入嫌疑人 1（caseSuspectId 11）的審問室。
Future<void> openInterrogation(WidgetTester tester, {int suspectId = 11, bool phoneTabs = true}) async {
  if (phoneTabs) {
    await tester.tap(find.text('審問'));
    await tester.pumpAndSettle();
  }
  final photo = find.byKey(Key('interrogate-$suspectId'));
  await tester.scrollUntilVisible(photo, 200,
      scrollable: find.ancestor(of: photo, matching: find.byType(Scrollable)).first);
  await tester.pumpAndSettle();
  await tester.tap(photo);
  await tester.pumpAndSettle();
  expect(find.byType(InterrogationScreen), findsOneWidget);
}

Future<void> ask(WidgetTester tester, String q) async {
  await tester.enterText(find.byKey(const Key('question-input')), q);
  await tester.tap(find.byKey(const Key('send-question')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  testWidgets('ask a suspect a question and see the reply and remaining questions', (tester) async {
    final backend = await openInvestigation(tester);
    await openInterrogation(tester);
    expect(find.text('剩 3 題'), findsOneWidget);
    await ask(tester, '你昨晚在哪裡？');
    expect(find.text('你昨晚在哪裡？'), findsOneWidget);
    expect(find.text('我那晚一直在家。'), findsOneWidget);
    expect(find.text('剩 2 題'), findsOneWidget);
    expect(backend.dialogues[11], hasLength(2));
    // 請求只送到後端，APP 端不帶任何 AI Key
    final req = backend.requests.lastWhere((r) => r.url.path.endsWith('/dialogue'));
    expect(req.headers.keys.map((k) => k.toLowerCase()), isNot(contains('x-goog-api-key')));
  });

  testWidgets('present collected evidence while asking', (tester) async {
    await openInvestigation(tester);
    await search(tester, '畫廊大廳');
    await openInterrogation(tester);
    await tester.tap(find.byKey(const Key('present-evidence')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('present-103')), findsNothing); // 尚未取得的不能出示
    await tester.tap(find.byKey(const Key('present-101')));
    await tester.pumpAndSettle();
    expect(find.text('出示：沾泥鞋印'), findsOneWidget);
    await ask(tester, '這是你的鞋印嗎？');
    expect(find.text('〔出示證據：沾泥鞋印〕這是你的鞋印嗎？'), findsOneWidget);
    expect(find.text('那個……沾泥鞋印我不清楚。'), findsOneWidget);
    expect(find.byKey(const Key('presenting-chip')), findsNothing);
  });

  testWidgets('history is kept when reopening and the limit disables the input', (tester) async {
    final backend = await openInvestigation(tester);
    backend.questionLimit = 2;
    await openInterrogation(tester);
    await ask(tester, '第一題');
    await ask(tester, '第二題');
    expect(find.text('對這位嫌疑犯的提問次數已用完。'), findsOneWidget);
    expect(find.byKey(const Key('question-input')), findsNothing);

    Navigator.of(tester.element(find.byType(InterrogationScreen))).pop();
    await tester.pumpAndSettle();
    await openInterrogation(tester, phoneTabs: false);
    expect(find.text('第一題'), findsOneWidget);
    expect(find.text('第二題'), findsOneWidget);
    expect(find.text('剩 0 題'), findsOneWidget);
  });

  testWidgets('AI outage shows a message and keeps the typed question', (tester) async {
    final backend = await openInvestigation(tester);
    backend.aiDown = true;
    await openInterrogation(tester);
    await ask(tester, '你在哪？');
    expect(find.text('AI 暫時無法使用，請稍後再試'), findsOneWidget);
    expect(find.text('剩 3 題'), findsOneWidget);
    final field = tester.widget<TextField>(find.byKey(const Key('question-input')));
    expect(field.controller!.text, '你在哪？');
  });

  testWidgets('AI evidence analysis: pick 2 items, get result, count goes down', (tester) async {
    final backend = await openInvestigation(tester);
    await tester.tap(find.text('證據 0/3'));
    await tester.pumpAndSettle();
    expect(tester.widget<GoldButton>(find.byKey(const Key('analysis-button'))).onPressed, isNull); // 證據不足 2 件時不能分析

    await tester.tap(find.text('現場調查'));
    await tester.pumpAndSettle();
    await search(tester, '畫廊大廳');
    await tester.tap(find.text('證據 2/3'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('analysis-button')));
    await tester.pumpAndSettle();
    expect(find.text('不扣分・本案還可分析 2 次'), findsOneWidget);
    await tester.tap(find.byKey(const Key('analyze-101')));
    await tester.tap(find.byKey(const Key('analyze-102')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('analyze-submit')));
    await tester.pumpAndSettle();
    expect(find.text('鞋印與相框的位置互相矛盾。'), findsOneWidget);
    expect(find.text('不扣分・本案還可分析 1 次'), findsOneWidget);
    expect(backend.analysesLeft, 1);
  });

  testWidgets('tablet: interrogation section in the side panel, chat fits without overflow', (tester) async {
    await openInvestigation(tester, size: tablet);
    expect(find.text('審問'), findsOneWidget); // 左欄分頁，不必捲動就看得到
    await openInterrogation(tester);
    await ask(tester, '你好');
    expect(tester.takeException(), isNull);
  });

  testWidgets('phone 360 wide: four tabs and the interrogation room do not overflow', (tester) async {
    await openInvestigation(tester, size: const Size(360, 640));
    await openInterrogation(tester);
    await ask(tester, '一個比較長一點的問題，看看會不會擠爆畫面？');
    expect(tester.takeException(), isNull);
  });
}
