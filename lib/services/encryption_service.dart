import 'package:encrypt/encrypt.dart' as encrypt_lib;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class EncryptionService {
  // 32 Characters Key (AES-256) loaded from Environment Variable
  static final _key = encrypt_lib.Key.fromUtf8(
    dotenv.env['ENCRYPTION_KEY'] ?? 'ERROR_NO_KEY_FOUND_IN_ENV_FILE!!!!',
  );
  // 16 Characters IV loaded from Environment Variable
  static final _iv = encrypt_lib.IV.fromUtf8(
    dotenv.env['ENCRYPTION_IV'] ?? 'ERROR_NO_IV_FOUND!',
  );

  static final _encrypter = encrypt_lib.Encrypter(
    encrypt_lib.AES(_key, mode: encrypt_lib.AESMode.sic), // SIC Mode
  );

  /// Encrypts plain text and returns Base64 encoded string
  static String encrypt(String plainText) {
    if (plainText.isEmpty) return "";
    final encrypted = _encrypter.encrypt(plainText, iv: _iv);
    return encrypted.base64;
  }

  /// Decrypts Base64 encoded encrypted string
  static String decrypt(String encryptedText) {
    if (encryptedText.isEmpty) return "";
    try {
      return _encrypter.decrypt64(encryptedText, iv: _iv);
    } catch (e) {
      // In case of error (e.g. bad format or wrong key), return error text or raw
      return "Error: Decryption Failed";
    }
  }
}
