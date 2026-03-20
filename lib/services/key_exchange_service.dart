import 'package:cryptography/cryptography.dart';
import 'dart:convert';

class KeyExchangeService {
  // RFC 7748: X25519 for ECDH Key Exchange
  static final _algorithm = X25519();
  static final Map<String, SimpleKeyPair> _pendingKeyPairs = {};

  /// Generates a new Public/Private KeyPair
  static Future<SimpleKeyPair> generateKeyPair() async {
    return await _algorithm.newKeyPair();
  }

  static Future<String> exportPublicKeyBase64(SimpleKeyPair keyPair) async {
    final pubKey = await keyPair.extractPublicKey();
    return base64Encode(pubKey.bytes);
  }

  static Future<void> registerHostKeyPair(String channelId, SimpleKeyPair keyPair) async {
    _pendingKeyPairs[channelId] = keyPair;
  }

  static Future<SimpleKeyPair?> getHostKeyPair(String channelId) async {
    return _pendingKeyPairs[channelId];
  }
  
  static void cleanup(String channelId) {
    _pendingKeyPairs.remove(channelId);
  }

  /// Calculates the Shared Secret (Master Key)
  static Future<SecretKey> calculateSharedSecretFromBase64({
    required String otherUserPublicBase64,
    required SimpleKeyPair myKey,
  }) async {
    final remotePubBytes = base64Decode(otherUserPublicBase64);
    final remotePublicKey = SimplePublicKey(remotePubBytes, type: KeyPairType.x25519);
    
    return await _algorithm.sharedSecretKey(
      keyPair: myKey,
      remotePublicKey: remotePublicKey,
    );
  }
}
