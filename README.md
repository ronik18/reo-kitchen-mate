# Kitchen Mate

Early Flutter source for a household inventory application based on `BusinessOverview.docx`, the screen mocks, and the field workbook in `rekitchenmatedocs.zip`.

## Current state

The source includes phone OTP and Google OAuth entry points, household profile and family members, catalogue autocomplete, household inventory, Out of Stock, restock and Queue Back actions, recommendation responses, a conservative prediction function, and a PostgreSQL schema with row security and audited inventory mutations. This is **not a validated production release**. The Flutter SDK and mobile signing assets were not available in the development environment, and there is no provisioned Kitchen Mate backend.

## Setup

1. Install Flutter and the Android and iOS toolchains; run `flutter create --platforms=android,ios .` to generate platform projects. The current repository has shared Dart source only.
2. Create a dedicated Supabase project for development and a separate one for production. Run `db/schema.sql` in each project.
3. Enable phone OTP and Google providers in Supabase Auth. Set the mobile deep link `io.supabase.kitchenmate://login-callback/` in Auth redirects and native platform configuration.
4. Run `flutter pub get`, then `flutter test`, and start with `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`. The anon key is public; never embed a service role key.
5. Before release, configure an application ID, icon, launch screen, Android keystore, Apple provisioning, signing, and store listings. Build APK, signed AAB, iOS archive, and IPA separately.

## Architecture and assumptions

Flutter owns presentation. PostgreSQL holds households, catalogue, inventory, change history, and recommendations. Supabase Auth handles phone and Google identity. Row policies isolate each household; server RPCs own inventory mutations and recommendation responses. The prediction module makes no claim without measured quantity changes. The database currently creates recommendations only for recorded zero quantity. `Accept` records an accepted reminder request; there is no shopping list because the PRD describes an inventory product and does not specify a persistent shopping list. `Postpone` defers three days. `Queue Back` returns a dismissed item to active inventory; it does not claim a restock. These assumptions need product confirmation before release.

## Release gaps

The source needs generated native projects, actual device testing, signed builds, store credentials, a deployed backend, live authentication checks, and end-to-end isolation and workflow tests. The mock designs are visual references, not reusable UI assets; the current UI follows their palette and layout broadly but has not passed pixel comparison. No app is live.
