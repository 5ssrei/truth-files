import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/screens/game/investigation_screen.dart';
import 'package:truth_files/screens/guide/game_guide.dart';
import 'package:truth_files/state/guide_prefs.dart';
import 'package:truth_files/theme/app_fonts.dart';

import 'app_flow_test.dart' show pumpApp;
import 'fake_backend.dart';

Future<void> openCaseFile(WidgetTester tester) async {
  await tester.ensureVisible(find.text('雨夜畫廊').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('雨夜畫廊').first);
  await tester.pumpAndSettle();
}

Future<void> tapStart(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('open-investigation')));
  await tester.tap(find.byKey(const Key('open-investigation')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  testWidgets('home has a game guide button that opens the full guide', (tester) async {
    await pumpApp(tester, storedToken: FakeBackend.validToken);
    await tester.ensureVisible(find.byKey(const Key('guide-button')));
    await tester.tap(find.byKey(const Key('guide-button')));
    await tester.pumpAndSettle();
    expect(find.byType(GameGuideScreen), findsOneWidget);
    for (final (title, _) in guideSections) {
      expect(find.textContaining(title), findsWidgets);
    }
  });

  testWidgets('first case start shows the guide once; 返回 cancels; afterwards it is skipped', (tester) async {
    final prefs = MemoryGuidePrefs();
    await pumpApp(tester, storedToken: FakeBackend.validToken, guidePrefs: prefs);
    await openCaseFile(tester);

    await tapStart(tester);
    expect(find.byKey(const Key('briefing-dialog')), findsOneWidget);
    expect(find.text('開始之前：遊戲說明'), findsOneWidget);
    expect(find.byKey(const Key('case-rules')), findsNothing); // 這個案件沒有特別規則
    await tester.tap(find.text('返回'));
    await tester.pumpAndSettle();
    expect(find.byType(InvestigationScreen), findsNothing);
    expect(await prefs.guideSeen(), isFalse);

    await tapStart(tester);
    await tester.tap(find.byKey(const Key('briefing-start')));
    await tester.pumpAndSettle();
    expect(find.byType(InvestigationScreen), findsOneWidget);
    expect(await prefs.guideSeen(), isTrue);

    Navigator.of(tester.element(find.byType(InvestigationScreen))).pop();
    await tester.pumpAndSettle();
    await tapStart(tester);
    expect(find.byKey(const Key('briefing-dialog')), findsNothing);
    expect(find.byType(InvestigationScreen), findsOneWidget);
  });

  testWidgets('a case with data checks shows its special rules together with the guide', (tester) async {
    final prefs = MemoryGuidePrefs();
    final backend = await pumpApp(tester, storedToken: FakeBackend.validToken, guidePrefs: prefs);
    backend.caseDataChecks = 3;
    await openCaseFile(tester);
    await tapStart(tester);
    expect(find.byKey(const Key('case-rules')), findsOneWidget);
    expect(find.textContaining('警政資料庫查證'), findsWidgets);
    expect(find.textContaining('你的任務'), findsOneWidget);
    await tester.tap(find.byKey(const Key('briefing-start')));
    await tester.pumpAndSettle();
    expect(await prefs.caseRulesSeen('TF-001'), isTrue);
  });
}
