# PROJECT_BRIEF

## 1. Project Identity

- **Project Name:** SIAKAD (Academic Information System Frontend)
- **Frontend Platform:** Flutter Web (target baseline: Flutter 3.41)
- **Backend Bridge (planned):** Spring Boot + Fabric Gateway
- **Blockchain Target (planned):** Hyperledger Fabric (permissioned), with IPFS for selected document flows
- **Current Phase:** Sprint 1 identity bootstrap across frontend/backend coordination (implementation in this repo remains Flutter-side)

## 2. Problem Statement

Academic operations (student records, enrollment, schedules, grades, approvals, and document verification) need a single web interface with clear workflows and auditable transaction history. The immediate need is a production-ready frontend foundation that can later integrate with Spring Boot APIs and permissioned blockchain-backed transactions.

## 3. Product Vision

Deliver a role-aware academic web app that is:

1. **Usable now** with stable auth/session UX and modular feature navigation.
2. **Scalable later** with clean integration points for backend APIs and Fabric transaction flows.
3. **Trustable long-term** by designing frontend flows that map cleanly to auditable backend events.

## 4. Scope and Boundaries

### In Scope (Current Phase)

- Flutter Web frontend architecture and UI implementation.
- Identity lifecycle UX: Google login gating, first-login enrollment input, device-binding prompts.
- Cross-team API and security contract definition for Fabric CA enrollment and WebAuthn-backed key protection.
- Backend-facing documentation and sequencing for admin provisioning and cryptographic identity setup.

### Out of Scope (Current Phase)

- Full academic feature expansion beyond identity bootstrap.
- Non-identity blockchain transaction features.
- Production infrastructure hardening outside sprint-critical identity operations.

## 5. Users and Primary Journeys

- **Student:** Login, view profile, academic status, KRS/KHS, schedule, announcements.
- **Lecturer:** Login, view teaching schedule, class roster, grade input status.
- **Academic Staff/Admin:** Login, manage approvals, monitor academic workflows, audit activity.

Primary journey for this phase: **secure login -> role-aware landing -> clear navigation to module placeholders with progressive implementation.**

## 6. Brainstorm (AI Team Orchestration Consilium)

### Kira (Product)

- Ship value by slicing features vertically: **Auth hardening -> Dashboard shell -> Core academic read flows**.
- Keep blockchain invisible to users at UI level; expose it as trust/audit metadata, not complexity.

### Milo (Art/UX)

- Build a clean design system early (tokens, spacing, typography, status colors).
- Prioritize readability for data-heavy screens (tables, filters, detail drawers, timeline cards).

### Nova (Frontend)

- Keep strict feature-based Clean Architecture + Flutter Triple stores + AutoInjector modules.
- Introduce reusable shell layout and route guards before adding many pages.

### Sage (Backend Liaison)

- Freeze frontend API contract docs per module now, including auth, pagination, error schema, and audit metadata fields.
- Document Fabric/IPFS integration points as backend backlog items, not frontend blockers.

### Ivy (QA)

- Define acceptance criteria per feature from day one (loading, empty, error, unauthorized states).
- Add role-path checks and session-restore scenarios as mandatory regression cases.

### Brainstorm Decisions

1. Sprint 1 is approved as a cross-team identity bootstrap effort.
2. Admin-provisioned identity + Google OAuth2 login gating + Fabric CA enrollment + first-device binding are the critical path.
3. Non-identity academic workflows are deferred until identity baseline is stable.

## 7. Current State (As of 2026-05-15)

- Google OAuth2 sign-in is wired; `id_token` is exchanged with backend for custom tokens.
- Session/token handling exists in frontend with Dio client and refresh attempt on `401`.
- Routing uses middleware chain with enrollment-aware redirects (`RoleBasedRedirect`, `TryRestoreSession`, `RoleAccessGuard`).
- Frontend enrollment UX is implemented (`/enrollment`) with credential input, retry tracking, and lock state.
- Frontend domain allowlist gating is enforced for `@gmail.com` and `@pnb.ac.id`.
- Enrollment completion marker is persisted per user on the frontend side.
- Dashboard access is gated by enrollment completion state.
- Auth user model now carries `role` and role-aware checks.
- Admin provisioning route `/admin/user-management` is implemented with admin-only route guard.
- Admin provisioning UI supports single-user registration (email + role), domain validation, request states, and registration result confirmation.
- Project follows feature-first structure (`auth`, `dashboard`) with Flutter Triple and AutoInjector patterns.
- Backend identity workflow coordination artifacts are documented in Sprint 1 docs (`backend-contract.md`, `qa-matrix.md`) including admin provisioning contracts.
- Sprint 1 implementation slice completed: Identity Bootstraping UI flow.
- Sprint 1 implementation slice completed: Admin View identity registration (frontend scope).

