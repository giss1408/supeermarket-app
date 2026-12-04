import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/sync/refresh_outcome.dart';

import '../../support/fake_http.dart';
import '../../support/offers_harness.dart';

Map<String, dynamic> listed(int id, String from, String to) => {
      'id': id,
      'title': 'Prospectus $id',
      'valid_from': from,
      'valid_to': to,
      'cover_image': null,
      'offer_count': 1,
    };

Map<String, dynamic> flyerList() => {
      'next': null,
      'previous': null,
      'results': [
        listed(3, '2026-11-12', '2026-11-18'),
        listed(2, '2026-11-05', '2026-11-11'),
        listed(1, '2026-10-29', '2026-11-04'),
      ],
    };

/// Flyer 2: the first offer of the sample flyer under new ids.
Map<String, dynamic> nextDetail() {
  final current = fixture('flyers_current') as Map;
  final offer =
      Map<String, dynamic>.from((current['offers'] as List).first as Map)
        ..['id'] = 201
        ..['flyer'] = 2;
  return {
    'id': 2,
    'title': 'Prospectus 2',
    'valid_from': '2026-11-05',
    'valid_to': '2026-11-11',
    'cover_image': null,
    'offers': [offer],
  };
}

Harness withNext() {
  final h = Harness();
  h.http.reply('GET', '/flyers', 200, flyerList());
  h.http.reply('GET', '/flyers/2', 200, nextDetail());
  return h;
}

void main() {
  test('the nearest later flyer is cached beside the current one', () async {
    final h = withNext();
    expect(await h.repo.refreshCurrentFlyer(), isA<Refreshed>());

    expect((await h.repo.watchNextFlyer().first)?.id, 2);
    expect((await h.repo.watchOffers(next: true).first).single.offer.id, 201);
    expect((await h.repo.watchOffers().first).length, 12);
    expect((await h.repo.watchCurrentFlyer().first)?.id, 1);
  });

  test('a failure on the next flyer keeps what was cached', () async {
    final h = withNext();
    await h.repo.refreshCurrentFlyer();
    h.http.on('GET', '/flyers', offline());

    expect(await h.repo.refreshCurrentFlyer(force: true), isA<Refreshed>());

    expect((await h.repo.watchNextFlyer().first)?.id, 2);
    expect((await h.repo.watchOffers(next: true).first).single.offer.id, 201);
  });

  test('a withdrawn next flyer disappears', () async {
    final h = withNext();
    await h.repo.refreshCurrentFlyer();
    h.http.reply('GET', '/flyers', 200, fixture('flyers_list'));

    await h.repo.refreshCurrentFlyer(force: true);

    expect(await h.repo.watchNextFlyer().first, isNull);
    expect(await h.repo.watchOffers(next: true).first, isEmpty);
  });

  test('refreshing the archive does not forget which flyer is next', () async {
    final h = withNext();
    await h.repo.refreshCurrentFlyer();
    await h.repo.refreshArchive();
    expect((await h.repo.watchNextFlyer().first)?.id, 2);
  });
}
