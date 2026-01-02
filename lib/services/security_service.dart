// lib/services/security_service.dart
// Ensure directives (imports) are at the very top of the file

import 'security_service_mobile.dart' if (dart.library.html) 'security_service_web.dart';

// 2. Clase única orquestadora
class SecurityService {
  static Future<void> enableSecureMode() async {
    // Llama a la implementación unificada
    await SecurityImplementation.enableSecureMode();
  }
}