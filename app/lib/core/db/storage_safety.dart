/// What the browser's storage can promise the local database. Phones are always
/// [safe].
enum StorageSafety { safe, memoryOnly, blockedOtherTab }

/// [implementation] is the name of the storage drift picked in this browser.
/// With `unsafeIndexedDb` two tabs writing at once can damage the database, so
/// only the tab that gets [holdOnlyTab] may use it.
Future<StorageSafety> decideStorage(
  String implementation,
  Future<bool> Function() holdOnlyTab,
) async =>
    switch (implementation) {
      'inMemory' => StorageSafety.memoryOnly,
      'unsafeIndexedDb' => await holdOnlyTab()
          ? StorageSafety.safe
          : StorageSafety.blockedOtherTab,
      _ => StorageSafety.safe,
    };
