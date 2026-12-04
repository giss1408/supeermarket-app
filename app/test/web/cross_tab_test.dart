@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/web_tabs/cross_tab_factory.dart';

void main() {
  test('two bodies under one lock name never overlap', () async {
    final tabs = createCrossTab();
    final log = <String>[];
    Future<void> body(String who) => tabs.exclusive('x', () async {
          log.add('$who in');
          await Future<void>.delayed(const Duration(milliseconds: 30));
          log.add('$who out');
        });
    await Future.wait([body('a'), body('b')]);
    expect(log, ['a in', 'a out', 'b in', 'b out']);
  });
}
