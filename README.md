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
