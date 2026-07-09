# Sprint 1 Backend Contract (Identity Bootstrap)

## Purpose
Defines backend API contracts required by Sprint 1 frontend identity flow:
- Google OAuth2 login exchange
- Admin identity provisioning
- Enrollment credential validation
- WebAuthn first-device registration

## Global rules
1. No self-registration.
2. Only admin-provisioned users may authenticate.
3. Allowed email domains: `@gmail.com`, `@pnb.ac.id`.
4. Enrollment credentials are single-use and consumed only after successful first WebAuthn setup.
5. Retry policy target: 5 failed attempts then invalidation (admin re-issue required).
6. Admin provisioning endpoint is admin-role protected and audited.

## Endpoints

### 1. Exchange Google ID token
- **Method:** `POST /auth/google`
- **Request:**
```json
{
  "id_token": "string"
}
```
- **Success (200):**
```json
{
  "access": "jwt"
}
```
- **Error examples:**
  - `401`: token invalid/expired
  - `403`: user not pre-registered or domain blocked

### 2. Admin provision identity
- **Method:** `POST /admin/provisioning/users`
- **Headers:** `Authorization: Bearer <access>`
- **Request:**
```json
{
  "email": "user@example.com",
  "role": "student"
}
```
- **Rules:**
  - Caller must be role `admin`.
  - `email` must match allowed domains (`@gmail.com`, `@pnb.ac.id`).
  - Single-user provisioning only (no batch payload in Sprint 1 Slice 2).
- **Success (201):**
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
- **Error examples:**
  - `400`: invalid email format/domain or payload validation failure
  - `401`: auth missing/expired
  - `403`: caller is not admin
  - `409`: identity already provisioned

### 3. Submit enrollment credentials
- **Method:** `POST /auth/enrollment/submit`
- **Headers:** `Authorization: Bearer <access>`
- **Request:**
```json
{
  "enrollment_id": "string",
  "enrollment_secret": "string"
}
```
- **Success (200):**
```json
{
  "status": "accepted",
  "webauthn_required": true,
  "challenge_id": "string"
}
```
- **Error examples:**
  - `400`: invalid format
  - `401`: auth missing/expired
  - `403`: retry threshold exceeded / credential invalidated
  - `409`: credential already consumed

### 4. Get WebAuthn registration options
- **Method:** `POST /auth/webauthn/register/options`
- **Headers:** `Authorization: Bearer <access>`
- **Request:**
```json
{
  "challenge_id": "string"
}
```
- **Success (200):**
```json
{
  "public_key": {
    "challenge": "base64url",
    "rp": { "name": "SIAKAD" },
    "user": {
      "id": "base64url",
      "name": "user@example.com",
      "displayName": "User Name"
    },
    "pubKeyCredParams": [
      { "type": "public-key", "alg": -7 }
    ],
    "timeout": 60000,
    "attestation": "none"
  }
}
```

### 5. Verify WebAuthn registration and finalize enrollment
- **Method:** `POST /auth/webauthn/register/verify`
- **Headers:** `Authorization: Bearer <access>`
- **Request:**
```json
{
  "challenge_id": "string",
  "credential": {
    "id": "string",
    "rawId": "base64url",
    "type": "public-key",
    "response": {
      "clientDataJSON": "base64url",
      "attestationObject": "base64url"
    }
  },
  "prf_output": "base64url"
}
```
- **Success (200):**
```json
{
  "status": "completed",
  "is_enrollment_completed": true
}
```

## Error response format (all endpoints)
```json
{
  "message": "string",
  "status_code": 400,
  "errors": [
    "string"
  ]
}
```

## Audit fields to persist (backend)
- `actor_user_id`
- `email`
- `target_email`
- `target_role`
- `action`
- `status`
- `attempt_count`
- `tx_reference` (when Fabric tx exists)
- `created_at`
