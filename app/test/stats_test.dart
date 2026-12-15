import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/models/stats_models.dart';
import 'package:truth_files/screens/stats/traffic_stats_screen.dart';
import 'package:truth_files/theme/app_fonts.dart';

import 'app_flow_test.dart' show phone, pumpApp, tablet;
import 'fake_backend.dart';

Future<FakeBackend> openStats(WidgetTester tester, {Size size = phone, void Function(FakeBackend)? before}) async {
  final backend = await pumpApp(tester, size: size, storedToken: FakeBackend.validToken);
  before?.call(backend);
  await tester.tap(find.text('交通檔案'));
  await tester.pumpAndSettle();
  return backend;
}

void main() {
  setUp(() => AppFonts.useGoogleFonts = false);

  test('groupDigits adds thousands separators', () {
    expect(groupDigits(403393), '403,393');
    expect(groupDigits(999), '999');
    expect(groupDigits(1000000), '1,000,000');
  });

  testWidgets('phone: traffic stats show totals, charts and the attribution', (tester) async {
    await openStats(tester);
    expect(find.text('交通事故檔案'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('stat-total')), matching: find.text('1,234')), findsOneWidget);
    expect(find.text('1,230'), findsOneWidget); // A2
    expect(find.text('1,501'), findsOneWidget); // 受傷 1 + 1500
    expect(find.byKey(const Key('hour-chart')), findsOneWidget);
    expect(find.text('最多：17 時（200 件）'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('traffic-attribution')), 300,
        scrollable: find.descendant(of: find.byType(TrafficStatsScreen), matching: find.byType(Scrollable)).first);
    expect(find.text('測試肇因甲'), findsOneWidget);
    expect(find.text('內政部警政署 測試資料集'), findsOneWidget);
    expect(find.textContaining('政府資料開放授權條款 (Open Government Data License)'), findsOneWidget);
    expect(find.text('資料集網址：https://data.gov.tw/dataset/0'), findsOneWidget);
  });

  testWidgets('tablet: counties and causes side by side', (tester) async {
    await openStats(tester, size: tablet);
    final county = tester.getTopLeft(find.byKey(const Key('county-chart')));
    final cause = tester.getTopLeft(find.byKey(const Key('cause-chart')));
    expect(county.dy, cause.dy);
    expect(cause.dx, greaterThan(county.dx));
  });

  testWidgets('stats error shows retry', (tester) async {
    final backend = await openStats(tester, before: (b) => b.statsDown = true);
    expect(find.text('統計暫時無法使用'), findsOneWidget);
    backend.statsDown = false;
    await tester.tap(find.text('重試'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('stat-total')), findsOneWidget);
  });
}
