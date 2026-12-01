# Kitchen Mate infrastructure decision — 1 December 2026

## Decision

Use the **running Earnalism Railway FastAPI service** as the initial host for a versioned Kitchen Mate API (`/api/kitchen-mate/v1`). Use the **existing MongoDB Atlas cluster** with a separate `kitchen_mate` database, collections, indexes and backup/restore scope. Reuse the existing Google OAuth and MSG91 provider accounts through app-specific configuration and server-side verification. Keep the Flutter client and its release pipeline in this repository. Do not deploy Supabase or a second always-on API service for the initial release.

This shares paid capacity without mixing product data. The earlier Supabase Flutter and SQL prototype has been removed from the active source.

## Why this is the lowest fixed-cost design

- Railway already runs Earnalism's FastAPI replicas. Kitchen Mate inventory requests can use the same process and deployment until measurements show a scaling or reliability reason to split. A separate Railway service would add fixed runtime spend before demand exists.
- MongoDB Atlas already stores Earnalism data. A separate logical database isolates Kitchen Mate collections while sharing cluster capacity. Check cluster tier limits and backup policy before enabling production writes.
- Google OAuth and MSG91 OTP are already used by Earnalism. Kitchen Mate still needs its own mobile OAuth client identifiers, redirect registration, OTP templates and abuse controls. OTP sends have variable cost.
- Flutter is installed on user devices. Vercel is not required for the mobile application. Redis, Cloudinary, Backblaze B2, Razorpay, Judoscale-specific changes and an AI service are not required by the initial Kitchen Mate workflows.
- Predictions start as deterministic rules over recorded inventory changes. No model inference spend is justified until enough household history and measured benefit exist.

## Boundaries

The Railway process can be shared; business modules, database, API prefix, account audience, telemetry and release tests must be product-specific. Authenticate each request with a server-issued Kitchen Mate session after verified Google or OTP sign-in. Never trust a household ID from the client: resolve it from the authenticated user. Use unique indexes and atomic MongoDB writes for inventory changes and recommendation decisions. Record an append-only event for each change; where multi-document atomicity is required, use a MongoDB transaction after confirming replica-set support. Keep OTP rate limits in the existing Redis, keyed by app and phone hash, and avoid logging phone numbers or codes. Mobile tokens belong in OS secure storage.

A Kitchen Mate route can affect Earnalism's latency or deployment health because they share a process. Start with bounded request size, database timeouts, dedicated metrics, and a feature switch. Promote only after both products' regression suites pass. If Kitchen Mate traffic measurably harms Earnalism, split the API into its own Railway service with the same module and database; that is the paid scaling step, not the starting point.

## Implementation sequence

1. Implement and test pure inventory and prediction rules in this repository. (Done.)
2. Add a Kitchen Mate router and MongoDB repository to the Earnalism FastAPI codebase, with app-scoped authentication using the existing Google/MSG91 provider accounts. An opt-in ASGI wrapper and separate startup script are in Earnalism PR #725; the normal Earnalism production start command is unchanged. non-production deployment and live provider tests remain.
3. Replace the Supabase prototype calls in Flutter with the versioned HTTPS API. (Done in source.) Match all supplied screens and complete device interaction tests.
4. Configure mobile OAuth, OTP, release signing and store metadata. Build APK/AAB and iOS archive/IPA independently.
5. Run Kitchen Mate workflow/isolation tests and Earnalism regression/canary tests; measure incremental resource use; then enable the route and submit mobile builds.

## Release gates and known gaps

A Kitchen Mate API and mobile authentication contract are implemented in source, with a disabled shared-service mount in draft Earnalism PR #725. Native Flutter projects and an Android debug APK exist. Device tests, provisioned production secrets and signed packages do not exist yet. The present branch is not production-ready. The initial recommendation policy must be confirmed: Accept records a replenishment intention, Postpone is three days, Reject marks the item dismissed, and Queue Back returns it to the active queue without asserting new stock. The PRD's shopping-list wording in the recommendation mock conflicts with its statement that this is not a shopping application; do not add a shopping-list feature without product clarification.
