# Sprint 1 Plan - Identity Bootstrap (Google OAuth2 + Fabric CA Enrollment)

## Problem and approach
We need a production-ready identity flow that starts from admin-controlled account provisioning, allows Google OAuth2 login only for pre-registered users, and completes first-device cryptographic enrollment using Fabric CA and WebAuthn PRF-backed key wrapping.  
This sprint is cross-team (Frontend, Backend, QA, DevOps support) and focuses on shipping the end-to-end identity baseline with clear contracts and safe rollout controls.

## Sprint objective
Deliver a working first-pass identity lifecycle:
1. Admin registers user email (no self-registration).
2. Backend creates Fabric CA identity (`enrollmentId`, `enrollmentSecret`) and sends credentials to user email.
3. User logs in with Google OAuth2 (only if pre-registered).
4. On first login, user submits enrollment info.
5. Backend generates CSR, enrolls against Fabric CA, receives cert materials.
6. Browser performs WebAuthn verification for first-device registration.
7. Backend encrypts/stores private key material using WebAuthn PRF-derived protection for future transaction signing workflows.

## Policy decisions confirmed
1. Enrollment credentials are **single-use**.
2. Credentials are considered consumed only after **successful first WebAuthn device setup** is bound to the account.
3. Before that success point, retries are allowed under a controlled failure threshold.

## Scope
### In scope
- Identity lifecycle design and implementation planning across frontend/backend.
- Frontend flows for enrollment challenge UX and first-device binding UX.
- Backend API contracts and processing flow for Fabric CA enrollment.
- Security acceptance criteria and QA plan for identity and session edge cases.

### Out of scope
- Full academic module development (KRS/KHS/etc.) except identity-related routing placeholders.
- Non-identity blockchain transaction features.
- Multi-device lifecycle management beyond first-device registration baseline.

## GitHub issue baseline
- Repository-level issue audit is **pending** (workspace is not currently connected as a Git repository for issue querying in this session).
- Action: run issue sync once repository remote is available, then map open bugs into this sprint backlog.

## Prioritized tasks
1. **P0 - Identity policy freeze (Product + Backend + Security)**
   - Finalize rules: pre-registered email only, allowed domain policy, first-login enrollment requirements, fallback/lockout behavior.
2. **P0 - Admin provisioning workflow spec (Backend + Product)**
   - Define admin action contract to create user + Fabric CA identity and email enrollment credentials.
3. **P0 - Google login gating by registration state (Backend + Frontend)**
   - Ensure successful Google login is accepted only for users provisioned by admin.
4. **P0 - First-login enrollment API chain (Backend)**
   - CSR generation, Fabric CA enrollment call, response handling, error model, audit logging.
5. **P0 - Frontend enrollment UX (Frontend + UX)**
   - Enrollment form, validation, submission states, recovery messaging, session continuity.
6. **P0 - WebAuthn first-device registration flow (Frontend + Backend)**
   - Challenge exchange, verifier flow, PRF usage contract, failure handling.
7. **P1 - Private key protection and storage contract (Backend + Security)**
   - Server-side encryption flow definition using WebAuthn PRF-derived material and key lifecycle constraints.
8. **P1 - QA matrix and threat-focused tests (QA)**
   - Functional, negative, and abuse-case tests across login/enrollment/device-binding path.
9. **P2 - Telemetry and operational runbook (DevOps + Backend + QA)**
   - Logs, correlation IDs, alerting thresholds, and incident triage notes for identity failures.

## Deliverables
- End-to-end sequence diagram for identity lifecycle.
- API contract set (admin provision, login gate, enrollment submit, WebAuthn challenge/verify).
- Frontend flow spec + copy deck for enrollment and device-binding states.
- Security controls checklist.
- QA test suite definition and release sign-off checklist.

## Success criteria
1. Only admin-provisioned users can complete Google login into the system.
2. First login enforces enrollment info submission before access to protected modules.
3. Enrollment succeeds through Fabric CA path with explicit, user-safe error handling.
4. First-device WebAuthn registration completes and backend persists encrypted key material.
5. QA validates critical cases: invalid enrollment secret, expired secret, replay attempts, WebAuthn cancel/fail, partial enrollment recovery.
6. Observability exists for each stage (provision -> login -> enrollment -> device bind).
7. Enrollment credentials cannot be reused after first successful WebAuthn setup.

## Risks and mitigations
- **Risk:** Enrollment secrets leaked via insecure email handling.  
  **Mitigation:** Short TTL, one-time usage, forced regeneration on failure threshold.
