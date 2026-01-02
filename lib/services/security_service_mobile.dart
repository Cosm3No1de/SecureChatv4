import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:screen_protector/screen_protector.dart';

class SecurityImplementation {
  static Future<void> enableSecureMode() async {
    if (Platform.isAndroid) {
      try {
        await ScreenProtector.protectDataLeakageOn();
        debugPrint("🔒 [Android] Modo seguro activado con ScreenProtector.");
      } catch (e) {
        debugPrint("⚠️ Error al activar modo seguro: $e");
      }
    }
  }
}
