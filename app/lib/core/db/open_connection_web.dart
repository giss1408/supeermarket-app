import 'dart:async';
import 'dart:js_interop';

import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:web/web.dart' as web;

import 'search_functions.dart';
import 'storage_safety.dart';

/// The browser's database: `sqlite3.wasm` and `drift_worker.js` sit next to the
/// page (see tool/build_web.sh). [onStorage] reports what storage was found; a
/// blocked tab never gets a connection, so it reads and writes nothing.
QueryExecutor openConnection({
  required void Function(StorageSafety) onStorage,
}) =>
    LazyDatabase(() async {
      final result = await WasmDatabase.open(
        databaseName: 'supermarket',
        sqlite3Uri: Uri.parse('sqlite3.wasm'),
        driftWorkerUri: Uri.parse('drift_worker.js'),
        // Used when the database runs in the page itself; the worker registers
        // the same functions (web_worker/drift_worker.dart).
        localSetup: registerSearchFunctions,
      );
      final safety = await decideStorage(
        result.chosenImplementation.name,
        _holdOnlyTab,
      );
      onStorage(safety);
      if (safety == StorageSafety.blockedOtherTab) {
        await Completer<void>().future;
      }
      return result.resolvedExecutor;
    });

/// Takes the one-tab lock for as long as the page lives. A reload can run before
/// the previous page's lock is released: tries for a second.
Future<bool> _holdOnlyTab() async {
  for (var attempt = 0; attempt < 10; attempt++) {
    if (await _tryLock('supermarket.db')) return true;
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  return false;
}

Future<bool> _tryLock(String name) {
  final granted = Completer<bool>();
  void answer(bool value) {
    if (!granted.isCompleted) granted.complete(value);
  }

  try {
    final request = web.window.navigator.locks.request(
      name,
      web.LockOptions(ifAvailable: true),
      ((web.Lock? lock) {
        answer(lock != null);
        // A promise that never settles keeps the lock.
        return lock == null
            ? null
            : JSPromise<JSAny?>(
                ((JSFunction resolve, JSFunction reject) {}).toJS,
              );
      }).toJS,
    );
    request.toDart.then((_) {}, onError: (Object _) => answer(true));
  } catch (_) {
    answer(true); // no Web Locks in this browser
  }
  return granted.future;
}
