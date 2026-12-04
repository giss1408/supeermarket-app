import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/auth/session.dart';
import 'package:supermarket_app/core/web_tabs/cross_tab.dart';
import 'package:supermarket_app/core/web_tabs/cross_tab_factory.dart';

import '../support/auth_harness.dart';
import '../support/fake_cross_tab.dart';
import '../support/fake_http.dart';
import '../support/in_memory_token_store.dart';
import '../support/sync_harness.dart';

const one = SessionUser(id: '1', email: 'u1@example.ci', name: 'Client');

/// A tab signed in as user 1; every tab of the test shares [store] and [browser].
Future<(AuthHarness, FakeCrossTab)> tab(
    InMemoryTokenStore store, SharedBrowser browser) async {
  final tabs = FakeCrossTab(browser);
  final h = createAuthModeHarness(
    sharedStore: store,
    overrides: [crossTabProvider.overrideWithValue(tabs)],
  );
  await h.session.restore();
  return (h, tabs);
}

void main() {
  test('two tabs renewing together never reuse a refresh token', () async {
    final store = InMemoryTokenStore(refresh: 'r0', user: one);
    final browser = SharedBrowser();
    final presented = <String>[];
    var issued = 0;
    final (a, _) = await tab(store, browser);
    final (b, _) = await tab(store, browser);
    for (final h in [a, b]) {
      h.http.on('POST', '/v1/refresh', (o, _) async {
        final token = RegExp(r'"refresh_token":"([^"]+)"')
            .firstMatch(o.data as String)!
            .group(1)!;
        final reused = presented.contains(token);
        presented.add(token);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        if (reused) return FakeResponse(401);
        issued++;
        return FakeResponse(
            200, {'access_token': 'a$issued', 'refresh_token': 'r$issued'});
      });
      h.http.on(
          'GET',
          '/api/v1/me/card',
          (o, _) => o.headers['Authorization'] == null
              ? FakeResponse(401)
              : FakeResponse(200, {'ok': true}));
    }

    final answers = await Future.wait([
      a.dio.get<Object?>('/api/v1/me/card'),
      b.dio.get<Object?>('/api/v1/me/card'),
    ]);

    expect(answers.map((r) => r.statusCode), [200, 200]);
    expect(a.state, isA<SignedIn>());
    expect(b.state, isA<SignedIn>());
    expect(presented.toSet().length, presented.length);
    expect(presented, hasLength(2));
  });

  test('an expired session still signs out without deadlock', () async {
    final (h, _) = await tab(
        InMemoryTokenStore(refresh: 'r0', user: one), SharedBrowser());
    h.http.reply('POST', '/v1/refresh', 401);
    h.http.reply('GET', '/api/v1/me/card', 401);

    await expectLater(
        h.dio.get<Object?>('/api/v1/me/card'), throwsA(isA<DioException>()));

    expect(h.state, isA<Guest>());
  }, timeout: const Timeout(Duration(seconds: 10)));

  test('a tab left behind by an account change sends nothing', () async {
    final browser = SharedBrowser();
    final (h, tabs) =
        await tab(InMemoryTokenStore(refresh: 'r0', user: one), browser);
    browser.owner = '2';

    await expectLater(
        h.dio.get<Object?>('/api/v1/me/card'),
        throwsA(isA<DioException>()
            .having((e) => e.type, 'type', DioExceptionType.cancel)));
    expect(await h.session.updateName('X', epoch: 1, userId: '1'), isFalse);

    expect(h.http.calls, isEmpty);
    expect(tabs.reloads, 1);
  });

  test('two tabs syncing push each change once', () async {
    final browser = SharedBrowser();
    final first = SyncHarness(tabs: FakeCrossTab(browser));
    final second =
        SyncHarness(db: first.db, api: first.api, tabs: FakeCrossTab(browser));
    first.api.onCall =
        (_) => Future<void>.delayed(const Duration(milliseconds: 20));
    await first.repo.createList('Courses');

    await Future.wait([first.sync(), second.sync()]);

    expect(first.api.writes.where((c) => c.startsWith('createList')),
        hasLength(1));
  });

  test('mustReload: only when the tab and the browser disagree', () {
    const signedIn = SignedIn(one);
    expect(mustReload(signedIn, '1'), isFalse);
    expect(mustReload(signedIn, null), isTrue);
    expect(mustReload(const Guest(), null), isFalse);
    expect(mustReload(const Guest(), '2'), isTrue);
  });
}
