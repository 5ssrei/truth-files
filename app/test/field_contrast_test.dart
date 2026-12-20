import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/theme/app_colors.dart';
import 'package:truth_files/theme/app_fonts.dart';

import 'police_db_test.dart' show openDataCheckCase, openDbTab, pick;

/// WCAG 對比值。
double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
}

/// 實際畫到畫面上的文字顏色（不是只看傳入的 style）。
Color renderedColor(WidgetTester tester, Finder text) =>
    tester.renderObject<RenderParagraph>(find.descendant(of: text, matching: find.byType(RichText)).first).text.style!.color!;

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  test('輸入文字與標籤在淺色底上的對比至少 4.5:1', () {
    expect(contrast(AppColors.fieldInk, AppColors.photoFrame), greaterThanOrEqualTo(4.5));
    expect(contrast(AppColors.inkMuted, AppColors.photoFrame), greaterThanOrEqualTo(4.5));
  });

  for (final (name, size) in const [
    ('手機直向', Size(390, 844)),
    ('手機橫向', Size(844, 390)),
    ('平板直向', Size(820, 1180)),
    ('平板橫向', Size(1180, 820)),
  ]) {
    testWidgets('$name：查證答案與查詢條件的文字是深色，沒有溢出', (tester) async {
      await openDataCheckCase(tester, size: size);
      await openDbTab(tester);

      for (final (order, text) in [(1, '15217'), (2, '10.5')]) {
        final input = find.byKey(Key('data-check-input-$order'));
        await tester.ensureVisible(input);
        await tester.enterText(input, text);
        await tester.pump();
        final editable = tester.widget<EditableText>(find.descendant(of: input, matching: find.byType(EditableText)));
        expect(editable.controller.text, text);
        expect(editable.style.color, AppColors.fieldInk);
      }

      await pick(tester, const Key('data-check-choice-3'), '分心駕駛');
      final choice = find.byKey(const Key('data-check-choice-3'));
      expect(renderedColor(tester, find.descendant(of: choice, matching: find.text('分心駕駛'))), AppColors.fieldInk);

      await pick(tester, const Key('pdb-county'), '花蓮縣');
      final county = find.byKey(const Key('pdb-county'));
      expect(renderedColor(tester, find.descendant(of: county, matching: find.text('花蓮縣'))), AppColors.fieldInk);
      expect(tester.takeException(), isNull);
    });
  }
}
