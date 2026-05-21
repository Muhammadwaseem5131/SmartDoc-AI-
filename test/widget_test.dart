import 'package:flutter_test/flutter_test.dart';
import 'package:smartdoc_ai/main.dart';

void main() {
  test('SmartDocApp can be constructed', () {
    const app = SmartDocApp(showLock: false);
    expect(app, isA<SmartDocApp>());
  });
}
