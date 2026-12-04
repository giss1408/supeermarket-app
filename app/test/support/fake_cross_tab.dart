import 'dart:async';

import 'package:supermarket_app/core/web_tabs/cross_tab.dart';

/// What the tabs of one browser have in common.
class SharedBrowser {
  String? owner;
  final _tails = <String, Future<void>>{};
}

/// One tab: a real queue per lock name across all tabs of the [SharedBrowser].
class FakeCrossTab implements CrossTab {
  FakeCrossTab(this.browser);

  final SharedBrowser browser;
  final changes = StreamController<void>.broadcast();
  int reloads = 0;

  @override
  Future<T> exclusive<T>(String name, Future<T> Function() body) {
    final previous = browser._tails[name] ?? Future<void>.value();
    final done = Completer<void>();
    browser._tails[name] = done.future;
    return () async {
      await previous;
      try {
        return await body();
      } finally {
        done.complete();
      }
    }();
  }

  @override
  String? readOwner() => browser.owner;

  @override
  void writeOwner(String? userId) => browser.owner = userId;

  @override
  Stream<void> get ownerChanges => changes.stream;

  @override
  void reload() => reloads++;
}