- **Risk:** Browser/WebAuthn capability variance.  
  **Mitigation:** Capability pre-check + deterministic fallback messaging and support path.
- **Risk:** Identity dead-ends from partial failures.  
  **Mitigation:** Idempotent enrollment APIs + resumable state machine.
- **Risk:** Scope creep into full transaction signing in Sprint 1.  
  **Mitigation:** Hard sprint gate: identity bootstrap only.

## Team consilium validation
### Kira (Product)
Approved scope split: ship identity bootstrap first; defer non-identity academic workflows.

### Milo (Art/UX)
Requires explicit UX states for trust-sensitive steps: enrollment entry, WebAuthn prompt, failure recovery, and support escalation.

### Nova (Frontend)
Plan is implementable with phased route gating: authenticated state and enrolled-device state must be distinct.

### Sage (Backend)
Valid architecture: admin provisioning + Fabric CA enrollment + WebAuthn verification can be cleanly separated into API stages with audit points.

### Ivy (QA)
Plan is testable if acceptance criteria include negative paths and replay/abuse scenarios.

### Consilium decision
**Validated with conditions:** enforce scope guard (identity only), freeze API contracts early, and block release without QA sign-off on critical identity paths.

## Dev team execution prompt (copy-ready)
You are implementing Sprint 1: Identity Bootstrap.  
Goal: deliver the end-to-end identity lifecycle from admin provisioning to first-device registration.

Constraints:
1. No self-registration.
2. Login via Google OAuth2 only for pre-registered users.
3. First login must require enrollment ID + secret.
4. Backend must perform CSR-based Fabric CA enrollment.
5. First-device registration must use WebAuthn challenge/verification flow.
6. Persist private-key material only in encrypted form tied to WebAuthn PRF-derived protection.
7. Implement explicit error states and resumable flow for partial failures.
8. Treat enrollment credentials as consumed only after successful first-device WebAuthn binding.

Definition of done:
1. Identity lifecycle is executable end-to-end.
2. All P0 acceptance criteria from this plan are met.
3. QA sign-off obtained for critical identity scenarios before merge.

## Open questions for product confirmation
1. Confirm retry threshold before invalidation (recommended default: 5 failed attempts, then require admin re-issue).
2. Confirm domain allowlist: `@gmail.com` and `@pnb.ac.id` (including exact matching and edge-case handling).
3. Recovery flow after lost first device in MVP: admin reset only or user self-service?

## Sprint backlog for future discussion and planning
1. **Identity security policy decision**
   - Finalize retry cap and lockout/reset policy.
   - Proposed baseline: 5 failed attempts -> invalidate credential -> admin re-issue required.
2. **Email domain policy finalization**
   - Proposed allowlist: `@gmail.com` and `@pnb.ac.id`.
   - Confirm strict domain matching rules and treatment for malformed/alias addresses.
3. **Lost-device recovery model**
   - Decide MVP recovery path and ownership model (admin-led vs partial self-service).

## Sprint 1 execution slices
1. **Slice 1 (completed):** Identity Bootstraping UI flow.
2. **Slice 2 (next):** Admin View identity registration.
3. **Slice 3+ (planned):** Continue additional Sprint 1 identity workflows per producer direction.

## Slice 2 execution plan (locked scope)
### In scope (P0)
1. **Admin-only Provisioning page + route guard**
   - Only admin role can access the screen and perform provisioning.
2. **Single-user provisioning form**
   - Input: email and role (if role is required by final backend contract).
3. **Domain validation enforcement**
   - Accept only `@gmail.com` and `@pnb.ac.id`.
4. **Provisioning request-state UX**
   - Explicit loading, success, and error states with readable error messaging.
5. **Provisioning confirmation result**
   - Show identity creation confirmation and credential dispatch status (or explicit pending state).
6. **Contract + QA artifacts**
   - Update backend provisioning contract and QA matrix specifically for admin provisioning flow.

### Acceptance criteria for Slice 2
1. Non-admin users cannot access the provisioning route.
2. Admin can submit one user provisioning request from UI.
3. Invalid email domains are blocked before submission.
4. User sees deterministic loading/success/error states for every submit attempt.
5. Success response communicates whether credentials were sent or pending delivery.
6. Slice includes updated `backend-contract.md` and `qa-matrix.md` entries for admin provisioning.

### Out of scope for Slice 2
1. Bulk import or batch provisioning.
2. User edit/delete lifecycle.
3. Credential resend flow.
4. Admin analytics/reporting dashboard.
