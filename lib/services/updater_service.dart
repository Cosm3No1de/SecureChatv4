import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdaterService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Verifica si la app requiere una actualización obligatoria de seguridad.
  /// Llama a esta función después de iniciar Firebase en main.dart
  static Future<void> checkForUpdates(BuildContext context) async {
    try {
      final doc = await _firestore.collection('app_config').doc('version_info').get();
      
      if (!doc.exists) return;

      final data = doc.data()!;
      final requiredVersion = data['required_version'] as String;
      final updateUrl = data['update_url'] as String;
      final isMandatory = data['is_mandatory'] as bool? ?? false;

      // Obtener la versión local instalada (requerirías instalar package_info_plus)
      // Pero por ahora lo mockeamos estáticamente al pubspec (1.0.0+1)
      const currentVersion = "1.0.0"; // Aquí integrarías package_info_plus

      if (_isUpdateRequired(currentVersion, requiredVersion)) {
        if (context.mounted) {
          _showUpdatePrompt(context, updateUrl, isMandatory);
        }
      }
    } catch (e) {
      debugPrint("Fallo al verificar actualizaciones: $e");
    }
  }

  static bool _isUpdateRequired(String currentVersion, String requiredVersion) {
    // Lógica básica de comparación semántica (simplificada)
    final cv = currentVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final rv = requiredVersion.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    
    for (int i = 0; i < 3; i++) {
      final cNum = cv.length > i ? cv[i] : 0;
      final rNum = rv.length > i ? rv[i] : 0;
      if (cNum < rNum) return true;
      if (cNum > rNum) return false;
    }
    return false;
  }

  static void _showUpdatePrompt(BuildContext context, String apkUrl, bool mandatory) {
    showDialog(
      context: context,
      barrierDismissible: !mandatory,
      builder: (BuildContext context) {
        return WillPopScope(
          onWillPop: () async => !mandatory,
          child: AlertDialog(
            title: const Text('Actualización de Seguridad Crítica'),
            content: const Text('Se ha lanzado una nueva versión segura requerida para mantener tu protección.'),
            actions: [
              if (!mandatory)
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Más Tarde'),
                ),
              ElevatedButton(
                onPressed: () async {
                  final uri = Uri.parse(apkUrl);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: const Text('Descargar e Instalar'),
              ),
            ],
          ),
        );
      },
    );
  }
}
