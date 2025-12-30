<!-- Guidance for AI coding agents working on the BIM app repository -->
# Copilot Instructions — BIM (Body Intelligence & Meals)

Purpose: give concise, repo-specific rules and patterns so an AI coding agent can be productive immediately.

1) Big-picture architecture
- Frontend: Flutter app in `lib/` (entry: [lib/main.dart](lib/main.dart#L1)). Routing uses `router/` and `go_router` (see [pubspec.yaml](pubspec.yaml#L1)).
- Backend: Python FastAPI-based service in `backend/` (entry: [backend/main.py](backend/main.py#L1)). It uses Firebase/Supabase-style services (see [backend/README.md](backend/README.md#L1)).
- Data & auth: backend stores users, profiles, food_items, meals, diet_plans in Firestore/Supabase; migrations live in `backend/migrations/`.

2) What to change where
- UI/UX changes → `lib/ui/`, `lib/widgets/`, `lib/theme/`.
- Navigation/route changes → `lib/router/` (update app routes and `go_router` configuration).
- Business logic / persistence → `backend/services/` and `backend/models/` (Pydantic models). Keep validation in models and business rules in services.
- Background tasks, scheduled workers → `backend/utils/background_tasks.py` and migration scripts in `backend/migrations/`.

3) Project-specific conventions
- Backend uses Pydantic v2 models in `backend/models/` for validation — prefer moving validation into models, not controllers.
- Services return domain objects/dicts; controllers (routes) handle HTTP translation and exception mapping (see custom exception handlers in [backend/main.py](backend/main.py#L1)).
- Migrations follow `backend/migrations/00*_*.py` with `run()` and optional `rollback()` coroutine functions.
- Environment: backend reads `.env` (see `backend/.env.example`) — do not hardcode credentials. Use `config/settings.py` or `get_settings()` to access configuration.

4) Common developer workflows & commands
- Install Flutter deps: `flutter pub get` (root contains `pubspec.yaml`). Run UI locally: `flutter run`.
- Run Flutter unit tests: `flutter test`. Integration/e2e tests use `integration_test` / `patrol` per `dev_dependencies` in `pubspec.yaml`.
- Backend setup: `cd backend && pip install -r requirements.txt`.
- Run backend locally: either run `python -m backend.main` (main starts `uvicorn`) or `uvicorn backend.main:app --reload`.
- Database/migrations: use `python -m backend.migrations.migration_runner up` and related commands documented in [backend/README.md](backend/README.md#L1).

5) Tests and CI hints
- Backend tests use `pytest`/`pytest-asyncio`. Run from repo root: `pytest backend/ -q`.
- Frontend tests: `flutter test` and integration tests via `flutter drive` or `patrol` as configured in `pubspec.yaml`.

6) Integration & external dependencies
- Mobile uses `supabase_flutter`, camera/image packages, and Firebase/Supabase backends — review `pubspec.yaml` deps for feature scope.
- Backend uses `fastapi`, `uvicorn`, `pydantic`, `google-cloud-vision`, and `google-cloud-storage` — see `backend/requirements.txt` for exact versions.
- Storage and auth depend on a service account JSON at `backend/config/firebase-key.json` per `backend/README.md`; DO NOT include secrets in patches.

7) Coding patterns and pitfalls to respect
- Preserve async patterns: backend routes, services, and migrations are async — keep async/await consistent.
- Centralized error handling: raise project-specific exceptions from `backend/utils/exceptions.py` and let handlers in `backend/main.py` convert to HTTP responses.
- Avoid global or hard-coded env access; use `get_settings()` in `config/` to read config values.
- Frontend state: mix of `provider` + local widget state; prefer minimal, focused changes and reuse existing widgets in `lib/widgets/`.

8) Useful file references (examples)
- Backend main & handlers: [backend/main.py](backend/main.py#L1)
- Backend migrations: [backend/migrations/](backend/migrations/)
- Backend README & setup: [backend/README.md](backend/README.md#L1)
- Flutter pubspec and deps: [pubspec.yaml](pubspec.yaml#L1)
- Flutter entry & routing: [lib/main.dart](lib/main.dart#L1) and [lib/router/](lib/router/)

9) How to propose changes in PRs
- Keep PRs focused (single area: UI, backend service, migration). Include: brief summary, updated files list, migration steps if DB changes, and test commands to run locally.
- For backend DB or auth changes add a migration in `backend/migrations/` and document how to run `migration_runner up`.

10) What the agent should ask the human
- When secrets/config needed: ask for a `.env` example values or confirm using test credentials.
- For schema changes: confirm migration naming and whether rollback is required.
- For UX changes that affect many screens: ask which target platforms and whether accessibility adjustments are required.

If anything here is unclear or you want additional examples (e.g., typical PR template, a sample migration), say which area to expand and I will iterate.
