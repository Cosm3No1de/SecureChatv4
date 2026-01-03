# Security Policy

## Supported Versions

The following versions of the Cosm3 Secure Chat application are currently supported with security updates:

| Version | Supported          |
| ------- | ------------------ |
| 1.0.x   | :white_check_mark: |
| < 1.0   | :x:                |

## Reporting a Vulnerability

We take the security of our users' data very seriously. If you believe you have found a security vulnerability in Cosm3 Secure Chat, we encourage you to report it to us as soon as possible.

### How to Report

Please email us privately at [security@cosm3.io](mailto:security@cosm3.io) with the following details:

1.  **Type of Vulnerability**: (e.g., Buffer Overflow, SQL Injection, XSS, etc.)
2.  **Full Description**: A detailed description of the vulnerability.
3.  **Steps to Reproduce**: Step-by-step instructions to reproduce the issue.
4.  **Proof of Concept**: Code or screenshots demonstrating the vulnerability.

### Response Timeline

*   **Acknowledgement**: We will acknowledge receipt of your report within 24 hours.
*   **Assessment**: We will assess the severity and impact of the vulnerability within 3 business days.
*   **Resolution**: We aim to release a patch or workaround for critical vulnerabilities within 7 days.

## Security Measures

Cosm3 Secure Chat implements the following security measures to protect user data:

*   **AES-256 Encryption**: All messages are encrypted locally on the device before transmission using AES-256-GCM.
*   **Perfect Forward Secrecy**: (Planned) Keys are rotated regularly to ensure past communications remain secure.
*   **Secure Storage**: Cryptographic keys are stored in the device's secure hardware enclave (KeyStore/Keychain) using `flutter_secure_storage`.
*   **Root/Jailbreak Detection**: The generic app checks for device integrity and refuses to run on compromised devices.
*   **Screen Security**: Screenshots and screen recording are disabled within the app logic (Android).
*   **Biometric Authentication**: Optional biometric lock (Fingerprint/FaceID) for accessing the application.
*   **Code Obfuscation**: The production codebase is obfuscated to hinder reverse engineering.

## Out of Scope

The following are considered out of scope for security reports:

*   Social engineering attacks against our employees or users.
*   Physical attacks against the user's device (e.g., theft).
*   Issues related to third-party libraries (unless it's a critical vulnerability that we can mitigate).

## Safe Harbor And Bounty

We do not currently offer a bug bounty program. However, we pledge not to pursue legal action against researchers who report vulnerabilities in good faith and in accordance with this policy.
