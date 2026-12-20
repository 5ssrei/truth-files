import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/screens/cases/case_file_screen.dart';
import 'package:truth_files/theme/app_fonts.dart';

import 'app_flow_test.dart' show phone, pumpApp, tablet;
import 'fake_backend.dart';

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  for (final (name, size) in [('手機', phone), ('手機橫向', const Size(844, 390)), ('平板', tablet)]) {
    testWidgets('$name：6 個封存檔案排在可玩案件後面，點了只顯示尚未解密', (tester) async {
      final backend = await pumpApp(tester, size: size, storedToken: FakeBackend.validToken);
      backend.lockedCases = 6;
      await tester.ensureVisible(find.text('案件').last);
      await tester.tap(find.text('案件').last);
      await tester.pumpAndSettle();

      expect(find.text('尚未解密'), findsNWidgets(6));
      expect(find.text('封存摘要3'), findsOneWidget);
      final playable = tester.getTopLeft(find.byKey(const Key('case-TF-001')).last);
      final first = tester.getTopLeft(find.byKey(const Key('case-TF-003')));
      expect(first.dy > playable.dy || first.dx > playable.dx, isTrue);

      final before = backend.requests.length;
      await tester.ensureVisible(find.byKey(const Key('case-TF-008')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('封存案件8'));
      await tester.pumpAndSettle();
      expect(find.text('此檔案尚未解密'), findsOneWidget);
      expect(find.byType(CaseFileScreen), findsNothing);
      expect(backend.requests.length, before, reason: '封存檔案不應呼叫案件 API');

      await tester.tap(find.text('關閉'));
      await tester.pumpAndSettle();
      expect(find.text('此檔案尚未解密'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
