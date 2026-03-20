import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:random_string/random_string.dart';
import 'key_exchange_service.dart';
import 'encryption_service.dart';

class InvitationService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'channels';

  /// Creates a secure channel entry in Firestore.
  /// Returns the generated code for correct sharing.
  /// The document ID will be used as the actual 'channelId' for internal references.
  static Future<Map<String, String>> createSecureChannel({
    required String hostId,
    required String hostNickname,
  }) async {
    // Generate a simple Human Readable Code (e.g., A7X-99B)
    String code =
        "${randomAlphaNumeric(3).toUpperCase()}-${randomAlphaNumeric(3).toUpperCase()}";

    // 1. Generate Host KeyPair (ECDH)
    final hostKeyPair = await KeyExchangeService.generateKeyPair();
    final hostPubKeyBase64 = await KeyExchangeService.exportPublicKeyBase64(hostKeyPair);

    // Create the document
    DocumentReference docRef = await _db.collection(_collection).add({
      'code': code,
      'hostId': hostId,
      'hostNickname': hostNickname,
      'hostPubKey': hostPubKeyBase64, // ECDH Key Included
      'guestId': null,
      'guestNickname': null,
      'guestPubKey': null,
      'status': 'waiting',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Save locally to await guest
    await KeyExchangeService.registerHostKeyPair(docRef.id, hostKeyPair);

    return {'code': code, 'channelId': docRef.id};
  }

  /// Attempts to join a channel using the code.
  /// Returns the channelId if successful, or throws/returns null if failed.
  static Future<String?> joinChannel({
    required String code,
    required String guestId,
    required String guestNickname,
  }) async {
    // 1. Find the channel by code
    final querySnapshot = await _db
        .collection(_collection)
        .where('code', isEqualTo: code)
        .where('status', isEqualTo: 'waiting')
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) {
      return null; // Channel not found or not waiting
    }

    final doc = querySnapshot.docs.first;
    final docRef = doc.reference;
    final hostPubKeyBase64 = doc['hostPubKey'] as String;

    // 1. Generate Guest KeyPair (ECDH)
    final guestKeyPair = await KeyExchangeService.generateKeyPair();
    final guestPubKeyBase64 = await KeyExchangeService.exportPublicKeyBase64(guestKeyPair);

    // 2. Compute Master Shared Secret
    final sharedSecret = await KeyExchangeService.calculateSharedSecretFromBase64(
      otherUserPublicBase64: hostPubKeyBase64, myKey: guestKeyPair
    );
    final sharedKeyBytes = await sharedSecret.extractBytes();
    
    // 3. Inject into localized EncryptionEngine
    EncryptionService.setCustomKey(sharedKeyBytes);

    // 4. Update the channel with guest info and guest Public Key!
    await docRef.update({
      'guestId': guestId,
      'guestNickname': guestNickname,
      'guestPubKey': guestPubKeyBase64, // Triggers Host computation
      'status': 'connected',
    });

    return docRef.id;
  }

  /// Helper to generate the text message for sharing
  static String generateShareMessage(String code) {
    // Encode the code just in case, though it's alphanumeric
    final safeCode = Uri.encodeComponent(code);
    return "🔒 Enlace Seguro Cosm3. Conecta conmigo aquí: https://cosm3-chat.web.app/?code=$safeCode";
  }
}
