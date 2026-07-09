# Sprint 1 Done - Slice 1 + Slice 2 (Frontend Repo Scope)

## Completed
### Slice 1 - Identity Bootstraping UI flow
1. Added identity enrollment state in auth domain/model/store.
2. Implemented login domain allowlist gating for `@gmail.com` and `@pnb.ac.id`.
3. Implemented enrollment retry tracking with lock state (max 5 attempts).
4. Added `/enrollment` route and first-device enrollment UI flow.
5. Implemented route middleware behavior for:
   - signed-out -> `/auth`
   - signed-in + pending enrollment -> `/enrollment`
   - signed-in + completed enrollment -> `/dashboard`

### Slice 2 - Admin View identity registration
1. Added role-aware auth user model/entity state (`role`, `isAdmin`).
2. Added admin-only provisioning route `/admin/provisioning` with guard enforcement.
3. Implemented new feature module `lib/features/admin_provisioning/`:
   - datasource, repository, usecase, and Flutter Triple store.
   - single-user provisioning form (email + role).
   - strict domain validation (`@gmail.com`, `@pnb.ac.id`).
   - loading/success/error submit states.
   - provisioning confirmation with credential dispatch status.
4. Added admin entrypoint on dashboard for authorized users.
5. Updated backend contract and QA matrix for admin provisioning scenarios.
6. Updated sprint progress tracking and `PROJECT_BRIEF.md` sections 7 and 8.

## Validation
- `flutter analyze` passed.
- `flutter test` remains blocked before app test execution due external dependency compatibility in pub cache (`google_identity_services_web`, `dio_web_adapter`).

## Remaining follow-up
1. QA sign-off for Slice 2 critical scenarios.
2. Backend parity confirmation for `/admin/provisioning/users` contract.
3. Resolve test runtime dependency compatibility so CI can execute widget/unit tests.
