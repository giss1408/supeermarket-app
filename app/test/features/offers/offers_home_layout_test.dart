import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/db/app_database.dart';
import 'package:supermarket_app/features/offers/ui/offer_card.dart';
import 'package:supermarket_app/features/offers/ui/offers_home_screen.dart';

import '../../core/db/test_db.dart';
import '../../support/offers_harness.dart';
import 'next_flyer_test.dart' show flyerList, nextDetail;

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// A tall phone, so that every section is built.
Future<void> open(WidgetTester tester, Harness h) async {
  tester.view.physicalSize = const Size(400, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(h.app(const OffersHomeScreen()));
  await settle(tester);
}

void main() {
  offersTest('counts the days left and has no week switch without a next flyer',
      (tester) async {
    await open(tester, Harness());
    expect(find.text('Se termine dans 6 jours'), findsOneWidget);
    expect(find.text('Semaine prochaine'), findsNothing);
  });

  offersTest('says when it is the last day', (tester) async {
    await open(tester, Harness(start: DateTime.utc(2026, 11, 4, 8)));
    expect(find.text('Dernier jour'), findsOneWidget);
  });

  offersTest('switches to next week and back', (tester) async {
    final h = Harness();
    h.http.reply('GET', '/flyers', 200, flyerList());
    h.http.reply('GET', '/flyers/2', 200, nextDetail());
    await open(tester, h);

    await tester.tap(find.text('Semaine prochaine'));
    await settle(tester);
    expect(find.text('Valable du 5 au 11 nov.'), findsOneWidget);
    expect(find.textContaining('Se termine'), findsNothing);
    // One offer, shown among the top deals and in its category.
    expect(find.byType(OfferCard), findsNWidgets(2));

    await tester.tap(find.text('Cette semaine'));
    await settle(tester);
    expect(find.text('Valable du 29 oct. au 4 nov.'), findsOneWidget);
  });

  offersTest('top deals and category sections give way to a filtered grid',
      (tester) async {
    await open(tester, Harness());
    expect(find.text('Meilleures remises'), findsOneWidget);
    // A chip and a section title.
    expect(find.text('Fruits et légumes'), findsNWidgets(2));
    expect(find.text('Boissons'), findsNWidgets(2));

    await tester.tap(find.widgetWithText(ChoiceChip, 'Fruits et légumes'));
    await settle(tester);
    expect(find.text('Meilleures remises'), findsNothing);
    expect(find.byType(OfferCard), findsNWidgets(2));
  });

  offersTest('shortcuts lead to the card and the lists', (tester) async {
    await open(tester, Harness());
    expect(find.text('Magasins'), findsOneWidget);
    expect(find.textContaining('Ouvert'), findsNothing);

    await tester.tap(find.text('Mes listes'));
    await settle(tester);
    expect(find.text('LISTS-PAGE'), findsOneWidget);
  });

  offersTest('the only store shows whether it is open', (tester) async {
    // Thursday 08:00, open from 07:00 to 21:00.
    final h = Harness(start: DateTime(2026, 10, 29, 8));
    await tester.runAsync(
      () => h.db.storesDao.upsertStoreWithHours(store(1), const [
        OpeningHoursRow(
            storeId: 1, weekday: 3, opens: '07:00', closes: '21:00'),
      ]),
    );
    // Keep the cached store: the refresh fails offline.
    h.http.reply('GET', '/stores', 500, <String, Object>{});
    await open(tester, h);
    expect(find.text('Magasin 1 · Ouvert'), findsOneWidget);
  });
}
