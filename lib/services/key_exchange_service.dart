import 'package:cryptography/cryptography.dart';

class KeyExchangeService {
  // Use X25519 for Key Exchange
  static final _algorithm = X25519();

  /// Generates a new Public/Private KeyPair
  static Future<SimpleKeyPair> generateKeyPair() async {
    return await _algorithm.newKeyPair();
  }

  /// Calculates the Shared Secret (Master Key)
  /// [otherUserPublic] is the public key received from the other user
  /// [myKey] is my own key pair (private + public)
  static Future<SecretKey> calculateSharedSecret({
    required SimplePublicKey otherUserPublic,
    required SimpleKeyPair myKey,
  }) async {
    final sharedSecret = await _algorithm.sharedSecretKey(
      keyPair: myKey,
      remotePublicKey: otherUserPublic,
    );
    return sharedSecret;
  }
}
