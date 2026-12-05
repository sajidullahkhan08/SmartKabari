# SmartKabari

SmartKabari is an Android Flutter app for transparent scrap pickups: reference prices, weighed records, and receipts.

Stack: Flutter, Riverpod, go_router, and Supabase (Postgres, Auth, Realtime).

## Local setup

Install Flutter, copy `config/dev.example.json` to git-ignored `config/dev.json`, fill it with the Supabase URL and publishable key, then run `flutter run --dart-define-from-file=config/dev.json`.

Run tests with `flutter test`. Team ownership and the PR workflow are documented in `docs/00_MASTER_SPEC.md`: Sajid owns the shared foundation, Nouman owns customer features, and Hasnain owns collector features.

Status: foundation work is in progress. The database has not been deployed and no APK has been built or verified.
