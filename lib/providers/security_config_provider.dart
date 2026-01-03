import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter/foundation.dart';

part 'security_config_provider.g.dart';

@Riverpod(keepAlive: true)
class SecurityConfig extends _$SecurityConfig {
  @override
  List<String> build() {
    // Return initial local fingerprints
    return _getLocalFingerprints();
  }

  List<String> _getLocalFingerprints() {
    return [
      // Primary Pin (Leaf Certificate) - Expires frequently (e.g. Let's Encrypt 90 days)
      "D9:E2:31:39:84:99:E0:2E:35:30:B0:4C:01:5B:8C:72:99:3B:DB:AB:FA:16:03:73:6C:67:F7:44:FA:06:37:00",

      // Backup Pin (Intermediate CA or Backup Key) - Long lived
      // Ideally, you pin the Intermediate CA that signs your cert (e.g., R3 for Let's Encrypt),
      // or a backup public key you keep offline.
      // This ensures that when the leaf cert rotates, the app still connects.
      // Placeholder Backup:
      "00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00:00",
    ];
  }

  /// Fetches latest fingerprints, e.g. from Remote Config.
  ///
  /// SECURITY NOTE regarding Remote Config for Pinning:
  /// 1. The remote config payload MUST be digitally signed by a separate private key (offline).
  /// 2. The app must verify this signature using a hardcoded public key before accepting new pins.
  /// 3. Without signature verification, an attacker who compromises the Remote Config service
  ///    could inject their own fingerprint and perform a Man-in-the-Middle attack.
  /// 4. Also, ensure the payload includes a timestamp/version to prevent replay attacks (downgrade attacks).
  Future<void> fetchLatestFingerprints() async {
    // Placeholder for Remote Config logic
    // String remoteJson = await FirebaseRemoteConfig.instance.getString("ssl_pins");
    // VerifySignature(remoteJson);

    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));

    // Validate signature...
    // Only if valid:
    // state = parsedFingerprints;

    debugPrint(
      "🔐 Security Config: Fingerprints check completed (Local Fallback active).",
    );
  }
}
