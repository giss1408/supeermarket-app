import 'dart:async';

import '../auth/session.dart';

/// Held while the stored sign-in is changed or its token renewed.
const sessionLock = 'supermarket.session';

/// Held while one pass of the list sync runs.
const syncLock = 'supermarket.sync';

/// What several tabs of one browser share: one stored sign-in and one database.
abstract class CrossTab {
  /// One holder per [name] across tabs. NOT reentrant.
  Future<T> exclusive<T>(String name, Future<T> Function() body);

  /// The account the stored session belongs to, null when signed out.
  String? readOwner();
  void writeOwner(String? userId);

  /// Another tab changed the owner.
  Stream<void> get ownerChanges;
  void reload();
}

/// Phones: one process, nothing to share.
class LocalCrossTab implements CrossTab {
  String? _owner;

  @override
  Future<T> exclusive<T>(String name, Future<T> Function() body) => body();

  @override
  String? readOwner() => _owner;

  @override
  void writeOwner(String? userId) => _owner = userId;

  @override
  Stream<void> get ownerChanges => const Stream<void>.empty();

  @override
  void reload() {}
}

/// This tab shows [session] while the browser's stored sign-in is [owner]'s.
bool mustReload(Session session, String? owner) =>
    owner != (session is SignedIn ? session.user.id : null);
