# Kitchen Mate

Kitchen Mate is a Flutter household inventory application in development. The approved infrastructure decision is in [docs/architecture-decision.md](docs/architecture-decision.md): reuse Earnalism's Railway FastAPI service, MongoDB Atlas cluster, and Google/MSG91 providers while keeping Kitchen Mate data and API routes isolated.

## Status

The initial Flutter screen code (`lib/main.dart`) and SQL schema (`db/schema.sql`) are an **unvalidated Supabase prototype from the first commit**. They do not implement the approved infrastructure and must not be released. The current production direction starts with framework-independent inventory and prediction rules in `backend/domain.py`, verified with `python3 -m unittest discover -s tests -v`. The Flutter and backend integration still need implementation.

The repository does not yet contain generated Android/iOS projects, signed builds, deployed API routes, app-specific OAuth/OTP configuration, or device test results. No Kitchen Mate app is live.

## Source material

The PRD, mock screens and field workbook are local, untracked design inputs. They were not added to Git because the archive duplicates images and one local CSV contains a test key. Screen-level fields and workflow assumptions are summarized in the architecture decision; the source inputs remain in the workspace.
