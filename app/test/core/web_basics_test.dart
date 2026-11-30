import 'package:flutter_test/flutter_test.dart';
import 'package:supermarket_app/core/config/base_url.dart';
import 'package:supermarket_app/core/db/storage_safety.dart';

void main() {
  test('relative addresses are resolved against the page', () {
    final page = Uri.parse('http://supermarket.localhost:8080/#/offers');
    expect(resolveBase('/auth', page: page),
        'http://supermarket.localhost:8080/auth');
    expect(resolveBase('/', page: page), 'http://supermarket.localhost:8080');
    expect(resolveBase('https://supermarket-api.regisse.com', page: page),
        'https://supermarket-api.regisse.com');
    expect(resolveBase('', page: page), '');
  });

  group('how safe the browser storage is', () {
    var asked = 0;
    Future<StorageSafety> decide(String implementation, {bool onlyTab = true}) {
      asked = 0;
      return decideStorage(implementation, () async {
        asked++;
        return onlyTab;
      });
    }

    test('shared storage needs no lock', () async {
      expect(await decide('opfsShared'), StorageSafety.safe);
      expect(await decide('sharedIndexedDb'), StorageSafety.safe);
      expect(asked, 0);
    });

    test('unsafe storage allows one tab only', () async {
      expect(await decide('unsafeIndexedDb'), StorageSafety.safe);
      expect(asked, 1);
      expect(await decide('unsafeIndexedDb', onlyTab: false),
          StorageSafety.blockedOtherTab);
    });

    test('memory storage is announced', () async {
      expect(await decide('inMemory'), StorageSafety.memoryOnly);
    });
  });
}
