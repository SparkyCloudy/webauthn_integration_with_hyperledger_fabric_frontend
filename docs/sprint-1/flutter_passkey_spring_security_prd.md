# PRD: Flutter Passkey UI Integration with Spring Security 7 (Spring Boot 4.0.5)

> **Supersedes (in part):** [flutter_webauthn_integration_frontend_prd.md](flutter_webauthn_integration_frontend_prd.md)
> **Relates to:** [backend-contract.md](backend-contract.md), [PROJECT_BRIEF.md](../../PROJECT_BRIEF.md), [AGENTS.md](../../AGENTS.md)
> **Status:** Draft for review
> **Owner area:** Sprint 1 — Identity Bootstrap, follow-on slice
> **Author date:** 2026-05-24

---

## 1. Objective & Delta from Prior PRD

Implement the Flutter Web UI for passkey **registration** and **authentication** against **Spring Security 7.x's built-in WebAuthn endpoints** (shipped with Spring Boot 4.0.5). The frontend issues `navigator.credentials.create()` and `navigator.credentials.get()` calls and exchanges JSON with Spring Security's default URLs — **no custom WebAuthn endpoints on the backend.**

### What changed vs. the original PRD
| Area | Old PRD | This PRD |
|---|---|---|
| Backend endpoints | Custom `/auth/webauthn/register/options`, `/auth/webauthn/register/verify`, `/auth/webauthn/authenticate/*` | **Spring Security defaults**: `/webauthn/register/options`, `/webauthn/register`, `/webauthn/authenticate/options`, `/login/webauthn` |
| Session/Auth mode | Custom JWT bearer for everything | **JWT-only, fully stateless** — backend is `SessionCreationPolicy.STATELESS` + CSRF disabled. Spring's WebAuthn defaults (which assume HttpSession) require backend customizations (see §6.3) |
| TLS assumption | Implicit | Explicit: both Spring and Flutter dev/prod run over **HTTPS** with trusted certs (folder `certs/` already present) |
| PRF / Fabric key wrapping | First-class scope | **Deferred** — Spring Security 7's default WebAuthn config does not expose the PRF extension. Fabric private-key wrapping is split into a follow-up slice |
| Recovery model | Vague ("Google is recovery") | Explicit: admin-led re-provisioning when the last device is lost (see §7) |
| Error taxonomy | Absent | Typed `WebAuthnFailure` mapped from DOMException + HTTP error (see §5.4) |
| Folder structure | Generic | Matches [AGENTS.md](../../AGENTS.md): `features/auth/{data,domain,presentation}` with `*_module.dart` |

---

## 2. In Scope / Out of Scope

### In scope (this slice)
1. Frontend JS-interop wrapper for `navigator.credentials.create/get` (Flutter Web only).
2. Passkey **enrollment** flow tied to the existing `/enrollment` page — final step of first-login.
3. Passkey **sign-in** flow on `/auth` ("Sign in with passkey" button).
4. **Security portal** page (`/profile/security`) for listing and labeling registered credentials, and registering additional devices.
5. CSRF token plumbing, session-cookie handling, and JWT bridge handshake.
6. Premium UI per design system (Outfit/Inter, emerald, glassmorphic — unchanged from prior PRD).
7. Browser capability pre-check + non-blocking telemetry hooks.

### Out of scope (this slice)
1. PRF extension and private-key wrapping for Fabric signing (separate slice).
2. AAGUID → vendor icon mapping (placeholder generic icon used; flagged as P2 enhancement).
3. Conditional UI (autofill-style passkey selection). May land later if Safari/Chrome thresholds met.
4. Multi-device lifecycle: rename/revoke beyond delete; cross-device re-binding workflows.
5. Mobile / native iOS/Android passkey flows (project is Flutter Web for this phase).

---

## 3. Spring Security 7 Endpoint Surface (Reference)

> These are the **built-in** endpoints registered when `httpSecurity.webAuthn(...)` is enabled. The frontend calls them directly. The contract below documents the **observed** shape that the frontend must conform to; the backend team should not customize these unless explicitly negotiated.

