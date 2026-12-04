import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';
import 'like_escape.dart';

part 'public_dao.g.dart';

class OfferWithProduct {
  const OfferWithProduct({
    required this.offer,
    required this.product,
    this.category,
  });

  final OfferRow offer;
  final ProductRow product;
  final CategoryRow? category;
}

@DriftAccessor(tables: [Categories, Products, Flyers, Offers])
class PublicDao extends DatabaseAccessor<AppDatabase> with _$PublicDaoMixin {
  PublicDao(super.db);

  /// Atomically swaps in a new current flyer. Any failure rolls everything
  /// back, so the previous current flyer and its offers stay intact.
  /// The cached upcoming flyer keeps its offers; [replaceNextFlyer] owns them.
  Future<void> replaceCurrentFlyer(
    FlyerRow flyer,
    List<ProductRow> productRows,
    List<OfferRow> offerRows,
  ) =>
      transaction(() async {
        await batch((b) => b.insertAllOnConflictUpdate(products, productRows));

        final others = await (select(flyers)
              ..where(
                (t) => t.id.equals(flyer.id).not() & t.isNext.equals(false),
              ))
            .get();
        final otherIds = others.map((f) => f.id).toList();
        await (delete(offers)..where((t) => t.flyerId.isIn(otherIds))).go();
        await (update(flyers)..where((t) => t.id.equals(flyer.id).not()))
            .write(const FlyersCompanion(isCurrent: Value(false)));

        await into(flyers).insertOnConflictUpdate(
          flyer.copyWith(isCurrent: true, isNext: false),
        );
        await (delete(offers)..where((t) => t.flyerId.equals(flyer.id))).go();
        // Plain inserts (not upserts): a duplicate offer id must fail.
        for (final o in offerRows) {
          await into(offers).insert(o);
        }
      });

  /// Swaps the cached upcoming flyer; a null [flyer] means there is none.
  Future<void> replaceNextFlyer(
    FlyerRow? flyer, [
    List<ProductRow> productRows = const [],
    List<OfferRow> offerRows = const [],
  ]) =>
      transaction(() async {
        final old =
            await (select(flyers)..where((t) => t.isNext.equals(true))).get();
        final ids = old.map((f) => f.id).toList();
        await (delete(offers)..where((t) => t.flyerId.isIn(ids))).go();
        await (update(flyers)..where((t) => t.isNext.equals(true)))
            .write(const FlyersCompanion(isNext: Value(false)));
        if (flyer == null) return;
        await batch((b) => b.insertAllOnConflictUpdate(products, productRows));
        await into(flyers).insertOnConflictUpdate(
          flyer.copyWith(isCurrent: false, isNext: true),
        );
        for (final o in offerRows) {
          await into(offers).insert(o);
        }
      });

  /// "The server has no current flyer": removes the offers of the current
  /// flyer and demotes it to the archive. Products and categories are kept.
  Future<void> clearCurrentFlyer() => transaction(() async {
        final current = await (select(flyers)
              ..where((t) => t.isCurrent.equals(true)))
            .get();
        final ids = current.map((f) => f.id).toList();
        await (delete(offers)..where((t) => t.flyerId.isIn(ids))).go();
        await (update(flyers)..where((t) => t.isCurrent.equals(true)))
            .write(const FlyersCompanion(isCurrent: Value(false)));
      });

  Future<void> upsertCategories(List<CategoryRow> rows) =>
      batch((b) => b.insertAllOnConflictUpdate(categories, rows));

  Future<void> upsertArchiveFlyers(List<FlyerRow> rows) =>
      transaction(() async {
        for (final f in rows) {
          final existing = await (select(flyers)
                ..where((t) => t.id.equals(f.id)))
              .getSingleOrNull();
          await into(flyers).insertOnConflictUpdate(
            f.copyWith(
              isCurrent: existing?.isCurrent ?? false,
              isNext: existing?.isNext ?? false,
            ),
          );
        }
      });

  Stream<FlyerRow?> watchCurrentFlyer() => (select(flyers)
        ..where((t) => t.isCurrent.equals(true))
        ..limit(1))
      .watchSingleOrNull();

  Stream<FlyerRow?> watchNextFlyer() => (select(flyers)
        ..where((t) => t.isNext.equals(true))
        ..limit(1))
      .watchSingleOrNull();

  /// Offers of the current flyer, or of the upcoming one with [next].
  Stream<List<OfferWithProduct>> watchCurrentOffers({
    bool next = false,
    String? categorySlug,
    String query = '',
  }) {
    final q = select(offers).join([
      innerJoin(flyers, flyers.id.equalsExp(offers.flyerId)),
      innerJoin(products, products.id.equalsExp(offers.productId)),
      leftOuterJoin(categories, categories.id.equalsExp(products.categoryId)),
    ])
      ..where((next ? flyers.isNext : flyers.isCurrent).equals(true))
      ..orderBy([
        OrderingTerm.asc(offers.sortOrder),
        OrderingTerm.asc(offers.id),
      ]);
    if (categorySlug != null) {
      q.where(categories.slug.equals(categorySlug));
    }
    final byName = containsFolded(products.name, query);
    final byBadge = containsFolded(offers.badgeText, query);
    if (byName != null && byBadge != null) q.where(byName | byBadge);
    return q.watch().map(
          (rows) => [
            for (final r in rows)
              OfferWithProduct(
                offer: r.readTable(offers),
                product: r.readTable(products),
                category: r.readTableOrNull(categories),
              ),
          ],
        );
  }

  Stream<List<FlyerRow>> watchArchive() => (select(flyers)
        ..where((t) => t.isCurrent.equals(false))
        ..orderBy([(t) => OrderingTerm.desc(t.validFrom)]))
      .watch();

  Stream<List<CategoryRow>> watchCategories() => (select(categories)
        ..orderBy([
          (t) => OrderingTerm.asc(t.sortOrder),
          (t) => OrderingTerm.asc(t.name),
        ]))
      .watch();
}
