# supermarket_app

Flutter customer app (Android and iOS) for the supermarket backend: offers and
flyers, stores, mobile-money payment instructions, offline-first shopping
lists, and the loyalty card. Pins: Flutter 3.24.2, Dart 3.5.2.

## Environments

The API address is a build-time define, never read at runtime. Pass one of the
files in `env/`:

| File | `API_BASE_URL` | Use |
| --- | --- | --- |
| `env/dev.json` | `http://10.0.2.2:8000` | Android emulator (10.0.2.2 is the host) |
| `env/dev_ios.json` | `http://localhost:8000` | iOS simulator |
| `env/staging.json` | `https://supermarket-api.regisse.com` | the platform hosts (set `AUTH_BASE_URL`: sign-in at the auth service); change if staging has its own |
| `env/prod.json` | `https://supermarket-api.regisse.com` | the platform hosts |

    flutter run --dart-define-from-file=env/dev.json

### Sign-in through the platform auth service

With `AUTH_BASE_URL` set (staging and prod do), nobody signs in at the API: people sign up and sign in at the platform `auth` service with a
phone number and a password, like in the other apps of the platform. A new account is activated with a code the team sends on WhatsApp
(the app asks for it right after sign-up, or at the next sign-in if it was never typed). "Forgotten password" asks the team for a temporary
password on WhatsApp; the app then asks for a new one before anything else. Without `AUTH_BASE_URL` (the dev files) the original e-mail
sign-in against the API is used, unchanged.

An empty `API_BASE_URL` makes the app fail at start on purpose. A physical
phone needs the host's LAN address in a local copy of the file; do not commit
it. Never commit `.env*` files.

## In a browser
The same app, served on one address with its API, images and sign-in (no CORS). Locally: `http://supermarket.localhost:8080`.

    bash tool/build_web.sh                                   # output: build/web
    docker compose -f ../compose.platform.yaml up -d --build  # API and site containers
    cp ../deploy/web.caddy  ../../platform/infra/conf.d/supermarket-web.caddy   # the web address
    cp ../deploy/api.caddy  ../../platform/infra/conf.d/supermarket.caddy       # the phone app's address, now serving images
    bash ../../platform/tests/test_web_hosts.sh supermarket  # what the web address lets through
    bash ../../platform/tests/e2e_supermarket_web.sh         # journey in real Chrome

- Lists and the card are kept in the browser's own SQLite database and work offline after a first online visit.
- A browser cannot raise the screen brightness or open the location settings: the screen says what to do instead.
- Tabs share one sign-in and one sync (Web Locks).
- Staff and admin screens are not here: the web address does not publish `/api/v1/staff`.
- Not checked: real phones, Safari, public hosting.

## Release checklist

- [ ] `staging.json` and `prod.json` hold the real HTTPS API hosts.
- [ ] `flutter analyze` and `flutter test --exclude-tags golden` pass; CI is green.
- [ ] API client is in sync with `backend/openapi.yaml` (`tool/check_api_drift.sh`).
- [ ] Barcode symbology on the loyalty card confirmed with the POS team.
- [ ] Payment numbers and wording checked with the retailer.
- [ ] Android: set `applicationId`, version and the release signing config
      (the debug key is not for release); `flutter build appbundle --dart-define-from-file=env/prod.json`.
- [ ] Android manifest: only `INTERNET` and `ACCESS_COARSE_LOCATION` remain in the
      merged manifest (`ACCESS_FINE_LOCATION` is removed with `tools:node="remove"`).
- [ ] iOS: bundle id, signing team, location usage string;
      `flutter build ipa --dart-define-from-file=env/prod.json`.
- [ ] Store listings: privacy-policy URL, account deletion path (Account tab),
      data-safety / privacy-label answers.
- [ ] Smoke test on a real device: sign in, create a list offline, go online and
      watch it sync, open the loyalty card, open a store, pay screen.
- [ ] Run `integration_test/offline_list_sync_test.dart` against a dev backend
      (it has never been run on a device):
      `flutter test integration_test/offline_list_sync_test.dart --dart-define-from-file=env/dev.json -d <device>`.

## Tests

- `flutter test --exclude-tags golden` runs the regular suite (this is what CI runs).
- Golden tests (tag `golden`, images in `test/goldens/`): run locally with
  `flutter test --tags golden`, regenerate with `flutter test --tags golden --update-goldens`.
  They are excluded in CI because text rendering differs between macOS and Linux.

## Database

Local SQLite database via Drift (`lib/core/db/`). Generated `*.g.dart` files are
git-ignored.

- Regenerate code after changing tables or DAOs:
  `dart run build_runner build --delete-conflicting-outputs`.
- When `schemaVersion` changes (see `AppDatabase`), dump the new schema and
  regenerate the migration-test helpers, then commit both:
  `dart run drift_dev schema dump lib/core/db/app_database.dart lib/core/db/drift_schemas/`
  `dart run drift_dev schema generate lib/core/db/drift_schemas test/generated_migrations/`
- Search is accent-insensitive: `registerSearchFunctions` (`lib/core/db/search_functions.dart`)
  registers the SQL function `fold_search` (lowercase and strip diacritics, same as
  `foldSearch` in Dart) on every connection, because SQLite `LIKE` only folds ASCII
  case. Any new text search must compare `fold_search(column)` with the
  Dart-folded query (use `containsFolded`), and any new `NativeDatabase` must pass
  `setup: registerSearchFunctions`.
- Tests use `NativeDatabase.memory(setup: registerSearchFunctions)` and need the system SQLite
  (`libsqlite3-dev` on Linux, as in CI).
