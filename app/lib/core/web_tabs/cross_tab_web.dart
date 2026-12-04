import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'cross_tab.dart';

CrossTab createCrossTab() => WebCrossTab();

const _ownerKey = 'supermarket.session_owner';

/// Web Locks between tabs; the owner in `localStorage`.
class WebCrossTab implements CrossTab {
  /// Used when the browser refuses `localStorage`.
  String? _memory;
  bool _storageRefused = false;

  @override
  Future<T> exclusive<T>(String name, Future<T> Function() body) async {
    final result = Completer<T>();
    result.future.ignore(); // the error is delivered by the await below
    var started = false;
    Future<JSAny?> hold() async {
      started = true;
      try {
        result.complete(await body());
      } catch (e, s) {
        result.completeError(e, s);
      }
      return null;
    }

    try {
      await web.window.navigator.locks
          .request(name, ((web.Lock? _) => hold().toJS).toJS)
          .toDart;
    } catch (_) {
      if (!started) await hold(); // no Web Locks in this browser
    }
    return result.future;
  }

  @override
  String? readOwner() {
    if (_storageRefused) return _memory;
    try {
      return web.window.localStorage.getItem(_ownerKey);
    } catch (_) {
      _storageRefused = true;
      return _memory;
    }
  }

  @override
  void writeOwner(String? userId) {
    _memory = userId;
    try {
      if (userId == null) {
        web.window.localStorage.removeItem(_ownerKey);
      } else {
        web.window.localStorage.setItem(_ownerKey, userId);
      }
    } catch (_) {
      _storageRefused = true;
    }
  }

  @override
  Stream<void> get ownerChanges => web.EventStreamProviders.storageEvent
      .forTarget(web.window)
      .where((e) => e.key == null || e.key == _ownerKey)
      .map((_) {});

  @override
  void reload() => web.window.location.reload();
}
