import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:random_string/random_string.dart';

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

    // Create the document
    DocumentReference docRef = await _db.collection(_collection).add({
      'code': code,
      'hostId': hostId,
      'hostNickname': hostNickname,
      'guestId': null,
      'guestNickname': null,
      'status': 'waiting',
      'createdAt': FieldValue.serverTimestamp(),
    });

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

    final docRef = querySnapshot.docs.first.reference;

    // 2. Update the channel with guest info
    await docRef.update({
      'guestId': guestId,
      'guestNickname': guestNickname,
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
