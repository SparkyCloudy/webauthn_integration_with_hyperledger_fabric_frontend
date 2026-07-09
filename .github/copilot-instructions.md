# Copilot Instructions

## Build, test, and lint

Run commands from the repository root.

- Install dependencies: `flutter pub get`
- Lint/static analysis: `flutter analyze`
- Run all tests: `flutter test`
- Run one test file: `flutter test test/widget_test.dart`
- Run one specific test case: `flutter test test/widget_test.dart --plain-name "Counter increments smoke test"`
- Regenerate JSON serialization code after model changes: `dart run build_runner build --delete-conflicting-outputs`
- Build web app: `flutter build web`

## High-level architecture

- App bootstrap starts in `lib/main.dart`: `ServiceProvider.initialize()` runs before `runApp()`, loads `.env`, initializes `GoogleSignInPlugin`, and commits global dependencies into `AutoInjector`.
- Global dependencies are centralized in `lib/core/services/service_provider.dart` (logger, shared preferences cache, `HttpClient`, and a singleton `AuthStore`).
- Routing is defined in `lib/core/routes/app_router.dart` with two `ShellRoute` branches:
  - Unauthenticated branch (`/auth`) guarded by `RoleBasedRedirect`.
  - Authenticated branch (`/dashboard`) guarded by `TryRestoreSession` then `RoleAccessGuard`.
- Middleware chaining is a first-class pattern (`RouteMiddleware` + `MiddlewareHandler` in `lib/core/routes/route_middleware.dart`) and all route guards plug into that chain.
- Auth is implemented as a Clean Architecture feature slice under `lib/features/auth/`:
  - `presentation/stores/auth_store.dart` (Flutter Triple store) orchestrates Google auth events, backend token exchange, cache updates, and state transitions.
  - `domain/usecases/auth_usecases.dart` provides one-usecase-per-action wrappers.
  - `data/repositories/auth_repository_impl.dart` coordinates local and remote data sources.
  - `data/datasources/auth_remote_data_source.dart` calls backend `/auth/google` via the core `HttpClient`.
  - `data/datasources/auth_local_data_source.dart` reads/writes cached JWT and decodes it into `UserModel`.
- Networking goes through `lib/core/network/dio_http_client.dart`, which merges headers, injects bearer token from storage, normalizes errors, attempts token refresh on `401`, retries failed requests, and redirects to `/auth` when unauthorized.

## Key conventions in this repository

- Follow feature-first Clean Architecture structure exactly (`data/domain/presentation` + `*_module.dart`) for new features under `lib/features/`.
- Use module encapsulation with dual injectors (see `AuthModule`): internal injector for data/repository wiring, export injector for use cases exposed to UI/store.
- Use **Flutter Triple** stores for feature state; wire pages with `ScopedBuilder` and store observers instead of Provider/BLoC/Riverpod patterns.
- Keep route access logic in middleware classes (`RouteMiddleware`) rather than embedding auth checks directly in page builders.
- Reuse the existing auth token storage key (`token`) when integrating with auth/session-aware code.
- Preserve import style used across the codebase:
  - Use `show` to limit imported symbols.
  - Use relative imports within a feature/core subtree.
  - Use `package:` imports when crossing between `core/` and `features/` or importing third-party packages.
- Keep logging explicit and level-based (`d/i/w/e`) via injected `Logger`; avoid ad-hoc prints.
- For data models, keep `json_serializable` pattern (`@JsonSerializable`, `part '*.g.dart'`) and regenerate `*.g.dart` files with `build_runner` after schema changes.
