import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/theme/app_fonts.dart';
import 'package:truth_files/theme/app_theme.dart';
import 'package:truth_files/widgets/buttons.dart';
import 'package:truth_files/widgets/desk_nav.dart';
import 'package:truth_files/widgets/evidence_slot.dart';
import 'package:truth_files/widgets/paper_card.dart';
import 'package:truth_files/widgets/polaroid.dart';
import 'package:truth_files/widgets/stamp.dart';
import 'package:truth_files/widgets/sticky_note.dart';

Widget _wrap(Widget child) => MaterialApp(theme: AppTheme.build(), home: Scaffold(body: Center(child: child)));

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  testWidgets('PaperCard renders child with tape', (tester) async {
    await tester.pumpWidget(_wrap(const PaperCard(tape: true, child: Text('檔案內容'))));
    expect(find.text('檔案內容'), findsOneWidget);
  });

  testWidgets('Polaroid shows placeholder when image is missing', (tester) async {
    await tester.pumpWidget(_wrap(const Polaroid(name: '嫌疑人甲', caption: '策展人')));
    expect(find.text('嫌疑人甲'), findsOneWidget);
    expect(find.byType(PlaceholderPortrait), findsOneWidget);
  });

  testWidgets('Polaroid falls back to placeholder when asset does not exist', (tester) async {
    await tester.pumpWidget(_wrap(const Polaroid(name: 'X', imageAsset: 'assets/characters/missing.webp')));
    await tester.pumpAndSettle();
    expect(find.byType(PlaceholderPortrait), findsOneWidget);
  });

  testWidgets('Stamp animates in and shows text', (tester) async {
    await tester.pumpWidget(_wrap(const Stamp(text: '未結案')));
    await tester.pumpAndSettle();
    expect(find.text('未結案'), findsOneWidget);
  });

  testWidgets('StickyNote yellow and pink', (tester) async {
    await tester.pumpWidget(_wrap(const Column(children: [StickyNote(text: '黃'), StickyNote.pink(text: '粉')])));
    expect(find.text('黃'), findsOneWidget);
    expect(find.text('粉'), findsOneWidget);
  });

  testWidgets('buttons meet 44×44 touch target and fire', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(Column(mainAxisSize: MainAxisSize.min, children: [
      RedButton(label: '紅', onPressed: () => taps++),
      GoldButton(label: '金', onPressed: () => taps++),
      FileOutlineButton(label: '框', onPressed: () => taps++),
    ])));
    for (final label in ['紅', '金', '框']) {
      final size = tester.getSize(find.ancestor(of: find.text(label), matching: find.byType(InkWell)));
      expect(size.height, greaterThanOrEqualTo(kMinTouch));
      expect(size.width, greaterThanOrEqualTo(kMinTouch));
      await tester.tap(find.text(label));
    }
    expect(taps, 3);
  });

  testWidgets('disabled and loading buttons do not fire', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_wrap(RedButton(label: '送出', loading: true, onPressed: () => taps++)));
    await tester.tap(find.byType(RedButton));
    expect(taps, 0);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('DeskNavBar reports selection', (tester) async {
    int? selected;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(bottomNavigationBar: DeskNavBar(selectedIndex: 0, onSelected: (i) => selected = i)),
    ));
    await tester.tap(find.text('排行榜'));
    expect(selected, 2);
  });

  testWidgets('EvidenceSlot empty and filled', (tester) async {
    await tester.pumpWidget(_wrap(const Row(mainAxisSize: MainAxisSize.min, children: [EvidenceSlot(), EvidenceSlot(label: '鞋印')])));
    expect(find.text('鞋印'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}
