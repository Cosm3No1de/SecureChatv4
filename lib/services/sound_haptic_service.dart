import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class SoundHapticService {
  static final SoundHapticService _instance = SoundHapticService._internal();
  factory SoundHapticService() => _instance;
  SoundHapticService._internal();

  final AudioPlayer _player = AudioPlayer();

  Future<void> _playSound(String assetPath) async {
    try {
      await _player.stop(); // Stop potential overlap for crisp UI sounds
      await _player.play(AssetSource(assetPath));
    } catch (e) {
      // Fail silently if asset is missing or audio fails
      // print("Audio Error: $e");
    }
  }

  static Future<void> playClick() async {
    await HapticFeedback.lightImpact();
    await _instance._playSound('sounds/click.mp3');
  }

  static Future<void> playSent() async {
    await HapticFeedback.mediumImpact();
    await _instance._playSound('sounds/sent.mp3');
  }

  static Future<void> playReceived() async {
    await HapticFeedback.heavyImpact();
    await _instance._playSound('sounds/received.mp3');
  }
}
