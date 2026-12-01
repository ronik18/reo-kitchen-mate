# Kitchen Mate release readiness — 1 December 2026

## Verified

- The Kitchen Mate source branch is pushed to `feature/kitchen-mate-foundation`.
- Python unit/API tests and a local MongoDB replica-set workflow smoke test passed.
- Flutter analysis, unit tests, and Android debug APK build passed in GitHub Actions run 46607772718. The APK is for installation testing only.
- The Earnalism shared-service integration is draft PR 725. The normal Earnalism server and production start script remain unchanged. Kitchen Mate routes are disabled.

## Required before enabling the API

1. Finish the Earnalism exact-head regression gate on the PR and review the integration.
2. Register mobile Google OAuth clients and configure the allowed client IDs on the server and the web client ID in the Flutter build.
3. Create the MSG91 OTP template and configure its auth key and template ID in Railway. Bound paid sends before opening sign-in to the public.
4. Generate a separate Kitchen Mate session secret in Railway. Do not put credentials in Git or the mobile bundle.
5. Run `python -m backend.kitchen_mate.migrate` against the intended MongoDB environment. Validate indexes and catalogue without touching Earnalism collections.
6. Deploy the reviewed shared-service integration with the Kitchen Mate wrapper/start command, then verify both products and real Google/OTP sign-in. Promote only after live canary checks pass.

## Required before store submission

- Enroll in Google Play Console and Apple Developer; confirm legal account details and app ownership.
- Configure Android and iOS Google sign-in identifiers and signing/provisioning. This Mac currently has no valid Apple signing identity.
- Complete the supplied mock-screen UX and real-device workflow tests, including small and large Android/iPhone screens, network failures, and the critical inventory/recommendation paths.
- Produce a signed Android AAB and an independently signed iOS archive/IPA. The debug APK is not a store artifact.
- Prepare store listing, privacy disclosures, screenshots, and review credentials or instructions as required by each store. Submit and verify the public listing before calling the app live.

No production deployment or store release has been performed. Do not infer readiness from the debug build or local API tests.