## 8. Active Sprint State and Next Focus

- **Sprint Name:** Sprint 1 - Identity Bootstrap and Registering...ack
- **Status:** Slice 1 and Slice 2 frontend implementation complete; awaiting QA sign-off and backend integration verification
- **Sprint Goal:** Stabilize Admin View provisioning flow and continue next Sprint 1 identity slices.

### Priority Order

1. QA sign-off for Admin View provisioning critical scenarios.
2. Verify backend endpoint parity with documented admin provisioning contract.
3. Resolve test runtime dependency compatibility blockers (`google_identity_services_web`, `dio_web_adapter`).
4. Continue with next Sprint 1 slices as prioritized by producer direction.

## 9. Frontend Architecture Direction

- Continue with current stack: **GoRouter + middleware chain, Flutter Triple stores, AutoInjector modules, Dio HTTP abstraction**.
- Add feature modules under `lib/features/` using data/domain/presentation separation.
- Keep role access logic centralized in middleware and role-navigation utilities.
- Enforce consistent UI states per page: **loading, loaded, empty, error, unauthorized**.

## 10. Frontend Feature Roadmap (Phased)

### Phase A: Foundation

- Dashboard shell, layout system, shared widgets, role-aware navigation map.

### Phase B: Academic Core (Read)

- Profile summary, schedule view, announcements, basic academic status cards.

### Phase C: Academic Workflows (Action)

- KRS planning UI, approval submission flow, lecturer-grade workflow surfaces.

### Phase D: Audit and Trust UX

- Transaction timeline components and verification badges ready for backend blockchain metadata.

## 11. Backend and Blockchain Documentation Backlog (No Implementation Here)

For each frontend feature, create backend-facing docs that define:

- Endpoint contracts (request/response, auth headers/cookies, pagination, error schema).
- Required claims/roles and permission matrix.
- Audit metadata required from backend (tx id, timestamp, actor, action, verification state).
- Fabric/IPFS mapping notes (which actions should be on-chain, which artifacts should be content-addressed).

## 12. Success Criteria and Definition of Done

A sprint item is done when:

1. Frontend flow is navigable end-to-end with expected UX states.
2. Role/session behavior is explicit and predictable.
3. Module follows architecture conventions (feature module + store + route wiring).
4. Backend contract documentation exists for that module.
5. Scope stays within Sprint 1 identity bootstrap unless explicitly re-prioritized.

## 13. Risks, Dependencies, and Open Questions

### Risks

- Scope creep into non-identity features before identity baseline is stable.
- Designing UI flows without stable API contracts.
- Role matrix ambiguity causing route/feature confusion.

### Dependencies

- Finalized role definitions and permissions.
- Backend token/refresh contract stability.
- API payload conventions for academic entities.

### Open Questions

1. Initial role set for MVP (Student only vs Student + Lecturer + Admin)?
2. Which academic module should be first after shell (Schedule vs KRS vs Announcements)?
3. Should refresh-token behavior be cookie-only or body-token fallback for web compatibility?

## 14. Team Operating Model and Handoff Rules

- Use AI-team orchestration roles for planning and decision-making:
  - **Kira:** Product scope and priorities
  - **Milo:** UX and visual system
  - **Nova:** Frontend implementation architecture
  - **Sage:** Backend contract/spec documentation
  - **Ivy:** QA scenarios and acceptance criteria
- Apply one recurring gate for all requests: **"Is this in scope for this sprint?"**
- No backend coding in this repository during current phase; capture backend needs as docs/backlog items.
- Keep this file updated as the single source of truth, with Sections **7** and **8** updated at each sprint transition.
