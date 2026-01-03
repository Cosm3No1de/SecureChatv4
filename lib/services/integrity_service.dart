import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:safe_device/safe_device.dart';
import 'package:flutter/services.dart';

class IntegrityService {
  /// Checks if the device is compromised (Rooted/Jailbroken) or is an emulator.
  /// Returns [true] if the device is safe, [false] otherwise.
  static Future<bool> checkSystemIntegrity() async {
    // Web is considered "safe" for this check as we can't detect OS level root easily
    // However, we rely on App Check for Web.
    if (kIsWeb) return true;

    try {
      // 1. Check for Jailbreak/Root
      final isJailBroken = await SafeDevice.isJailBroken;

      // 2. Optional: Check if it's a real device (BLOCK EMULATORS in Production)
      // For development, you might want to allow emulators.
      // Change this to true for strict production security.
      final blockEmulators = !kDebugMode;

      bool isRealDevice = true;
      if (blockEmulators) {
        isRealDevice = await SafeDevice.isRealDevice;
      }

      if (isJailBroken) {
        debugPrint("🚨 SECURITY ALERT: Root/Jailbreak detected.");
        return false;
      }

      if (blockEmulators && !isRealDevice) {
        debugPrint("🚨 SECURITY ALERT: Emulator detected.");
        return false;
      }

      return true;
    } catch (e) {
      debugPrint("⚠️ Integrity check failed: $e");
      // Fail safely or strictly? Strict = return false.
      return false;
    }
  }

  /// Exits the application properly
  static void killApp() {
    if (Platform.isAndroid) {
      SystemNavigator.pop();
    } else if (Platform.isIOS) {
      exit(0);
    }
  }
}
