import 'package:shared_preferences/shared_preferences.dart';

class HistoryService {
  static const String _key = 'saved_channels';

  /// Guarda un canal en el historial.
  /// Si ya existe, lo mueve al inicio (más reciente).
  static Future<void> saveChannel(String channelId) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> channels = prefs.getStringList(_key) ?? [];

    // Remover si existe para moverlo al tope
    channels.remove(channelId);
    
    // Insertar al inicio
    channels.insert(0, channelId);

    // Guardar
    await prefs.setStringList(_key, channels);
  }

  /// Obtiene la lista de canales guardados.
  static Future<List<String>> getChannels() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? [];
  }

  /// Elimina un canal específico del historial.
  static Future<void> removeChannel(String channelId) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> channels = prefs.getStringList(_key) ?? [];

    channels.remove(channelId);
    
    await prefs.setStringList(_key, channels);
  }
}
