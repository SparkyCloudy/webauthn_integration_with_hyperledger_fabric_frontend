# Sprint 1 Progress

## Phase 1 - Auth and state foundation
- Extended auth domain/model state with `isEnrollmentCompleted`.
- Added local persistence marker for enrollment completion per user.
- Added repository + usecase wiring for enrollment completion checks/updates.
- Added auth store logic for:
  - Domain allowlist gating (`@gmail.com`, `@pnb.ac.id`)
  - Enrollment retry tracking (max 5)
  - Enrollment lock state
  - First-device completion transition

## Phase 2 - Routing and UX flow
- Added `/enrollment` route and `EnrollmentPage` UI.
- Implemented middleware gate behavior:
  - Logged in + not enrolled -> `/enrollment`
  - Logged in + enrolled -> `/dashboard`
  - Not logged in -> `/auth`
- Updated auth and dashboard pages to respect enrollment state redirects.

## Phase 3 - Contracts and QA artifacts
- Added `docs/sprint-1/backend-contract.md` for identity API contracts (`/auth/google`, enrollment, WebAuthn register/verify).
- Added `docs/sprint-1/qa-matrix.md` for critical, negative, and UX acceptance scenarios.

## Phase 4 - Sprint handoff artifacts
- Added `docs/sprint-1/done.md`.
- Updated `PROJECT_BRIEF.md` Sections 7 and 8 to reflect Sprint 1 implementation status and next focus.

## Phase 5 - Next Sprint 1 slice (planned)
- Next feature in Sprint 1: **Admin View identity registration**.
- Scope: admin-only route guard, single-user provisioning form, domain validation, loading/success/error states, provisioning confirmation result, and backend provisioning contract + QA docs.
- Sprint 2 will not be created until explicitly requested by producer.

## Phase 6 - Slice 2 implementation (Admin View provisioning)
- Added role-aware auth model/entity support (`role`, `isAdmin`) and preserved role from JWT/session restoration.
- Added admin provisioning feature module under `lib/features/admin_provisioning/` with:
  - Remote datasource + repository + usecase wiring.
  - Flutter Triple store for domain validation and deterministic request states.
  - Admin provisioning page (`/admin/provisioning`) with single-user form (email + role), submit state handling, and result confirmation details.
- Added route wiring and guards:
  - New route: `/admin/provisioning`.
  - `RoleAccessGuard` now blocks non-admin users from admin provisioning route.
  - Dashboard now exposes provisioning action for admin users only.
- Updated Sprint 1 docs:
  - `docs/sprint-1/backend-contract.md` with admin provisioning endpoint contract.
  - `docs/sprint-1/qa-matrix.md` with admin provisioning critical/negative/UX checks.
- Workflow limitation captured:
  - Git branching and `gh issue list` checks are blocked in this workspace because the directory is not a Git repository.

## Validation status
- `flutter analyze`: passes.
- `flutter test`: fails due external dependency compatibility in test runtime (`google_identity_services_web`, `dio_web_adapter`) before app-level test execution.
