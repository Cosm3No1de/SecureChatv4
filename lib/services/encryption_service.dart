import 'package:encrypt/encrypt.dart' as encrypt_lib;
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart' as crypto;
// import 'dart:convert';
// import 'package:crypto/crypto.dart';
// import 'dart:math';

class EncryptionService {
  static encrypt_lib.Key? _key;

  static const _storage = FlutterSecureStorage();
  static const _keyStorageKey =
      'secure_chat_encryption_key_v3'; // Increased version to clear bad keys

  /// Initializes the encryption service.
  /// Generates a new key if none exists in secure storage.
  static Future<void> init() async {
    try {
      String? storedKeyBase64 = await _storage.read(key: _keyStorageKey);

      if (storedKeyBase64 == null) {
        // Generate new cryptographic keys using the library's secure random
        final key = encrypt_lib.Key.fromSecureRandom(32);
        await _storage.write(key: _keyStorageKey, value: key.base64);
        _key = key;
      } else {
        _key = encrypt_lib.Key.fromBase64(storedKeyBase64);
      }

      debugPrint("✅ Encryption key loaded/generated successfully.");
    } catch (e) {
      debugPrint("CRITICAL ENCRYPTION ERROR: $e");
      throw Exception("Failed to initialize Secure Encryption: $e");
    }
  }

  /// IMPLEMENTACIÓN OPCIÓN 3: Derivar la clave criptográfica desde el PIN del usuario.
  /// Llama a esta función en lugar de init() cuando el usuario introduzca su PIN.
  /// Esto asegura que la llave NUNCA se guarde en almacenamiento, mitigando
  /// volcados de memoria en dispositivos rooteados.
  static Future<void> deriveKeyFromPIN(String pin) async {
    try {
      // Usar PBKDF2 para derivar una clave fuerte de 256-bit (32 bytes)
      final pbkdf2 = crypto.Pbkdf2(
        macAlgorithm: crypto.Hmac.sha256(),
        iterations: 100000, 
        bits: 256,
      );

      // La sal (Salt) evita ataques de diccionario precomputados.
      // Generamos una sal única por instalación y la almacenamos.
      String? storedSaltBase64 = await _storage.read(key: 'encryption_salt_v3');
      List<int> salt;
      
      if (storedSaltBase64 == null) {
        salt = encrypt_lib.IV.fromSecureRandom(16).bytes; // 16 bytes aleatorios
        await _storage.write(
          key: 'encryption_salt_v3', 
          value: encrypt_lib.IV(Uint8List.fromList(salt)).base64
        );
      } else {
        salt = encrypt_lib.IV.fromBase64(storedSaltBase64).bytes;
      }

      final secretKey = await pbkdf2.deriveKey(
        secretKey: crypto.SecretKey(utf8.encode(pin)),
        nonce: salt,
      );
      
      final keyBytes = await secretKey.extractBytes();
      _key = encrypt_lib.Key(Uint8List.fromList(keyBytes));
      
      debugPrint("✅ Key derivado exitosamente usando PBKDF2 (Memoria Efímera)");
    } catch (e) {
      debugPrint("ERROR de Derivación: $e");
      throw Exception("Fallo al derivar clave criptográfica.");
    }
  }

  /// Injects an external Session Key (e.g. from ECDH Shared Secret)
  static void setCustomKey(List<int> bytes) {
    if (bytes.length != 32) throw Exception("Key must be 32 bytes for AES-256");
    _key = encrypt_lib.Key(Uint8List.fromList(bytes));
    debugPrint("✅ Session Key (ECDH) Overridden and Locked In!");
  }

  /// Encrypts in a separate thread (Isolate) to prevent UI JANK
  static Future<String> encryptOptimized(String plainText) async {
    if (_key == null) throw Exception("Key not loaded");
    if (plainText.isEmpty) return "";

    final iv = encrypt_lib.IV.fromSecureRandom(16);
    final params = {'text': plainText, 'key': _key!.base64, 'iv': iv.base64};

    final encryptedText = await compute(_encryptInIsolate, params);
    // Prepend the IV to the cipher text
    return "${iv.base64}:$encryptedText";
  }

  static String _encryptInIsolate(Map<String, String> params) {
    final key = encrypt_lib.Key.fromBase64(params['key']!);
    final iv = encrypt_lib.IV.fromBase64(params['iv']!);
    final encrypter = encrypt_lib.Encrypter(
      encrypt_lib.AES(key, mode: encrypt_lib.AESMode.sic),
    );
    return encrypter.encrypt(params['text']!, iv: iv).base64;
  }

  /// Encrypts plain text and returns Base64 encoded string (Sync)
  static String encrypt(String plainText) {
    if (_key == null) {
      throw Exception("EncryptionService not initialized. Call init() first.");
    }
    if (plainText.isEmpty) return "";

    try {
      final iv = encrypt_lib.IV.fromSecureRandom(16);
      final encrypter = encrypt_lib.Encrypter(
        encrypt_lib.AES(_key!, mode: encrypt_lib.AESMode.sic),
      );
      final encrypted = encrypter.encrypt(plainText, iv: iv);
      return "${iv.base64}:${encrypted.base64}";
    } catch (e) {
      debugPrint("Encryption Error: $e");
      return "";
    }
  }

  /// Decrypts in a separate thread (Isolate) to prevent UI JANK
  static Future<String> decryptOptimized(String payload) async {
    if (_key == null) return "Error: Key not loaded";
    if (payload.isEmpty) return "";
    if (!payload.contains(':')) {
      return "⚠️ Error: Mensaje en formato antiguo"; 
    }

    final parts = payload.split(':');
    if (parts.length != 2) return "⚠️ Error de formato";
    
    final params = {
      'text': parts[1],
      'key': _key!.base64,
      'iv': parts[0],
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
  static String decrypt(String payload) {
    if (_key == null) return "System: Encryption Error";
    if (payload.isEmpty) return "";
    if (!payload.contains(':')) return "⚠️ Error de formato antiguo";

    try {
      final parts = payload.split(':');
      if (parts.length != 2) return "⚠️ Error de formato";
      
      final iv = encrypt_lib.IV.fromBase64(parts[0]);
      final encrypter = encrypt_lib.Encrypter(
        encrypt_lib.AES(_key!, mode: encrypt_lib.AESMode.sic),
      );
      return encrypter.decrypt64(parts[1], iv: iv);
    } catch (e) {
      return "🔒 Mensaje Cifrado (Error)";
    }
  }
}
