# WebAuthn Integration with Hyperledger Fabric — Frontend

[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)
[![DOI](https://img.shields.io/badge/DOI-10.46880%2Fjmika.Vol10No2.pp607--621-007ec6)](https://doi.org/10.46880/jmika.Vol10No2.pp607-621)
[![Flutter](https://img.shields.io/badge/Flutter_Web-3.41-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![WebAuthn](https://img.shields.io/badge/WebAuthn-Level_3_PRF-4285F4)](https://www.w3.org/TR/webauthn-3/)

Flutter Web client for the research prototype implementing **non-custodial Hyperledger Fabric private key wrapping and client-side offline transaction signing** using the **WebAuthn Pseudo-Random Function (PRF)** extension and browser **Web Crypto API** (`window.crypto.subtle`).

---

## Research Context & Companion Repositories

This repository contains the browser client artifact accompanying the research article published in ***METHOMIKA: Jurnal Manajemen Informatika & Komputerisasi Akuntansi* (Vol. 10, No. 2, pp. 607–621, 2026)**:

- **Paper:** [*Pemanfaatan Ekstensi PRF WebAuthn untuk Pembungkusan Kunci Privat Sisi Klien pada Penandatanganan Transaksi Offline Hyperledger Fabric: Purwarupa dan Evaluasi Kelayakan*](https://doi.org/10.46880/jmika.Vol10No2.pp607-621)
- **Companion Backend Repository (Spring Boot + Fabric Gateway SDK):** [SparkyCloudy/webauthn-integration-with-hyperledger-fabric-backend](https://github.com/SparkyCloudy/webauthn-integration-with-hyperledger-fabric-backend)
- **Target Chaincode:** `asset-transfer-basic` from [`hyperledger/fabric-samples`](https://github.com/hyperledger/fabric-samples).

> **Research Prototype Disclaimer:**  
> This application is a **proof-of-concept (PoC)** evaluating the technical feasibility, authenticator compatibility, and client-side cryptographic overhead of protecting Hyperledger Fabric ECDSA signing keys with WebAuthn PRF. While the backend never handles plaintext private keys, decryption and ECDSA signing occur transiently in browser memory using server-delivered web code; therefore, frontend integrity compromise, client malware, and synced passkey account compromise remain residual risks (see the STRIDE analysis in the paper).

---

## Client-Side Cryptographic Architecture

The WebAuthn credential does **not** replace Hyperledger Fabric's X.509/MSP identity model. Instead, two distinct key hierarchies work together via **envelope encryption**:

1. **WebAuthn Passkey (PRF Source):** Evaluates `hmac-secret` over a static domain salt (`fabric-enrollment-salt-evaluation-key`) during user-verified WebAuthn ceremonies to yield deterministic secret key material without exposing authenticator internals.
2. **Fabric Signing Key (ECDSA P-256):** Generated locally via Web Crypto API (`PKCS#8`) paired with an X.509 certificate issued by Fabric CA from a browser-generated CSR.

```mermaid
flowchart LR
    PRF["WebAuthn PRF Output<br/>(navigator.credentials)"] -->|HKDF-SHA256| KEK["Key Encryption Key<br/>(AES-256-GCM)"]
    KEK -->|Wrap / Unwrap| DEK["Data Encryption Key<br/>(32-byte random)"]
    DEK -->|Encrypt / Decrypt| PK["Fabric Private Key<br/>(ECDSA P-256 PKCS#8)"]
    PK -->|In-memory Offline Signing<br/>ECDSA-SHA256| TX["Signed Proposal,<br/>Transaction & Commit Digest"]
```

### Single-Assertion 3-Phase Offline Signing
During a Fabric transaction (`CreateAsset`, etc.), the user performs **one** WebAuthn authentication prompt:
1. The client derives the `KEK`, unwraps the `DEK`, and imports the decrypted ECDSA P-256 private key into volatile browser memory as a non-extractable session signing reference ([`web/webauthn_helper.js`](web/webauthn_helper.js)).
2. The session key signs three sequential digests prepared by the backend: **Proposal** → **Endorsed Transaction** → **Commit Status**.
3. Once the ledger confirms `VALID` commit status, in-memory key references are cleared.

---

## Key Research Findings (Important for Testing)

### 1. Authenticator WebAuthn PRF Compatibility
Not all WebAuthn authenticators return PRF outputs reliably during authentication (`navigator.credentials.get`). When reproducing this project locally, **use a supported synced passkey provider**:

| Authenticator | Type | Registration PRF | Authentication (Signing) PRF | Status for Prototype |
| :--- | :--- | :---: | :---: | :--- |
| **Proton Pass** | Synced passkey provider | Supported | Supported | **Works end-to-end** |
| **Google Password Manager** | Synced passkey provider | Supported | Supported | **Works end-to-end** |
| **iCloud Keychain** | Synced passkey provider | Supported | Supported | **Works end-to-end** |
| **Windows Hello** | Platform authenticator | Supported | Fails (no PRF output returned) | **Cannot unlock DEK during signing** |

### 2. Client-Side Cryptographic Overhead
Pure cryptographic latency (isolated from human biometric/PIN prompt time, measured via `performance.now()` over 30 iterations on Chromium/Edge 64-bit):

| Operation | Mean (ms) | Median (ms) | SD (ms) | p95 (ms) |
| :--- | :---: | :---: | :---: | :---: |
| KEK Derivation (`HKDF-SHA256`) | 0.038 | 0.036 | 0.008 | 0.052 |
| DEK Decryption (`AES-256-GCM`) | 0.018 | 0.016 | 0.005 | 0.029 |
| Fabric Private Key Decryption (`AES-256-GCM`) | 0.018 | 0.017 | 0.003 | 0.023 |
| Key Import to Web Crypto API (`ECDSA P-256`) | 0.089 | 0.086 | 0.013 | 0.102 |
| Transaction Digest Signing (`ECDSA-SHA256`) | 0.071 | 0.070 | 0.006 | 0.081 |
| **Total Client Cryptographic Overhead** | **0.248** | **0.241** | **0.022** | **0.292** |

---

## Tech Stack & Architecture

- **Framework:** Flutter Web (`Flutter 3.41.0`, `Dart 3.11.0`)
- **Browser Cryptography & WebAuthn Bridge:** `dart:js_interop` + [`web/webauthn_helper.js`](web/webauthn_helper.js) (`navigator.credentials` & `window.crypto.subtle`)
- **Architecture:** Feature-first **Clean Architecture** (`data`, `domain`, `presentation`) + **MVVM**
- **State Management:** `flutter_triple` (Store pattern)
- **Dependency Injection:** `auto_injector` (encapsulated per-feature modules)
- **Routing & Guards:** `go_router` with custom middleware chain (`TryRestoreSession`, `RoleAccessGuard`, `RoleBasedRedirect`)
- **Networking:** `dio` with credentials/cookie support

```text
lib/
├── core/                        # HTTP client, GoRouter middleware, crypto/JS interop, errors
├── features/
│   ├── auth/                    # Google login, WebAuthn passkey registration & PRF assertion
│   ├── wallet/                  # Fabric CA CSR enrollment & envelope-encrypted wallet UI
│   ├── fabric_transaction/      # 3-step offline signing orchestration
│   ├── asset_transfer/          # asset-transfer-basic chaincode test UI
│   ├── admin_user_management/   # Admin Fabric identity pre-registration
│   └── dashboard/               # Authenticated shell & passkey management
└── main.dart
web/
└── webauthn_helper.js           # WebAuthn Level 3 PRF, ASN.1 DER CSR builder, Web Crypto envelope ops
```

---

## Prerequisites & Local Setup

### 1. Requirements
- **Flutter SDK `^3.41.0`** (Dart `^3.11.0`)
- **Chromium-based Browser** supporting WebAuthn Level 3 PRF (e.g., Chrome / Edge) with a PRF-capable passkey provider (Google Password Manager, Proton Pass, or iCloud Keychain)
- **Running Backend Instance:** [webauthn-integration-with-hyperledger-fabric-backend](https://github.com/SparkyCloudy/webauthn-integration-with-hyperledger-fabric-backend)
- **Node.js** *(optional, for serving the compiled static HTTPS bundle via [`serve.js`](serve.js))*

### 2. Configure Local HTTPS Domain & Certificates
WebAuthn requires a secure context (`HTTPS` matching the backend `WEBAUTHN_RP_ID`). By default, [`web_dev_config.yaml`](web_dev_config.yaml) and [`serve.js`](serve.js) serve on `https://siakad.local.org:5151`:

1. Map `127.0.0.1 siakad.local.org` in your OS `hosts` file (`/etc/hosts` or `C:\Windows\System32\drivers\etc\hosts`).
2. Generate locally trusted TLS certificates (e.g., using [`mkcert`](https://github.com/FiloSottile/mkcert)) and place them in `certs/`:
   ```bash
   mkcert -cert-file certs/siakad.local.org.pem -key-file certs/siakad.local.org-key.pem siakad.local.org
   ```

### 3. Configure `.env`
Create a `.env` file in the project root (bundled as a Flutter asset):

```dotenv
API_BASE_URL=https://siakad.local.org:8080
GOOGLE_CLIENT_ID=your-google-oauth-client-id.apps.googleusercontent.com
```

### 4. Install Dependencies & Run

**Option A — Flutter Development Server:**
```bash
flutter pub get
flutter run -d chrome
```

**Option B — Compiled Release Bundle over Local HTTPS (`serve.js`):**
```bash
flutter pub get
flutter build web
node serve.js
```
Then open `https://siakad.local.org:5151/` in your browser.

---

## Citation

If you use or build upon this prototype in academic work, please cite the accompanying journal article (also indexed via [`CITATION.cff`](CITATION.cff)):

### APA
> Satriagama, I. M. P. P., Astawa, I. N. G. A., & Putrawan, A. A. (2026). Pemanfaatan Ekstensi PRF WebAuthn untuk Pembungkusan Kunci Privat Sisi Klien pada Penandatanganan Transaksi Offline Hyperledger Fabric: Purwarupa dan Evaluasi Kelayakan. *METHOMIKA: Jurnal Manajemen Informatika & Komputerisasi Akuntansi*, *10*(2), 607–621. https://doi.org/10.46880/jmika.Vol10No2.pp607-621

### BibTeX
```bibtex
@article{satriagama2026webauthn,
  author  = {Satriagama, I Made Prajna Paramahansa and Astawa, I Nyoman Gede Arya and Putrawan, Agus Adi},
  title   = {Pemanfaatan Ekstensi PRF WebAuthn untuk Pembungkusan Kunci Privat Sisi Klien pada Penandatanganan Transaksi Offline Hyperledger Fabric: Purwarupa dan Evaluasi Kelayakan},
  journal = {METHOMIKA: Jurnal Manajemen Informatika \& Komputerisasi Akuntansi},
  volume  = {10},
  number  = {2},
  pages   = {607--621},
  year    = {2026},
  month   = {10},
  issn    = {2620-4339},
  doi     = {10.46880/jmika.Vol10No2.pp607-621},
  url     = {https://doi.org/10.46880/jmika.Vol10No2.pp607-621}
}
```

---

## License & Third-Party Notices

Licensed under the **Apache License, Version 2.0**. See [`LICENSE`](LICENSE) for the full license text and [`NOTICE`](NOTICE) for attributions of bundled third-party assets ([`assets/aaguids.json`](assets/aaguids.json) and [`web/lib/passkeys-bundle.js`](web/lib/passkeys-bundle.js)).
