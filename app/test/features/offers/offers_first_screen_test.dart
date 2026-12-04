import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/money/xof.dart';
import 'package:supermarket_app/features/offers/ui/offers_home_screen.dart';

import '../../support/offers_harness.dart';
import 'next_flyer_test.dart' show flyerList, nextDetail;

/// With the real font: the default test font is far wider and wraps lines.
Future<void> _loadFont() async {
  final loader = FontLoader('Inter');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(rootBundle.load('assets/fonts/Inter-$w.ttf'));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadFont);

  offersTest('a deal and its price show without scrolling on a small phone',
      (tester) async {
    // What is left of a 360 x 740 screen once the bottom bar is taken off.
    tester.view.physicalSize = const Size(360, 680);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = Harness();
    h.http.reply('GET', '/flyers', 200, flyerList());
    h.http.reply('GET', '/flyers/2', 200, nextDetail());
    await tester.pumpWidget(h.app(const OffersHomeScreen()));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // The biggest discount of the sample flyer is the rice.
    final price = find.text(formatXof('5500.00'));
    expect(price, findsWidgets);
    expect(tester.getBottomLeft(price.first).dy, lessThan(680));
  });
}
