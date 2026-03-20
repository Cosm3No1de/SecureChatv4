import 'package:local_auth/local_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:flutter/services.dart';

class BiometricService {
  static final LocalAuthentication _auth = LocalAuthentication();

  static bool isAuthenticating = false;
  static DateTime? _lastAuthTime;

  static bool recentlyAuthenticated() {
    if (_lastAuthTime == null) return false;
    return DateTime.now().difference(_lastAuthTime!) <
        const Duration(seconds: 2);
  }

  static Future<bool> authenticate() async {
    // 1. Bypass para Web
    if (kIsWeb) return false;

    // Prevent re-entry
    if (isAuthenticating) return false;

    // Check if we just authenticated to prevent loop
    if (recentlyAuthenticated()) return true;

    try {
      isAuthenticating = true;

      // 2. Verificar si hay hardware
      bool canCheckBiometrics = await _auth.canCheckBiometrics;
      bool isDeviceSupported = await _auth.isDeviceSupported();

      if (!canCheckBiometrics || !isDeviceSupported) {
        debugPrint("BiometricService: No biometrics available.");
        isAuthenticating = false;
        return false;
      }

      // 3. Autenticación
      final result = await _auth.authenticate(
        localizedReason: 'Acceso Restringido: Requiere Sistema Biométrico',
      );

      _lastAuthTime = DateTime.now();
      isAuthenticating = false;
      return result;
    } on PlatformException catch (e) {
      debugPrint("Error biométrico: ${e.message}");
      isAuthenticating = false;
      _lastAuthTime =
          DateTime.now(); // Set time even on error to prevent rapid-fire loop
      return false;
    } catch (e) {
      debugPrint("Error no controlado: $e");
      isAuthenticating = false;
      _lastAuthTime = DateTime.now();
      return false;
    }
  }
}
