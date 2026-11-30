import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'daos/card_dao.dart';
import 'daos/lists_dao.dart';
import 'daos/outbox_dao.dart';
import 'daos/payment_dao.dart';
import 'daos/public_dao.dart';
import 'daos/stores_dao.dart';
import 'daos/sync_meta_dao.dart';
import 'open_connection.dart';
import 'storage_safety.dart';

/// What the browser's storage can promise (always safe on phones).
final webStorageProvider =
    StateProvider<StorageSafety>((ref) => StorageSafety.safe);

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  var disposed = false;
  final db = AppDatabase(openConnection(
    // Deferred: the database can open while a provider is being built.
    onStorage: (safety) => Future.microtask(() {
      if (!disposed) ref.read(webStorageProvider.notifier).state = safety;
    }),
  ));
  ref.onDispose(() {
    disposed = true;
    db.close();
  });
  return db;
});

final publicDaoProvider =
    Provider<PublicDao>((ref) => ref.watch(appDatabaseProvider).publicDao);
final storesDaoProvider =
    Provider<StoresDao>((ref) => ref.watch(appDatabaseProvider).storesDao);
final paymentDaoProvider =
    Provider<PaymentDao>((ref) => ref.watch(appDatabaseProvider).paymentDao);
final listsDaoProvider =
    Provider<ListsDao>((ref) => ref.watch(appDatabaseProvider).listsDao);
final outboxDaoProvider =
    Provider<OutboxDao>((ref) => ref.watch(appDatabaseProvider).outboxDao);
final cardDaoProvider =
    Provider<CardDao>((ref) => ref.watch(appDatabaseProvider).cardDao);
final syncMetaDaoProvider = Provider<SyncMetaDao>(
  (ref) => ref.watch(appDatabaseProvider).syncMetaDao,
);
