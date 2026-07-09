# Plan: Spring Boot Custom JWT Authentication via Google ID Token

## Objective
Implement a secure authentication flow in a Spring Boot application (acting as the backend for the Flutter web client). The backend will receive a Google ID Token, validate it against Google's public keys, extract user information, manage the user record in the database, and issue custom Access and Refresh JWTs for subsequent secure API communication.

## Architectural Flow

1. **Client (Flutter)**: Obtains a Google ID Token via Google Identity Services and sends it to the backend `/api/auth/google` endpoint.
2. **Backend (Spring Boot)**:
   - Receives the Google ID Token.
   - Validates the token cryptographically and verifies the `aud` (audience) matches the Google Client ID.
   - Extracts `email`, `name`, and `picture`.
   - Checks the database: If the user exists, retrieve them. If not, create a new user record.
   - Generates a short-lived **Custom Access Token** (e.g., 15 minutes) containing user ID and roles.
   - Generates a long-lived **Custom Refresh Token** (e.g., 7 days) and stores its hash/reference in the database (or Redis) for revocation purposes.
   - Returns both tokens to the Flutter client.
3. **Client (Flutter)**: Stores the Custom Access and Refresh tokens locally and uses the Access token for future API calls.

## Implementation Steps

### Phase 1: Dependencies & Configuration
1. **Dependencies (`pom.xml` / `build.gradle`)**:
   - `spring-boot-starter-security`
   - `spring-boot-starter-web`
   - `spring-boot-starter-data-jpa` (or appropriate DB driver)
   - `google-api-client` (for robust Google ID token verification)
   - `jjwt` (io.jsonwebtoken) or `nimbus-jose-jwt` for creating custom JWTs.
2. **Properties (`application.yml`)**:
   - Define Google Client ID.
   - Define Custom JWT Secret Key, Access Token Expiration, and Refresh Token Expiration.

### Phase 2: Google ID Token Validation
1. **Create `GoogleAuthService`**:
   - Use `GoogleIdTokenVerifier` from the Google API Client library.
   - Configure it with the expected Google Client ID.
   - Implement a method `verifyAndExtract(String idTokenString)` that returns the extracted Google payload (email, name, picture) or throws an exception if invalid or expired.

### Phase 3: User Management
1. **Create `User` Entity & Repository**:
   - Fields: `id`, `email`, `name`, `photoUrl`, `role`.
2. **Implement `UserService`**:
   - Method `authenticateWithGoogle(GooglePayload payload)`:
     - Search DB by email.
     - If not found, register new user with default roles (e.g., `ROLE_STUDENT` or `ROLE_USER`).
     - Return the internal `User` entity.

### Phase 4: Custom JWT Generation
1. **Create `JwtService`**:
   - Method `generateAccessToken(User user)`: Signs a JWT with the user's ID, roles, and a short expiration using the custom secret key.
   - Method `generateRefreshToken(User user)`: Signs a JWT with a long expiration.
2. **(Optional) Refresh Token Storage**:
   - Create a `RefreshToken` entity to store active refresh tokens in the database to allow for session revocation.

### Phase 5: Authentication Controller & Endpoints
1. **Create `AuthController`**:
   - `POST /api/auth/google`: 
     - Accepts a JSON body containing `{"idToken": "..."}`.
     - Calls `GoogleAuthService` -> `UserService` -> `JwtService`.
     - Returns `{ "accessToken": "...", "refreshToken": "...", "user": {...} }`.
   - `POST /api/auth/refresh`:
     - Accepts a Refresh Token.
     - Validates it (and checks if it's revoked in DB).
     - Issues a new Access Token.

### Phase 6: Spring Security Configuration
1. **Configure `SecurityFilterChain`**:
   - Permit unauthenticated access to `/api/auth/**`.
   - Require authentication for all other endpoints.
   - Add a custom `JwtAuthenticationFilter` before the `UsernamePasswordAuthenticationFilter`.
2. **Implement `JwtAuthenticationFilter`**:
   - Intercepts incoming requests.
   - Extracts the Bearer token from the `Authorization` header.
   - Validates the *custom* Access Token using `JwtService`.
   - Populates the Spring `SecurityContextHolder` with the authenticated user details and roles.

## Security Considerations
- **Never expose the Custom JWT Secret**: Store it in environment variables, never hardcode it.
- **Refresh Token Rotation**: Consider issuing a new refresh token every time the refresh endpoint is used to prevent token theft.
- **Audience Verification**: Crucial to ensure the Google ID Token was explicitly generated for your specific Flutter client ID.