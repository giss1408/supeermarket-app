/// `openConnection()` for the platform the app runs on: a file on phones,
/// SQLite compiled to WebAssembly in a browser.
library;

export 'open_connection_native.dart'
    if (dart.library.js_interop) 'open_connection_web.dart';
