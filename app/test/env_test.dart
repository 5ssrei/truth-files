import 'package:flutter_test/flutter_test.dart';
import 'package:truth_files/config/env.dart';

void main() {
  test('relative /api uses the page origin (tablet on the LAN)', () {
    expect(Env.resolve('/api', Uri.parse('http://192.168.1.20:8088/')), 'http://192.168.1.20:8088/api');
    expect(Env.resolve('/api', Uri.parse('http://localhost:8088/#/cases')), 'http://localhost:8088/api');
  });

  test('absolute URLs are kept; non-http pages fall back to localhost:8080', () {
    expect(Env.resolve('http://localhost:8080/api', Uri.parse('http://localhost:5174/')), 'http://localhost:8080/api');
    expect(Env.resolve('/api', Uri.parse('file:///app/')), 'http://localhost:8080/api');
  });
}
