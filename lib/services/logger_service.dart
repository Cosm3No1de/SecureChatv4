import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class LoggerService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Registra un intento de vulneración o fallo de seguridad crítico
  static Future<void> logSecurityAlert({
    required String eventType,
    required String description,
    String? userId,
  }) async {
    try {
      String deviceType = kIsWeb ? "Web Browser" : "Mobile App";
      
      await _firestore.collection('security_alerts').add({
        'timestamp': FieldValue.serverTimestamp(),
        'event_type': eventType,
        'description': description,
        'device_type': deviceType,
        'user_id': userId ?? 'Anonymous/Unknown',
        'status': 'UNRESOLVED', // Mantenemos el estado para el dashboard
      });
      print("🚨 Alerta Crítica Subida al Dashboard: $eventType");
    } catch (e) {
      print("Error al subir log de seguridad: $e");
    }
  }

  /// Registra que un usuario está activo en la red (Radar de Agentes)
  static Future<void> updatePresence(String alias) async {
    if (alias.isEmpty) return;
    try {
      await _firestore.collection('connected_users').doc(alias).set({
        'last_seen': FieldValue.serverTimestamp(),
        'status': 'ONLINE',
      }, SetOptions(merge: true));
    } catch (e) {
      print("Error en presence: $e");
    }
  }
}

