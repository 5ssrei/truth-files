import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/theme/app_fonts.dart';
import 'package:truth_files/widgets/cork_board.dart';
import 'package:truth_files/widgets/polaroid.dart';

import 'app_flow_test.dart' show phone, tablet;
import 'fake_backend.dart';
import 'game_flow_test.dart' show controllerOf, openInvestigation, search;

const boot = Key('note-101'); // 沾泥鞋印
const banner = Key('linking-banner');
const link = (evidenceId: 101, suspectId: 12);

Finder suspect(String name) =>
    find.descendant(of: find.byType(CorkBoard), matching: find.widgetWithText(Polaroid, name));

/// 進入案件、搜查大廳、開啟線索牆。平板的線索牆固定在右側。
Future<FakeBackend> openBoard(WidgetTester tester, Size size) async {
  final backend = await openInvestigation(tester, size: size);
  await search(tester, '畫廊大廳');
  if (size != tablet) {
    await tester.tap(find.text('線索牆'));
    await tester.pumpAndSettle();
  }
  return backend;
}

/// 超過雙擊判斷時間，確定為單擊。
Future<void> settleSingleTap(WidgetTester tester) async {
  await tester.pump(CorkBoard.doubleTapWindow + const Duration(milliseconds: 20));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  for (final (name, size, kind) in [
    ('電腦滑鼠', tablet, PointerDeviceKind.mouse),
    ('平板觸控', tablet, PointerDeviceKind.touch),
    ('手機觸控', phone, PointerDeviceKind.touch),
  ]) {
    testWidgets('$name：單擊連線、再做一次取消，並存到後端', (tester) async {
      final backend = await openBoard(tester, size);
      for (final expected in [true, false]) {
        await tester.tap(find.byKey(boot), kind: kind);
        await settleSingleTap(tester);
        expect(find.byKey(banner), findsOneWidget);
        expect(find.textContaining('連線中：沾泥鞋印'), findsOneWidget);
        await tester.tap(suspect('嫌疑人2'), kind: kind);
        await tester.pumpAndSettle();
        expect(controllerOf(tester).links, expected ? {link} : isEmpty);
        expect(backend.boardLinks, expected ? {(101, 12)} : isEmpty);
        expect(find.byKey(banner), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('$name：雙擊只開啟詳情，不會進入連線模式', (tester) async {
      await openBoard(tester, size);
      await tester.tap(find.byKey(boot), kind: kind);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(banner), findsNothing); // 等第二下的期間不會先觸發連線
      await tester.tap(find.byKey(boot), kind: kind);
      await tester.pumpAndSettle();
      expect(find.text('大廳地板上的鞋印。'), findsOneWidget);
      await tester.tap(find.text('關閉'));
      await settleSingleTap(tester);
      expect(find.byKey(banner), findsNothing);
      expect(controllerOf(tester).links, isEmpty);
    });
  }

  testWidgets('點便利貼後馬上點嫌疑犯（不等 0.3 秒）也能連線', (tester) async {
    await openBoard(tester, tablet);
    await tester.tap(find.byKey(boot));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(suspect('嫌疑人2'));
    await settleSingleTap(tester);
    expect(controllerOf(tester).links, {link});
    expect(find.byKey(banner), findsNothing);
  });

  testWidgets('直接點紅線可取消；點空白處不會', (tester) async {
    final backend = await openBoard(tester, tablet);
    await controllerOf(tester).toggleLink(link);
    await tester.pumpAndSettle();
    expect(backend.boardLinks, {(101, 12)});

    final board = tester.getRect(find.byType(CorkBoard));
    await tester.tapAt(board.bottomRight - const Offset(14, 14));
    await tester.pumpAndSettle();
    expect(controllerOf(tester).links, {link});

    // 便利貼上緣與照片下緣之間的空白處，線會經過這裡
    final note = tester.getRect(find.byKey(boot)), photo = tester.getRect(suspect('嫌疑人2'));
    final a = Offset(note.center.dx, note.top + 6), b = Offset(photo.center.dx, photo.top + 8 + (photo.width - 16) / 2);
    final control = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 + 18);
    Offset at(double t) => a * ((1 - t) * (1 - t)) + control * (2 * t * (1 - t)) + b * (t * t);
    final gapY = (note.top + photo.bottom) / 2;
    final t = [for (var i = 0; i <= 200; i++) i / 200]
        .reduce((x, y) => (at(x).dy - gapY).abs() < (at(y).dy - gapY).abs() ? x : y);
    await tester.tapAt(at(t));
    await tester.pumpAndSettle();
    expect(controllerOf(tester).links, isEmpty);
    expect(backend.boardLinks, isEmpty);
  });

  testWidgets('取消鈕離開連線模式', (tester) async {
    await openBoard(tester, phone);
    await tester.tap(find.byKey(boot));
    await settleSingleTap(tester);
    await tester.tap(find.byKey(const Key('linking-cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(banner), findsNothing);
    expect(controllerOf(tester).links, isEmpty);
  });

  testWidgets('儲存失敗時還原紅線並提示', (tester) async {
    final backend = await openBoard(tester, tablet);
    backend.boardLinksDown = true;
    await tester.tap(find.byKey(boot));
    await settleSingleTap(tester);
    await tester.tap(suspect('嫌疑人2'));
    await tester.pumpAndSettle();
    expect(controllerOf(tester).links, isEmpty);
    expect(find.textContaining('紅線沒有儲存'), findsOneWidget);
  });

  testWidgets('重新進入案件後紅線仍在', (tester) async {
    final backend = await openBoard(tester, tablet);
    await controllerOf(tester).toggleLink(link);
    await controllerOf(tester).load();
    await tester.pumpAndSettle();
    expect(backend.boardLinks, {(101, 12)});
    expect(controllerOf(tester).links, {link});
  });
}
