import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/db/daos/public_dao.dart';
import 'package:supermarket_app/core/money/xof.dart';
import 'package:supermarket_app/core/theme/app_theme.dart';
import 'package:supermarket_app/core/theme/brand.dart';
import 'package:supermarket_app/core/util/clock.dart';
import 'package:supermarket_app/features/offers/ui/offer_card.dart';
import 'package:supermarket_app/features/offers/ui/offer_detail_sheet.dart';

import '../../core/db/test_db.dart';

OfferWithProduct item({String? oldPrice, String badge = '', String? from}) =>
    OfferWithProduct(
      offer: offer(1, flyerId: 1, productId: 1, badge: badge).copyWith(
        price: '750.00',
        oldPrice: Value(oldPrice),
        validFrom: Value(from),
      ),
      product: product(1).copyWith(
        sizeQuantity: const Value('500.000'),
        sizeUnit: 'g',
      ),
    );

Widget host(Widget child, {double textScale = 1}) => ProviderScope(
      overrides: [
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 10, 29, 8)),
      ],
      child: MaterialApp(
        theme: lightTheme(Brand.neutral),
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: c!,
        ),
        home: Scaffold(body: Center(child: child)),
      ),
    );

/// The grid widens its cards as the text grows: 150 at normal size, a single
/// 288 column on a 320dp phone at double size.
Widget card(OfferWithProduct i, {double scale = 1}) => host(
      Builder(
        builder: (context) {
          final width = scale > 1 ? 288.0 : 150.0;
          return SingleChildScrollView(
            child: SizedBox(
              width: width,
              height:
                  OfferCard.heightFor(width, MediaQuery.textScalerOf(context)),
              child: OfferCard(item: i, onTap: () {}),
            ),
          );
        },
      ),
      textScale: scale,
    );

void main() {
  testWidgets('card shows the discount and the price per kilogram',
      (tester) async {
    await tester.pumpWidget(card(item(oldPrice: '1000.00')));
    expect(find.text('-25\u00a0%'), findsOneWidget);
    expect(find.text('${formatXof('1500')} / kg'), findsOneWidget);
    expect(find.textContaining('Dès'), findsNothing);
  });

  testWidgets('a badge that already gives a percentage is not doubled',
      (tester) async {
    await tester.pumpWidget(card(item(oldPrice: '1000.00', badge: '-25%')));
    expect(find.text('-25%'), findsOneWidget);
    expect(find.text('-25\u00a0%'), findsNothing);
  });

  testWidgets('an offer that has not started says from when', (tester) async {
    await tester.pumpWidget(card(item(from: '2026-11-05')));
    expect(find.text('Dès le 5 nov.'), findsOneWidget);
  });

  testWidgets('a full card does not overflow with large text', (tester) async {
    await tester.pumpWidget(
      card(
        item(oldPrice: '1000.00', badge: 'Meilleur prix', from: '2026-11-05'),
        scale: 2,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail sheet shows the discount and the unit price',
      (tester) async {
    await tester.pumpWidget(
      host(OfferDetailSheet(item: item(oldPrice: '1000.00'))),
    );
    expect(find.text('-25\u00a0%'), findsOneWidget);
    expect(find.text('${formatXof('1500')} / kg'), findsOneWidget);
  });
}