| # | Method | URL | Purpose | Body (request → response) |
|---|---|---|---|---|
| R1 | `POST` | `/webauthn/register/options` | Get creation options | `{}` → `PublicKeyCredentialCreationOptions` JSON (Spring's serialization — `challenge`, `user.id`, `excludeCredentials[].id` are **base64url strings**, not BufferSources) |
| R2 | `POST` | `/webauthn/register` | Submit credential to register | `{ publicKey: { credential: <RegistrationResponseJSON>, label: "<user-chosen device name>" } }` → `{ "verified": true }` (or 400) |
| A1 | `POST` | `/webauthn/authenticate/options` | Get assertion options | `{}` → `PublicKeyCredentialRequestOptions` JSON |
| A2 | `POST` | `/login/webauthn` | Submit assertion | `{ id, rawId, response: { clientDataJSON, authenticatorData, signature, userHandle }, clientExtensionResults, type, authenticatorAttachment }` → 200 with session cookie set, or 401 |

**Notes:**
- **CSRF is disabled** in the backend `SecurityFilterChain` (confirmed). No `X-XSRF-TOKEN` header is required. The frontend sends only the JWT `Authorization: Bearer …` header on authenticated calls.
- **R1 and R2 require an authenticated JWT** (the user has just completed Google OAuth2 + enrollment validation). The existing `JwtAuthenticationFilter` populates `SecurityContextHolder` so Spring's WebAuthn filters see the principal.
- **A1 and A2 are unauthenticated** — they are the sign-in flow itself. The backend `SecurityFilterChain` must explicitly `.permitAll()` these two paths; currently the config falls through to `.anyRequest().authenticated()`, which will reject them. **This is backend delta B0 (see §10).**
- **Stateless challenge storage.** Spring Security's default `*OptionsRepository` stores the WebAuthn challenge in `HttpSession`, which is incompatible with `SessionCreationPolicy.STATELESS`. The backend must provide custom `PublicKeyCredentialCreationOptionsRepository` and `PublicKeyCredentialRequestOptionsRepository` beans backed by a short-TTL store (in-memory cache, Redis, or DB). See §6.3 and backend delta B9.
- **JWT minting on assertion.** `/login/webauthn` must return access + refresh JWTs in the response body (not a session cookie). Backend must register a custom `AuthenticationSuccessHandler` on the `WebAuthnAuthenticationFilter`. See §6.4 and backend delta B3.
- Spring Security uses **base64url string** encoding in JSON for all `BufferSource` fields. The JS helper must decode/encode using `base64url` (no padding) — this is the W3C "JSON serialization" convention, but verify against Spring's wire output during integration.

---

## 4. UX Flows

### 4.1 First-time enrollment (continues from existing `/enrollment` page)
```mermaid
sequenceDiagram
  participant U as User
  participant F as Flutter
  participant SS as Spring Security
  U->>F: Submit enrollment credentials (existing flow)
  F->>SS: POST /auth/enrollment/submit (existing)
  SS-->>F: 200 { webauthn_required: true }
  F->>U: "Register your device" screen
  U->>F: Tap "Register passkey"
  F->>SS: POST /webauthn/register/options
  SS-->>F: PublicKeyCredentialCreationOptions
  F->>F: navigator.credentials.create(...) (OS biometric prompt)
  F->>SS: POST /webauthn/register { credential, label }
  SS-->>F: { verified: true }
  F->>F: Mark enrollment complete, route to /dashboard
```

### 4.2 Returning sign-in (`/auth` page)
```mermaid
sequenceDiagram
  participant U as User
  participant F as Flutter
  participant SS as Spring Security
  U->>F: Tap "Sign in with passkey"
  F->>SS: POST /webauthn/authenticate/options
  SS-->>F: PublicKeyCredentialRequestOptions (challenge handle returned to client)
  F->>F: navigator.credentials.get(...) (OS prompt)
  F->>SS: POST /login/webauthn { assertion }
  SS-->>F: 200 { access, refresh } via custom AuthenticationSuccessHandler
  F->>F: Persist JWTs, navigate to /dashboard
```
No session cookie is set; the response body carries the JWT pair, matching the existing `/api/auth/google` and `/api/auth/refresh` contract.

### 4.3 Security portal (`/profile/security`)
Authenticated page accessible from the user menu. Allows:
- **List** registered passkeys: `device_label`, `created_at`, `last_used_at`, `is_current` flag.
- **Register an additional device** (reuses 4.1 with `excludeCredentials` populated so re-registering the same authenticator is blocked).
- **Delete** a passkey (with confirmation; blocks deletion of last remaining passkey unless re-enrollment is offered).

> **Backend extension needed:** Spring Security's WebAuthn module persists credentials in `UserCredentialRepository`, but does **not** ship a default `GET /webauthn/credentials` endpoint. We require the backend to expose a thin custom endpoint `GET /api/me/passkeys` and `DELETE /api/me/passkeys/{credentialId}` — captured in §10 backend deltas.

---

## 5. Frontend Architecture

### 5.1 Folder layout (extends existing `features/auth/`)
```
lib/features/auth/
├── data/
│   ├── datasources/
│   │   ├── webauthn_remote_datasource.dart   # calls Spring's /webauthn/* endpoints via Dio
│   │   └── passkey_remote_datasource.dart    # calls /api/me/passkeys
│   ├── models/
│   │   ├── pk_creation_options_dto.dart      # mirrors Spring JSON shape
│   │   ├── pk_request_options_dto.dart
│   │   ├── registration_response_dto.dart
│   │   ├── assertion_response_dto.dart
│   │   └── passkey_summary_dto.dart
│   └── repositories/
│       ├── webauthn_repository_impl.dart
│       └── passkey_repository_impl.dart
├── domain/
│   ├── entities/
│   │   ├── passkey_summary.dart
│   │   └── webauthn_failure.dart             # sealed union (see §5.4)
│   ├── repositories/
│   │   ├── webauthn_repository.dart
│   │   └── passkey_repository.dart
│   └── usecases/
│       ├── register_passkey_usecase.dart
│       ├── sign_in_with_passkey_usecase.dart
│       ├── list_passkeys_usecase.dart
│       └── delete_passkey_usecase.dart
├── presentation/
│   ├── stores/
│   │   ├── passkey_register_store.dart       # Triple
│   │   ├── passkey_signin_store.dart         # Triple
│   │   └── passkey_manage_store.dart         # Triple
│   └── widgets/
│       ├── passkey_card.dart
│       ├── biometric_loader.dart
│       └── webauthn_unsupported_banner.dart
├── pages/
│   ├── login_page.dart                       # existing; add passkey button
│   ├── enrollment_page.dart                  # existing; add "Register device" step
│   └── security_portal_page.dart             # new
└── auth_module.dart                          # extended bindings

lib/core/crypto/
├── webauthn_interop.dart                     # dart:js_interop bindings
├── webauthn_service.dart                     # Dart-facing API over the interop
└── base64url.dart                             # encode/decode helpers (no padding)

web/
├── webauthn_helper.js                        # thin wrapper around navigator.credentials
└── index.html                                 # add <script> tag
```

### 5.2 JS-interop wrapper (`web/webauthn_helper.js`)
- Exports two functions: `window.siakadWebAuthn.create(optionsJson)` and `window.siakadWebAuthn.get(optionsJson)`.
- Performs base64url → ArrayBuffer decoding for: `challenge`, `user.id`, every `excludeCredentials[].id`, every `allowCredentials[].id`.
- Performs ArrayBuffer → base64url encoding for the response fields (`rawId`, `clientDataJSON`, `attestationObject`, `authenticatorData`, `signature`, `userHandle`).
- Returns plain JSON (no BufferSources) so the Dart side can `json.encode` it directly.
- Wraps the Promise rejection into a tagged object: `{ ok: false, errorName: e.name, errorMessage: e.message }`.

### 5.3 Triple stores
Three stores, one per ceremony. Each exposes:
- `state`: `PasskeyState` value object (current step, current passkey list where applicable).
- `error`: `WebAuthnFailure` sealed class (see §5.4).
- `loading`: bool (use Triple's built-in `isLoading`; do **not** call `setLoading()` inside `execute()` — that was a bug in the prior PRD's snippet).

### 5.4 Error taxonomy (`webauthn_failure.dart`)
Sealed Dart class with cases below. Each maps to one or more sources (DOMException name, HTTP status, network failure) and ships a localized user message.

| Case | Trigger | User message (id) | Recoverable? |
|---|---|---|---|
| `NotSupported` | No `navigator.credentials` or browser < min version | `passkey.error.notSupported` | No — show fallback to Google sign-in |
| `Cancelled` | DOMException `NotAllowedError` (user cancelled, timeout) | `passkey.error.cancelled` | Yes — show retry |
| `AlreadyRegistered` | DOMException `InvalidStateError` during create | `passkey.error.alreadyRegistered` | Yes — direct to sign-in |
| `NoCredential` | DOMException `NotAllowedError` on get when allowCredentials empty matches | `passkey.error.noCredential` | Yes — offer Google sign-in |
| `SecurityError` | RP ID mismatch, insecure origin | `passkey.error.security` | No — log + show contact support |
| `ChallengeExpired` | HTTP 400/401 from `/webauthn/register` or `/login/webauthn` after the options TTL elapsed (custom OptionsRepository expiry) | `passkey.error.challengeExpired` | Yes — restart the ceremony from options call |
| `BackendRejected` | HTTP 400/401/500 from `/webauthn/*` for any other reason | `passkey.error.backendRejected` | Sometimes — surface backend `errors[]` |
| `Network` | Dio `DioException` (no response) | `passkey.error.network` | Yes — retry |
| `Unknown` | Catch-all | `passkey.error.unknown` | Yes |

---

## 6. Cross-cutting concerns

### 6.1 TLS & origin
- Dev frontend serves on `https://localhost:5173` (or current dev port — confirm in `certs/`).
- Dev backend serves on `https://localhost:8443` (placeholder — confirm with backend team).
- **Spring Security `webAuthn(...)` requires explicit `rpId` and `allowedOrigins`.** Backend must configure:
  - `rpId = "localhost"` (dev) / `"siakad.pnb.ac.id"` (prod)
  - `allowedOrigins = ["https://localhost:5173"]` (dev) / production origin(s)
- The browser will refuse the ceremony if origin/RP ID don't match — capability check must surface this clearly.
- Self-signed certs in `certs/` must be installed in the OS/browser trust store for dev. The browser silently fails WebAuthn on untrusted-origin warnings.

### 6.2 CSRF — **not used**
Backend has `csrf.disable()`. No CSRF interceptor, no `X-XSRF-TOKEN` header, no `XSRF-TOKEN` cookie. The frontend relies entirely on the JWT `Authorization` header for state-changing requests. The PRD's prior `CsrfInterceptor` plan is dropped.

### 6.3 Stateless challenge storage (architectural)
The backend runs `SessionCreationPolicy.STATELESS`. Spring Security's default WebAuthn options repositories store the challenge in `HttpSession`, which **will not work** in this configuration. Without a fix, every register/verify and authenticate/verify pair will fail with "challenge not found."

**Backend solution (delta B9):** register two custom beans replacing the defaults:

```java
@Bean
PublicKeyCredentialCreationOptionsRepository creationOptionsRepository(/* cache */ ...) {
  return new CacheBackedCreationOptionsRepository(/* TTL ~5 min */);
}

@Bean
PublicKeyCredentialRequestOptionsRepository requestOptionsRepository(/* cache */ ...) {
  return new CacheBackedRequestOptionsRepository(/* TTL ~5 min */);
}
```

Each repository keys the stored options by:
- **Registration** (authenticated): the JWT principal's user ID (`Authentication#getName()`), so the same user racing two browser tabs gets only the most recent challenge.
- **Authentication** (anonymous): a server-issued opaque handle returned in the `…/options` response and echoed back by the frontend in a custom header (e.g., `X-Passkey-Challenge-Handle`) on the verify call. The frontend treats the handle as opaque.

> If the backend prefers a simpler path, an alternative is to register a **second `SecurityFilterChain` bean** (with `@Order(1)` and `securityMatcher("/webauthn/**", "/login/webauthn")`) that uses `SessionCreationPolicy.IF_REQUIRED`, while the existing chain stays stateless. Sessions are then created **only** for the brief window of a ceremony. The frontend impact is identical — the cookie is set and consumed within the same flow and never read by app code. **The frontend can support either approach;** the backend team picks one. The PRD's default recommendation is the custom repositories (true statelessness, no cookie churn).

### 6.4 JWT minting on passkey assertion
- `POST /login/webauthn` must respond with `{ "access": "<jwt>", "refresh": "<jwt>" }` — same shape as `/api/auth/google`.
- Backend implements a custom `AuthenticationSuccessHandler` on the `WebAuthnAuthenticationFilter` that:
  1. Reads the authenticated `WebAuthnAuthentication` principal.
  2. Loads / creates the matching SIAKAD `User`.
  3. Calls existing `JwtService.generateAccessToken` / `generateRefreshToken`.
  4. Writes the JSON body and returns `HttpStatus.OK`.
  5. Does **not** touch the response cookies.
- A custom `AuthenticationFailureHandler` should also be set to emit the project's standard error envelope (`{ message, status_code, errors[] }`) so the frontend `WebAuthnFailure` mapping is uniform.

### 6.5 Cookies / `withCredentials`
- With CSRF and sessions both effectively absent, the frontend no longer relies on cookie-based auth. The existing `BrowserHttpClientAdapter(withCredentials: true)` setting is harmless but redundant for this flow — leave it as-is.
- CORS on the backend already sets `allowCredentials = true` and explicit origins; that's compatible.

### 6.6 Browser support matrix
| Browser | Min version | Notes |
|---|---|---|
| Chrome (desktop) | 108+ | Full support |
| Edge | 108+ | Same engine |
| Safari (macOS) | 16+ | Passkeys via iCloud Keychain |
| Safari (iOS) | 16+ | Same |
| Firefox | 122+ | WebAuthn level 2 support; lagging on some extensions |
| Chrome (Android) | 108+ | Cross-device via Google Password Manager |

Below-minimum browsers → show `WebAuthnUnsupportedBanner` and fall back to Google sign-in only.

### 6.7 Flutter renderer caveat
`dart:js_interop` and `package:web` work with both **CanvasKit** and **HTML** renderers in Flutter 3.41+, but the OS biometric prompt is owned by the browser regardless of renderer. Confirm during integration that nothing in the CanvasKit overlay intercepts focus during the prompt.

---

## 7. Recovery & lockout (resolved from prior PRD gap)

| Scenario | Path |
|---|---|
| User lost their only device | (1) Sign in with Google (existing OAuth2 flow). (2) System detects zero passkeys → forces re-enrollment of a new device. (3) Old passkeys are **not** auto-deleted (admin policy choice — confirm). |
| User lost device AND Google account locked | **Admin-led recovery**: user contacts BAAK. Admin issues a new enrollment credential via `/admin/provisioning/users` (already implemented). All existing passkeys for that user are revoked. **This is the documented dead-man's-switch and must be in user-facing help text.** |
| User wants to remove a passkey | Security portal `DELETE` — blocked if it's the last one (UI offers "register a new device first"). |
| Suspected device compromise | Same as above — delete from portal. Server should also expose a "sign out all sessions" toggle in a future slice. |

---

## 8. Acceptance Criteria

### Per-page criteria
**Sign-in page (`/auth`)**
- AC-S1: Tapping "Sign in with passkey" with a registered passkey completes the ceremony in **< 4s** on a mid-tier laptop with TouchID/Windows Hello.
- AC-S2: Cancellation of the OS prompt returns the user to the sign-in screen with retry available; no console errors leaked.
- AC-S3: On unsupported browser, the button is replaced by `WebAuthnUnsupportedBanner` directing to Google sign-in.
- AC-S4: Network failure during `/login/webauthn` surfaces `Network` error with retry CTA.

**Enrollment page (`/enrollment`)**
- AC-E1: After successful enrollment-credential submission, the "Register device" step appears.
- AC-E2: Successful registration redirects to `/dashboard` and marks enrollment complete (existing flag).
- AC-E3: Failed registration (any `WebAuthnFailure` other than `AlreadyRegistered`) keeps the user on the step and allows retry up to **3 attempts** before requiring a fresh enrollment credential.
- AC-E4: `AlreadyRegistered` redirects the user to `/auth` with an explanatory message.

**Security portal (`/profile/security`)**
- AC-P1: Lists all registered passkeys with label, created date, last-used date.
- AC-P2: "Add another device" reuses ceremony with `excludeCredentials` populated.
- AC-P3: Delete is blocked when there's only one passkey unless the user confirms re-enrollment intent (modal CTA "Register a new one first").
- AC-P4: Optimistic UI updates roll back on backend failure.

### Cross-cutting
- AC-X1: No PII (email, user ID base64url) is logged at `info` level or above.
- AC-X2: All ceremony attempts emit a structured log: `{event, outcome, durationMs, errorName?}` at `debug`.
- AC-X3: JWT `Authorization: Bearer` header is sent on all authenticated WebAuthn calls (R1, R2, passkey-management endpoints); `/webauthn/authenticate/options` and `/login/webauthn` are sent without it.
- AC-X4: HTTPS is enforced; on `http://` origin, the capability check fails loudly with `SecurityError`.
- AC-X5: An expired challenge (TTL elapsed between options and verify) surfaces `ChallengeExpired` and the UI restarts the ceremony automatically with a single inline toast.

---

## 9. Implementation Roadmap

### Phase 1 — Plumbing (2–3 days)
1. `web/webauthn_helper.js` + `<script>` tag in `web/index.html`.
2. `core/crypto/webauthn_interop.dart` + `webauthn_service.dart` + `base64url.dart`.
3. DTO models matching Spring's JSON shape (round-trip tested with backend fixtures).
4. `X-Passkey-Challenge-Handle` header plumbing in the WebAuthn datasource (if backend chooses the opaque-handle path from §6.3).

### Phase 2 — Sign-in flow (1–2 days)
1. `webauthn_repository_impl.dart` + `sign_in_with_passkey_usecase.dart`.
2. `passkey_signin_store.dart` (Triple).
3. Wire "Sign in with passkey" button into existing `login_page.dart`.
4. JWT bridge integration (§6.4) — depends on backend.

### Phase 3 — Enrollment flow (1–2 days)
1. `register_passkey_usecase.dart` + `passkey_register_store.dart`.
2. Extend `enrollment_page.dart` with the "Register device" step.
3. Telemetry hooks.

### Phase 4 — Security portal (2 days)
1. `passkey_remote_datasource.dart` (depends on backend extension §10).
2. `list_passkeys_usecase`, `delete_passkey_usecase`, `passkey_manage_store`.
3. `security_portal_page.dart` + `passkey_card.dart`.
4. Route + role guard wiring in `routes.dart`.

### Phase 5 — Polish (1 day)
1. Glassmorphic styling, Outfit/Inter font load, emerald gradients per design tokens.
2. Empty / error / loading state polish across all three pages.
3. Browser-matrix manual QA pass.

**Total estimate:** ~8 working days for a single frontend engineer, gated on backend deltas in §10.

---

## 10. Backend deltas required (coordination items)

> These are **frontend asks** to the backend team; they are not implementation tasks for this repo.

| # | Ask | Why | Priority |
|---|---|---|---|
| B0 | Add `.requestMatchers(HttpMethod.POST, "/webauthn/authenticate/options", "/login/webauthn").permitAll()` to the `authorizeHttpRequests` block | Otherwise the sign-in flow is blocked by `.anyRequest().authenticated()`. `/webauthn/register*` correctly remains authenticated. | P0 |
| B1 | `httpSecurity.webAuthn(...)` is already enabled — confirm `rpId`, `rpName`, and `allowedOrigins` values per env (read from `webauthnProperties`) match the frontend deploy origins exactly | Browser rejects ceremony on mismatch | P0 |
| B3 | Register a custom `AuthenticationSuccessHandler` on the `WebAuthnAuthenticationFilter` that mints `{access, refresh}` JWTs (same shape as `/api/auth/google`) and writes them as a JSON body; also a matching `AuthenticationFailureHandler` for the project's error envelope | Stateless JWT-only architecture; no session cookie issued | P0 |
| B4 | Expose `GET /api/me/passkeys` and `DELETE /api/me/passkeys/{credentialId}` over existing JWT auth, reading from Spring's `UserCredentialRepository` | Security portal listing/management | P1 |
| B5 | Confirm/document the **exact JSON shape** of `PublicKeyCredentialCreationOptions` and `RegistrationPublicKeyCredential` as serialized by Spring 7 (esp. base64url field names, `excludeCredentials` shape, extension results) | Frontend DTOs depend on it; ship a Postman/HAR sample | P0 |
| B7 | Confirm RP ID for production (`siakad.pnb.ac.id` vs subdomain) | Affects credential portability across subdomains; changing RP ID later invalidates all credentials | P0 |
| B8 | Decide whether old passkeys are auto-revoked on admin re-provisioning | Affects §7 recovery copy and §4.3 portal behavior | P1 |
| B9 | Provide custom `PublicKeyCredentialCreationOptionsRepository` and `PublicKeyCredentialRequestOptionsRepository` beans backed by a TTL'd cache (or alternatively introduce a second `SecurityFilterChain` with `IF_REQUIRED` session policy scoped to `/webauthn/**`+`/login/webauthn`) | `SessionCreationPolicy.STATELESS` breaks the default session-backed challenge store | P0 |
| B10 | If B9 uses the opaque-handle approach, define the handle's wire contract (header name, lifetime, generation) | Frontend needs to echo it on verify | P0 |
| B11 | At registration time, request the **PRF extension** in `PublicKeyCredentialCreationOptions` even though the output is unused this slice | Avoid forcing every user to re-enroll passkeys when Fabric key wrapping lands | P1 |

---

## 11. Open questions (need product/security sign-off)

1. **Challenge-storage strategy (B9).** Custom OptionsRepository beans (recommended, fully stateless) **or** a second `SecurityFilterChain` with scoped `IF_REQUIRED` session policy. Backend team's call — frontend supports either with no code change beyond §6.3.
2. **Conditional UI (autofill passkeys).** Worth shipping in this slice? Recommendation: defer — capability is uneven across browsers and the explicit button is clearer for the first release.
3. **Passkey labels.** Auto-generate from UA string ("Chrome on Windows · 2026-05-24") or always prompt? Recommendation: auto-generate, allow rename in portal.
4. **Last-passkey deletion.** Hard block, or allow with strong confirmation? Recommendation: hard block; force "register replacement first."
5. **Telemetry sink.** Where do ceremony events go? (Pending project-wide observability decision.)
6. **Refresh-token semantics on passkey sign-in.** Mint a new refresh token every time, or reuse if one is active? Recommendation: mint new, consistent with `/api/auth/google` behavior.

---

## 12. Risks

| Risk | Likelihood | Mitigation |
|---|---|---|
| Spring 7's WebAuthn JSON shape diverges from our DTOs after backend upgrade | M | Integration tests against a live backend fixture; pin the Spring Boot version in CI |
| Self-signed dev certs cause silent ceremony failure | H | Document cert-trust setup in `docs/sprint-1/` and in onboarding readme; capability check surfaces `SecurityError` clearly |
| Default Spring WebAuthn session-backed challenge store silently breaks under STATELESS policy | H | B9 is **P0**; CI integration test must cover the full options → verify round trip against a real backend instance |
| Ceremony challenge TTL too short → users on slow biometric hardware get `ChallengeExpired` | M | Backend default of **5 min** TTL; surface `ChallengeExpired` clearly with auto-restart |
| PRF / Fabric integration deferred but later requires re-registering all existing passkeys (PRF extension can't be added retroactively to credentials) | H | Decide **now** whether to request the PRF extension at registration time even if we don't use it yet; recommendation: **enable PRF request at create() time** even though we don't consume the output yet, so future Fabric slice doesn't force re-enrollment |
| User confusion between "passkey" and "Google sign-in" | M | UX copy and helper modal on first sign-in |

---

## 13. Definition of Done
1. All AC in §8 pass on Chrome 108+, Edge 108+, Safari 16+.
2. All P0 backend deltas in §10 are merged and integration-tested.
3. `flutter_passkey_spring_security_prd.md` is referenced from `progress.md` and the sprint backlog is updated.
4. QA matrix (`qa-matrix.md`) extended with the scenarios listed in §8.
5. No regressions in existing Google OAuth2 + enrollment flows ([qa-matrix.md](qa-matrix.md) baselines green).
