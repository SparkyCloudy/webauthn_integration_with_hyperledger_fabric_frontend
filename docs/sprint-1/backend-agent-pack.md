# Sprint 1 Slice 1 + Slice 2 Pack (Backend Agent Handoff)

## Purpose
Single reference doc for backend agent execution, covering completed frontend scope and backend contract expectations for:
1. Slice 1: Identity Bootstraping UI flow
2. Slice 2: Admin View identity registration

---

## Current sprint status
- Sprint: **Sprint 1 - Identity Bootstrap and Provisioning Track**
- Frontend status: **Slice 1 + Slice 2 implemented**
- Current gate: **QA sign-off + backend endpoint parity**

Source of truth aligned with:
- `PROJECT_BRIEF.md` (sections 7 and 8)
- `docs/sprint-1/progress.md`
- `docs/sprint-1/backend-contract.md`
- `docs/sprint-1/qa-matrix.md`
- `docs/sprint-1/done.md`

---

## Scope delivered on frontend

### Slice 1 (completed)
1. Google OAuth login flow integrated with backend token exchange (`/auth/google`).
2. Enrollment-gated routing:
   - signed out -> `/auth`
   - signed in + not enrolled -> `/enrollment`
   - signed in + enrolled -> `/dashboard`
3. Enrollment UI + retry/lock behavior (policy target: max 5 failed attempts).
4. Allowed domain policy in UI/auth flow: `@gmail.com`, `@pnb.ac.id`.

### Slice 2 (completed)
1. Admin-only provisioning route and access guard:
   - `/admin/provisioning` is blocked for non-admin users.
2. Single-user admin provisioning form:
   - inputs: `email`, `role`
3. Domain validation in provisioning UI:
   - only `@gmail.com` and `@pnb.ac.id`
4. Deterministic request states:
   - submitting, success, error
5. Success confirmation card includes:
   - identity status
   - credential dispatch status (`sent` or `pending`)
6. Auth state now includes role context:
   - `role`
   - `isAdmin`

---

## Backend endpoints required (Sprint 1)

## 1) Google login exchange
- **POST** `/auth/google`
- Request:
```json
{
  "id_token": "string"
}
```
- Success `200`:
```json
{
  "access": "jwt"
}
```
- Error expectations:
  - `401` invalid/expired token
  - `403` non-provisioned user or blocked domain

## 2) Admin identity provisioning (Slice 2 critical)
- **POST** `/admin/provisioning/users`
- Headers: `Authorization: Bearer <access>`
- Request:
```json
{
  "email": "user@example.com",
  "role": "student"
}
```
- Rules:
  - caller role must be `admin`
  - allowed domains only: `@gmail.com`, `@pnb.ac.id`
  - single-user only (no batch in Sprint 1)
- Success `201`:
```json
{
  "status": "created",
  "email": "user@example.com",
  "role": "student",
  "enrollment_id": "enroll-abc123",
  "credential_dispatch_status": "sent",
  "message": "Identity created and credentials sent"
}
```
- Error expectations:
  - `400` payload/domain validation failure
  - `401` missing/expired auth
  - `403` caller not admin
  - `409` already provisioned

## 3) Enrollment submit
- **POST** `/auth/enrollment/submit`
- Headers: `Authorization: Bearer <access>`
- Request:
```json
{
  "enrollment_id": "string",
  "enrollment_secret": "string"
}
```
- Success `200`:
```json
{
  "status": "accepted",
  "webauthn_required": true,
  "challenge_id": "string"
}
```

## 4) WebAuthn registration options
- **POST** `/auth/webauthn/register/options`
- Headers: `Authorization: Bearer <access>`

## 5) WebAuthn registration verify
- **POST** `/auth/webauthn/register/verify`
- Headers: `Authorization: Bearer <access>`

---

## Global policy constraints
1. No self-registration.
2. Only admin-provisioned users may authenticate.
3. Allowed domains: `@gmail.com`, `@pnb.ac.id`.
4. Enrollment credentials are single-use.
5. Credentials are consumed only after successful first WebAuthn setup.
6. Retry target policy: 5 failed attempts then invalidation (admin re-issue).

---

## Standard error response format
```json
{
  "message": "string",
  "status_code": 400,
  "errors": [
    "string"
  ]
}
```

---

## Audit fields expected from backend
- `actor_user_id`
- `email`
- `target_email`
- `target_role`
- `action`
- `status`
- `attempt_count`
- `tx_reference`
- `created_at`

---

## QA acceptance targets to satisfy backend parity
1. Non-admin cannot access/execute provisioning (`403` path works).
2. Admin provisioning rejects bad domain with explicit message.
3. Duplicate provision attempts return `409`.
4. Provisioning success includes dispatch status (`sent`/`pending`).
5. Enrollment and WebAuthn chain preserves expected statuses and error shapes.

---

## Known blockers / operational notes
1. Frontend static analysis passes.
2. Test runtime is currently blocked by external dependency compatibility (`google_identity_services_web`, `dio_web_adapter`) before app-level tests run.
3. Local workspace here is not connected as a Git repo, so issue sync/PR flow was not executable in this environment.

---

## Copy-ready brief for backend agent
Implement and verify Sprint 1 backend parity for identity bootstrap + admin provisioning.
Prioritize `/admin/provisioning/users` contract compliance (authz, domain validation, duplicate handling, response schema), then complete enrollment submit and WebAuthn registration endpoints with the documented error format and audit fields. Ensure all critical QA scenarios in this pack are executable end-to-end.
