# Kitchen Mate

Kitchen Mate is a Flutter household inventory application under development. The cost decision in [docs/architecture-decision.md](docs/architecture-decision.md) is to run its API inside Earnalism's existing Railway FastAPI service and use a separate `kitchen_mate` database on its existing MongoDB Atlas cluster. No second always-on API service is planned.

`backend/kitchen_mate/api.py` contains the isolated API router, mobile sessions, Google ID token and MSG91 OTP flows, household profile, catalogue, inventory, and recommendation endpoints. `backend/kitchen_mate/domain.py` contains independent stock and prediction rules. `lib/main.dart` and `lib/api.dart` contain the Flutter HTTPS client and initial screen flows.

## Current status

This is a source implementation, **not a released app**. A draft Earnalism PR adds a separate Kitchen Mate ASGI wrapper and startup script. The original `server.py` and `start_prod.sh` remain unchanged. Kitchen Mate stays disabled until Railway is configured to run `sh ./kitchen_mate/start_prod.sh` with `KITCHEN_MATE_ENABLED=true`. The PR has not been merged or deployed. Its database indexes have not been installed, the mobile SDK is absent here, and no app-specific OAuth/OTP configuration or signing credentials are available. Python unit/API tests pass. An isolated local MongoDB replica-set smoke test passed for inventory transactions, recommendations and household isolation (`tests/mongo_smoke.py`). Flutter and device tests have not run. No Kitchen Mate app is live.

## Integration

Mount `build_router(client)` from `backend.kitchen_mate.api` behind an explicit `KITCHEN_MATE_ENABLED` flag in Earnalism's `backend/server.py`. The existing Motor client is reused; the router selects the separate `kitchen_mate` database. Before enabling routes, run `python -m backend.kitchen_mate.migrate` once in a controlled migration against the intended environment. Set `KITCHEN_MATE_SESSION_SECRET` (random, at least 32 characters), `KITCHEN_MATE_GOOGLE_CLIENT_IDS` (comma-separated mobile OAuth audience IDs), `MSG91_AUTH_KEY`, and `KITCHEN_MATE_MSG91_TEMPLATE_ID`. Use distinct values and data for staging and production.

The Flutter client uses `--dart-define=KITCHEN_API_URL=https://api.theearnalism.com` and `--dart-define=GOOGLE_WEB_CLIENT_ID=...`. It stores its session token in OS secure storage. Before building, generate native projects with `flutter create --platforms=android,ios .`, configure Google sign-in for each platform, and validate on real devices. Release signing, APK/AAB, Xcode archive and IPA are still required.

The local PRD, screen mocks and field workbook remain untracked. The CSV containing a test key remains excluded from Git.

The shared-service integration is [Earnalism PR #725](https://github.com/ronik18/earnalism-digital-library/pull/725). It is draft and disabled by default.

The Android debug APK is available locally at `build/app/outputs/flutter-apk/app-debug.apk` (excluded from Git). Flutter analysis, tests, and the debug APK build passed in [CI run #3](https://github.com/ronik18/reo-kitchen-mate/actions/runs/46607772718). It is for installation testing only and cannot be submitted to Google Play.
