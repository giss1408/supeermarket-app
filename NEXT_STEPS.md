# NEXT_STEPS

Mobile app (Tasks 1-16) is done, reviewed once and merged to `main`. Backend is on `main` too.

## Status
- `flutter analyze` clean, 378 tests pass, Android debug APK builds (CI builds it too).
- `app/integration_test/offline_list_sync_test.dart` is written but **never run**: needs a dev backend and a device.
- Final whole-branch review done; two findings were deferred (see `docs/follow-ups.md`, "Mobile app").

## Platform admin (sub-project 1 of 3): done
Backend multi-retailer model, subscriptions, roles (`customer`, `retailer_staff`, `platform_admin`) and the
`/platform/` dashboard are implemented on branch `feat/platform-admin`; `/platform/*` is behind the same
`ADMIN_ALLOWED_IPS` edge allowlist as `/admin/`.

Pending sub-projects:
2. Customer app: multi-retailer browsing.
3. Retailer publishing UI / staff mode in the app (own spec and plan).

## Offers home, unit price (2026-12-04): done on `platform/lidl-style-offers`, not committed
This week / next week, days left, shortcuts, top deals, categories, discount percent, price per kg or litre.
Design: `docs/superpowers/specs/2026-12-04-offers-home-design.md`. Products need `size_quantity` and
`size_unit` for the unit price (staff API or admin; the CSV import does not carry them). Later: coupons and
points, page-by-page flyer, public website.

## Do next
1. Run the integration test and the README release checklist (`app/README.md`) on a real device.
2. Fix the two deferred review findings (sign-out race on list mutations; `_failRestore` on transient errors).
3. Set the real `staging.json` / `prod.json` hosts, signing config, store listings.
4. Staff mode needs its own spec and plan (sub-project 3 above).

## Guardrails
- Never touch container `flariane-postgres-1` (or the other flariane containers). Leave `agriTechCMS` alone.
- Don't commit `.env*`, `*.egg-info` or `.superpowers/`.
- Pins: Flutter 3.24.2, Dart 3.5.2.
