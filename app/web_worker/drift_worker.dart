// The browser's database worker, compiled by tool/build_web.sh to
// web/drift_worker.js. Built from our code so the search functions exist there.
import 'package:drift/wasm.dart';
import 'package:supermarket_app/core/db/search_functions.dart';

void main() => WasmDatabase.workerMainForOpen(
      setupAllDatabases: registerSearchFunctions,
    );
