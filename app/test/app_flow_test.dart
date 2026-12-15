import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/api/api_client.dart';
import 'package:truth_files/app.dart';
import 'package:truth_files/screens/shell/home_shell.dart';
import 'package:truth_files/state/guide_prefs.dart';
import 'package:truth_files/state/token_storage.dart';
import 'package:truth_files/theme/app_fonts.dart';
import 'package:truth_files/widgets/desk_nav.dart';
import 'package:truth_files/widgets/polaroid.dart';

import 'fake_backend.dart';

const phone = Size(390, 844);
const tablet = Size(1194, 834);

/// guidePrefs 預設「已看過遊戲說明」，既有流程測試不會被說明視窗擋住；說明本身另有測試。
Future<FakeBackend> pumpApp(WidgetTester tester, {Size size = phone, String? storedToken, GuidePrefs? guidePrefs}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = FakeBackend();
  // 先卸載前一個 APP，避免同一個測試裡重複呼叫時沿用舊的狀態與畫面堆疊
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(TruthFilesApp(
    api: ApiClient(baseUrl: 'http://test/api', client: backend.client),
    storage: MemoryTokenStorage(storedToken),
    prefs: guidePrefs ?? MemoryGuidePrefs(guideSeen: true),
  ));
  await tester.pumpAndSettle();
  return backend;
}

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  testWidgets('shows login when not signed in; validates empty form', (tester) async {
    await pumpApp(tester);
    expect(find.text('偵探登入'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
    expect(find.text('請輸入帳號或 Email'), findsOneWidget);
    expect(find.text('請輸入密碼'), findsOneWidget);
  });

  testWidgets('wrong password shows backend error on sticky note', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('login-username')), 'holmes');
    await tester.enterText(find.byKey(const Key('login-password')), 'wrong-pass');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('帳號或密碼錯誤'), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
  });

  testWidgets('login → home with cases from API → logout', (tester) async {
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('login-username')), 'holmes');
    await tester.enterText(find.byKey(const Key('login-password')), 'password123');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.text('歡迎回來，福爾摩斯'), findsOneWidget);
    expect(find.text('雨夜畫廊'), findsWidgets);

    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('logout')));
    await tester.tap(find.byKey(const Key('logout')));
    await tester.pumpAndSettle();
    expect(find.text('偵探登入'), findsOneWidget);
  });

  testWidgets('register validates fields then signs in', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('go-register')));
    await tester.pumpAndSettle();
    expect(find.text('新偵探登記'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('reg-username')), 'a!');
    await tester.enterText(find.byKey(const Key('reg-email')), 'bad');
    await tester.enterText(find.byKey(const Key('reg-password')), 'short');
    await tester.enterText(find.byKey(const Key('reg-confirm')), 'different');
    await tester.ensureVisible(find.byKey(const Key('register-submit')));
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pump();
    expect(find.text('帳號需 3～50 個字元'), findsOneWidget);
    expect(find.text('Email 格式不正確'), findsOneWidget);
    expect(find.text('請輸入偵探名稱'), findsOneWidget);
    expect(find.text('密碼需 8～72 個字元'), findsOneWidget);
    expect(find.text('兩次輸入的密碼不一致'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('reg-username')), 'watson');
    await tester.enterText(find.byKey(const Key('reg-email')), 'watson@example.com');
    await tester.enterText(find.byKey(const Key('reg-display')), '華生');
    await tester.enterText(find.byKey(const Key('reg-password')), 'password123');
    await tester.enterText(find.byKey(const Key('reg-confirm')), 'password123');
    await tester.ensureVisible(find.byKey(const Key('register-submit')));
    await tester.tap(find.byKey(const Key('register-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.text('歡迎回來，華生'), findsOneWidget);
  });

  testWidgets('stored token restores session on startup', (tester) async {
    await pumpApp(tester, storedToken: FakeBackend.validToken);
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('phone uses bottom nav bar, tablet uses side rail', (tester) async {
    await pumpApp(tester, size: phone, storedToken: FakeBackend.validToken);
    expect(find.byType(DeskNavBar), findsOneWidget);
    expect(find.byType(DeskNavRail), findsNothing);

    await pumpApp(tester, size: tablet, storedToken: FakeBackend.validToken);
    expect(find.byType(DeskNavRail), findsOneWidget);
    expect(find.byType(DeskNavBar), findsNothing);
  });

  testWidgets('case file shows suspects and the victim photo as polaroids (phone & tablet, no overflow)', (tester) async {
    for (final size in [phone, tablet]) {
      await pumpApp(tester, size: size, storedToken: FakeBackend.validToken);
      await tester.tap(find.text('雨夜畫廊').first);
      await tester.pumpAndSettle();
      expect(find.text('未結案'), findsWidgets);
      // 4 名嫌疑犯（假後端沒有給頭像 → 佔位圖）＋1 張死者照片（TF-001 已有正式圖 c001_victim.webp）
      expect(find.byType(Polaroid), findsNWidgets(5));
      expect(find.byType(PlaceholderPortrait), findsNWidgets(4));
      expect(
          find.byWidgetPredicate((w) =>
              w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == 'assets/characters/c001_victim.webp'),
          findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('login page fits phone and tablet without overflow', (tester) async {
    for (final size in [phone, const Size(360, 640), tablet, const Size(834, 1194)]) {
      await pumpApp(tester, size: size);
      expect(find.text('偵探登入'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'overflow at $size');
    }
  });
}
