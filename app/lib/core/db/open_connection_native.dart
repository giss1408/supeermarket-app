import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'search_functions.dart';
import 'storage_safety.dart';

/// [onStorage] is only used in a browser.
QueryExecutor openConnection({
  required void Function(StorageSafety) onStorage,
}) =>
    LazyDatabase(() async {
      final dir = await getApplicationSupportDirectory();
      final file = File(p.join(dir.path, 'supermarket.sqlite'));
      return NativeDatabase.createInBackground(
        file,
        setup: registerSearchFunctions,
      );
    });
