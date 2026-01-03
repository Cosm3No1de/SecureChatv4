import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter/foundation.dart';

part 'decoy_provider.g.dart';

@Riverpod(keepAlive: true)
class DecoyController extends _$DecoyController {
  @override
  bool build() {
    // Initial state: Decoy is ACTIVE (Locked)
    // Returns true if the decoy screen should be shown
    return true;
  }

  void unlock() {
    debugPrint("🔓 Decoy Unlocked: Access Granted to SecureChat");
    state = false;
  }

  void lock() {
    state = true;
  }

  // Method to check secret code
  bool checkCode(String input) {
    // Define your secret code here.
    // In production, this should ideally be hashed or stored securely,
    // but for a decoy, a hardcoded complex string or checking against secure storage is fine.
    const String secretCode = "314159="; // Example: Pi + Equals
    if (input == secretCode) {
      unlock();
      return true;
    }
    return false;
  }
}
