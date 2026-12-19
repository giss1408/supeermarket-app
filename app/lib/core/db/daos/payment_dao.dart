import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'payment_dao.g.dart';

@DriftAccessor(tables: [PaymentMethods])
class PaymentDao extends DatabaseAccessor<AppDatabase> with _$PaymentDaoMixin {
  PaymentDao(super.db);

  Future<void> replaceMethods(List<PaymentMethodRow> methods) =>
      transaction(() async {
        await delete(paymentMethods).go();
        await batch((b) => b.insertAll(paymentMethods, methods));
      });

  Stream<List<PaymentMethodRow>> watchMethods() => (select(paymentMethods)
        ..orderBy([
          (t) => OrderingTerm.asc(t.retailerName),
          (t) => OrderingTerm.asc(t.retailerId),
          (t) => OrderingTerm.asc(t.provider),
        ]))
      .watch();
}
