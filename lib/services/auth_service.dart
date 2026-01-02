import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'biometric_service.dart';

class AuthService {
  static const String _nicknameKey = 'user_nickname';
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Trigger Biometric Authentication (Fingerprint/FaceID)
  static Future<bool> authenticateUser() async {
    return await BiometricService.authenticate();
  }

  /// Gets the authenticated User ID (Firebase UID).
  /// Signs in anonymously if not already signed in.
  static Future<String> getUserId() async {
    User? user = _auth.currentUser;

    if (user == null) {
      // Authenticate with Firebase anonymously to get a secure Token/UID
      final userCredential = await _auth.signInAnonymously();
      user = userCredential.user;
    }

    if (user == null) throw Exception("Failed to authenticate with Firebase");

    return user.uid;
  }

  /// Sets the user's nickname locally.
  static Future<void> setNickname(String nick) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nicknameKey, nick);
  }

  /// Gets the user's nickname, returns null if not set.
  static Future<String?> getNickname() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_nicknameKey);
  }
}
