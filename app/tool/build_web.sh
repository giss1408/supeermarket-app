#!/usr/bin/env bash
# The web build (output: build/web). Everything it loads comes from our own server: CanvasKit, fonts and the SQLite engine.
set -euo pipefail
cd "$(dirname "$0")/.."
(cd web && shasum -a 256 -c sqlite3.wasm.sha256)   # the database engine is the file we checked in, nothing else
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart compile js -O4 -o web/drift_worker.js web_worker/drift_worker.dart
flutter build web --release --csp --no-web-resources-cdn --web-renderer canvaskit --dart-define-from-file=env/web.json
