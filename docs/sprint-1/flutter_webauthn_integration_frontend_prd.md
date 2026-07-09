# Product Requirements Document (PRD): Flutter 3.41 WebAuthn / Passkeys Frontend

## 1. Executive Summary & Objective

This document defines the Product Requirements and User Experience (UI/UX) specifications for implementing **WebAuthn and Passkeys** in the **SIAKAD (Sistem Informasi Akademik) Politeknik Negeri Bali** Flutter 3.41 Web application.

### Strict Passwordless Policy
The SIAKAD application enforces a **100% password-free architecture**:
1. **No Traditional Credentials**: There are no usernames, passwords, or recovery codes stored in the database.
2. **Google OAuth2 Integration**: Access relies on Google OAuth2 by verifying pre-registered academic email addresses. This is used for first-time sign-in, initial passkey setup, and account recovery.
3. **Passkeys as Primary Entry**: Once enrolled, students and lecturers authenticate via one-touch biometrics (Passkeys), completely bypassing third-party redirection for daily academic tasks.

---

## 2. Premium Design System & Theme

To match the professional standards of the SIAKAD Monolith, the WebAuthn security components must feature a modern, secure, and alive visual aesthetic:

| Token | Dark Mode (Default / Recommended) | Light Mode |
| :--- | :--- | :--- |
| **Primary (Brand)** | `emerald-500` / `#10b981` (Vibrant green representing PNB) | `emerald-600` / `#059669` |
| **Surface** | Glassmorphic Dark (`rgba(30, 41, 59, 0.7)` / HSL Slate) | Sleek White (`#ffffff` / Soft borders) |
| **Typography** | Google Fonts: **Outfit** & **Inter** | Google Fonts: **Outfit** & **Inter** |
| **Shading / Glow** | Outer glowing radial emerald gradients | Subtle drop shadows and crisp light gray |

---

## 3. UI/UX Flow & Screen Breakdown

### Screen A: Academic Login Portal
A clean, responsive split screen. The left side showcases a high-resolution academic illustration or 3D PNB shield; the right side manages the passwordless authentication forms.

```carousel
#### 1. Quick Passkey Sign-In (Primary)
* Displays a prominent, styled button: **"Sign in with Passkey"** alongside a sleek biometric/security key icon.
* A clear primary call-to-action for returning students and lecturers.
<!-- slide -->
#### 2. Google OAuth2 Login (Recovery / Setup)
* Displays a secondary styled button: **"Sign in with Google"** with the official Google logo.
* Used for first-time onboarding (to enroll a passkey) and as the exclusive recovery option if a device or passkey is lost.
<!-- slide -->
#### 3. Biometric Prompt Overlay
* Clicking "Sign in with Passkey" triggers the operating system's native biometric prompt (Apple TouchID, Windows Hello, FaceID) over a blurred glassmorphic background.
<!-- slide -->
#### 4. Success Micro-Animation
* Upon successful assertion, the screen displays a quick green emerald checkmark micro-animation and transitionally redirects to the Academic Dashboard.
```

---

## 4. Academic Profile & Security Dashboard
Where students and lecturers manage their authenticated devices and registered passkeys.

```mermaid
graph TD
    Dashboard[Security Dashboard] --> CredList[Registered Passkeys List]
    Dashboard --> RegisterBtn[Register New Passkey Button]
    
    CredList --> CredItem1[Device A: YubiKey 5C - Registered May 2026]
    CredList --> CredItem2[Device B: iPhone TouchID - Registered May 2026]
    
    RegisterBtn --> SetupModal[Passkey Enrollment Wizard]
    SetupModal --> Prompt[Biometric Enrollment Prompt]
    Prompt --> Saved[Passkey Saved & Labeled]
```

### Screen Features
*   **Enrollment Wizard**: A step-by-step modal guide instructing the user to plug in their hardware key or prepare their biometric sensor.
*   **Credential Manager List**: Displays registered credentials with metadata:
    *   **Device Label**: Custom names like "My Macbook TouchID" or "My YubiKey".
    *   **AAGUID Icons**: Dynamically resolve the Authenticator Globally Unique Identifier (AAGUID) to show the correct hardware brand icon (Yubico, Apple, Google).
    *   **Backup and Sync Status**: Visual badges indicating `Synced` (e.g. iCloud/Google Cloud synced passkey) or `Device-Bound` (hardware-bound key).

---

## 5. Technical Frontend Architecture (Flutter 3.41 / Dart 3)

The architecture adheres strictly to separation of concerns using clean architecture layers. The presentation layer is structured to support future global sidebar integration where pages are dynamically injected into the center layout.

```
lib/
├── core/
│   └── crypto/
│       ├── webauthn_interop.dart     <-- JS-Interop bindings (package:web / dart:js_interop)
│       └── webauthn_service.dart     <-- Service translating native Dart types
│
└── features/
    └── auth/
        ├── presentation/             <-- Presentation Layer
        │   ├── stores/               <-- Flutter Triple State Management
        │   │   └── auth_store.dart   <-- Triple Store handling State, Error, Loading
        │   ├── pages/                <-- Sleek Page Widgets
        │   │   ├── login_page.dart
        │   │   └── security_portal.dart
        │   └── widgets/              <-- Reusable UI Components
        │       ├── passkey_card.dart
        │       └── biometric_loader.dart
        └── data/
            └── repository/           <-- Calls Http Client to interact with Spring Boot WebAuthn
```

### State Management with `flutter_triple`
We leverage the **Triple Pattern (Segment Store)** to manage loading, error, and state parameters cleanly. 

```dart
// Example AuthStore definition
import 'package:flutter_triple/flutter_triple.dart';

class AuthStore extends Store<Exception, AuthState> {
  final WebAuthnService _webAuthnService;

  AuthStore(this._webAuthnService) : super(AuthState.initial());

  Future<void> registerPasskey(String email) async {
    execute(() async {
      setLoading(true);
      // Execute WebAuthn registration options fetch and JS-Interop call
      final success = await _webAuthnService.enroll(email);
      setLoading(false);
      return state.copyWith(isRegistered: success);
    });
  }
}
```

---

## 6. Implementation & Verification Roadmap

### Phase 1: Setup JS-Interop Harness
1. Create `web/webauthn_crypto_helper.js` managing browser `navigator.credentials` and Base64Url parsing.
2. Bind the JS file in `web/index.html`.
3. Create Dart-side interop wrapper classes in `lib/core/crypto/webauthn_interop.dart`.

### Phase 2: State & Business Logic (Triple Stores)
1. Implement the `AuthStore` using `flutter_triple`.
2. Connect HTTP requests pointing to Spring Security WebAuthn endpoints.

### Phase 3: Premium Styling & Polishing
1. Build UI utilizing the Outfit Font family inside the `pages/` and `widgets/` folders.
2. Add glassmorphic visual filters (`BackdropFilter`) to modals.
3. Test compatibility across standard mobile (Chrome Android, Safari iOS) and desktop engines.
