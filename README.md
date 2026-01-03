# cosm3_secure_chat

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## 🛡️ Security Setup

This project uses **Environment Variables** to manage sensitive keys and **Firebase** for backend services. For security reasons, these configuration files are NOT included in the repository.

### 1. Environment Variables (.env)
Create a `.env` file in the root directory of the project. You can copy the structure below:

```env
# AES-256 Encryption Key (32 Characters)
ENCRYPTION_KEY=YourSuperSecretKey_32CharsExact!
# Initialization Vector (16 Characters)
ENCRYPTION_IV=YourInitVector_16!
```

**Note**: Ensure the keys match the length requirements exactly (32 chars for Key, 16 chars for IV).

### 2. Firebase Configuration
This project relies on Firebase. You must generate your own `firebase_options.dart` file using the FlutterFire CLI:

```bash
flutterfire configure
```

This will generate `lib/firebase_options.dart` with your specific project credentials.

### 3. Signing Keys (Android)
If specific signing configurations are needed, create `android/key.properties` with your keystore path and passwords. This file is git-ignored.

---

# 🚀 Version 2.0 Update (Security Hardening)

This release introduces advanced security features designed to protect user data and integrity.

## 🎭 Decoy Mode (Plausible Deniability)
- **Feature**: The app now launches into a fully functional **Calculator** interface.
- **Access**: The secure chat is hidden behind a secret code.
- **Usage**: Enter `314159=` (Pi + Equals) in the calculator to unlock the true interface.
- **Security**: The calculator works normally for all other inputs, providing plausible deniability.

## 🔒 SSL Pinning (Man-in-the-Middle Protection)
- **Feature**: strict verification of server certificates using `http_certificate_pinning`.
- **Implementation**:
  - Validates the server's SHA-256 fingerprint against a hardcoded whitelist.
  - Automatically rejects connections if the certificate does not match (e.g., if a proxy or attacker is intercepting traffic).
  - Includes logic for **Backup Pins** to handle certificate rotation.

## 🛠️ Architecture & Integrity
- **State Management**: Migrated core features to **Riverpod** for robust state handling.
- **Encryption**: Optimized `EncryptionService` to generate unique keys per install (stored in hardware-backed SecureStorage) rather than relying solely on `.env` static keys.
- **Code Integrity**: Critical keys and configurations are excluded from version control.

## 🧪 Testing
- Added unit tests for SSL Pinning logic in `test/security_pinning_test.dart`.
- Verifies that connection attempts to unverified domains are blocked.

---
**Deployment Note**: Before deploying to production, ensure you generate a **Release Keystore** and update the SHA-256 fingerprints in `lib/providers/security_config_provider.dart` to match your production server's certificate.
