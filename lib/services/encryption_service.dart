import 'package:encrypt/encrypt.dart' as encrypt_lib;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
// import 'dart:convert';
// import 'package:crypto/crypto.dart';
// import 'dart:math';

class EncryptionService {
  static encrypt_lib.Key? _key;
  static encrypt_lib.IV? _iv;
  static encrypt_lib.Encrypter? _encrypter;

  static const _storage = FlutterSecureStorage();
  static const _keyStorageKey =
      'secure_chat_encryption_key_v2'; // Versioned key
  static const _ivStorageKey = 'secure_chat_encryption_iv_v2';

  /// Initializes the encryption service.
  /// Generates a new key if none exists in secure storage.
  static Future<void> init() async {
    try {
      String? storedKeyBase64 = await _storage.read(key: _keyStorageKey);
      String? storedIVBase64 = await _storage.read(key: _ivStorageKey);

      if (storedKeyBase64 == null || storedIVBase64 == null) {
        // Generate new cryptographic keys using the library's secure random
        final key = encrypt_lib.Key.fromSecureRandom(32);
        final iv = encrypt_lib.IV.fromSecureRandom(16);

        await _storage.write(key: _keyStorageKey, value: key.base64);
        await _storage.write(key: _ivStorageKey, value: iv.base64);

        _key = key;
        _iv = iv;
      } else {
        _key = encrypt_lib.Key.fromBase64(storedKeyBase64);
        _iv = encrypt_lib.IV.fromBase64(storedIVBase64);
      }

      _encrypter = encrypt_lib.Encrypter(
        encrypt_lib.AES(_key!, mode: encrypt_lib.AESMode.sic),
      );

      debugPrint("✅ Encryption keys loaded/generated successfully.");
    } catch (e) {
      debugPrint("CRITICAL ENCRYPTION ERROR: $e");
      // If secure storage fails (common on some android emulators without setup),
      // we might want to fallback to a temporary session key or crash.
      // For a SECURE chat, we crash or warn.
      throw Exception("Failed to initialize Secure Encryption: $e");
    }
  }

  // _generateRandomKey removed in favor of fromSecureRandom

  // ... (previous code)

  /// Encrypts in a separate thread (Isolate) to prevent UI JANK
  static Future<String> encryptOptimized(String plainText) async {
    if (_key == null || _iv == null) throw Exception("Keys not loaded");
    if (plainText.isEmpty) return "";

    final params = {'text': plainText, 'key': _key!.base64, 'iv': _iv!.base64};

    return await compute(_encryptInIsolate, params);
  }

  static String _encryptInIsolate(Map<String, String> params) {
    final key = encrypt_lib.Key.fromBase64(params['key']!);
    final iv = encrypt_lib.IV.fromBase64(params['iv']!);
    final encrypter = encrypt_lib.Encrypter(
      encrypt_lib.AES(key, mode: encrypt_lib.AESMode.sic),
    );
    return encrypter.encrypt(params['text']!, iv: iv).base64;
  }

  /// Encrypts plain text and returns Base64 encoded string
  static String encrypt(String plainText) {
    // ... existing sync implementation
    if (_encrypter == null) {
      throw Exception("EncryptionService not initialized. Call init() first.");
    }
    if (plainText.isEmpty) return "";

    try {
      final encrypted = _encrypter!.encrypt(plainText, iv: _iv);
      return encrypted.base64;
    } catch (e) {
      debugPrint("Encryption Error: $e");
      return "";
    }
  }

  // ... (previous code)

  /// Decrypts in a separate thread (Isolate) to prevent UI JANK
  static Future<String> decryptOptimized(String encryptedText) async {
    if (_key == null || _iv == null) return "Error: Keys not loaded";
    if (encryptedText.isEmpty) return "";

    // We pass the RAW bytes or strings to the isolate
    // Keys must be passed because Isolate doesn't share static state
    final params = {
      'text': encryptedText,
      'key': _key!.base64,
      'iv': _iv!.base64,
    };

    return await compute(_decryptInIsolate, params);
  }

  /// Top-level function for the Isolate
  static String _decryptInIsolate(Map<String, String> params) {
    try {
      final key = encrypt_lib.Key.fromBase64(params['key']!);
      final iv = encrypt_lib.IV.fromBase64(params['iv']!);
      final encrypter = encrypt_lib.Encrypter(
        encrypt_lib.AES(key, mode: encrypt_lib.AESMode.sic),
      );

      return encrypter.decrypt64(params['text']!, iv: iv);
    } catch (e) {
      return "⚠️ Decryption Fail";
    }
  }

  /// Synchronous fallback (Legacy)
  static String decrypt(String encryptedText) {
    // ... existing implementation
    if (_encrypter == null) return "System: Encryption Error";
    if (encryptedText.isEmpty) return "";

    try {
      return _encrypter!.decrypt64(encryptedText, iv: _iv);
    } catch (e) {
      return "🔒 Mensaje Cifrado (Clave desconocida)";
    }
  }
}
