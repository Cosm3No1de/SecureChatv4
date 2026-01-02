import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message_model.dart';
// import 'encryption_service.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Listens to secure_messages collection for a specific channel
  Stream<List<MessageModel>> getMessages(String channelId) {
    return _db
        .collection('channels')
        .doc(channelId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return MessageModel.fromMap(doc.id, doc.data());
          }).toList();
        });
  }

  /// Listens to the channel document (for typing status updates)
  Stream<DocumentSnapshot> getChannelStream(String channelId) {
    return _db.collection('channels').doc(channelId).snapshots();
  }

  /// Updates the typing status for a user in a channel
  Future<void> setTypingStatus(String channelId, String userId, bool isTyping) {
    return _db.collection('channels').doc(channelId).set({
      'typingUsers': {userId: isTyping},
    }, SetOptions(merge: true));
  }

  /// Saves ALREADY ENCRYPTED content to Firestore
  /// User must manually call EncryptionService.encrypt() before passing data here.
  Future<void> sendMessage({
    required String channelId,
    required String encryptedContent,
    required String senderId,
    required String senderAlias,
    DateTime? expiresAt,
  }) async {
    if (encryptedContent.isEmpty) return;

    // 2. Prepare Data
    // 3. Save to Firestore
    await _db.collection('channels').doc(channelId).collection('messages').add({
      'senderId': senderId,
      'encryptedContent': encryptedContent,
      'timestamp': FieldValue.serverTimestamp(),
      'type': 'text',
      'isEncrypted': true,
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt) : null,
      'senderAlias': senderAlias,
      'status': 1, // Sent
    });
  }

  /// Mark messages not sent by current user as read (status=2)
  Future<void> markMessagesAsRead(
    String channelId,
    String currentUserId,
  ) async {
    final batch = _db.batch();

    // Query unread messages (status=1)
    // We cannot easily filter by senderId != currentUserId in the query with status==1
    // without a composite index often.
    // Simplest: Query status=1, iterate and check senderId.
    final snapshot = await _db
        .collection('channels')
        .doc(channelId)
        .collection('messages')
        .where('status', isEqualTo: 1)
        .get();

    for (var doc in snapshot.docs) {
      if (doc['senderId'] != currentUserId) {
        batch.update(doc.reference, {'status': 2});
      }
    }

    await batch.commit();
  }

  /// Placeholder for Image Encrypted Transmission (Level 3 Security)
  Future<void> sendImageMessage({
    required String channelId,
    required List<int> imageBytes,
    required String senderId,
  }) async {
    // 1. Compress Image
    // 2. Encrypt Bytes (AES)
    // 3. Upload Encrypted Blob to Firebase Storage
    // 4. Get Download URL
    // 5. Encrypt URL
    // 6. Save Message with type='image' and encryptedContent=EncryptedURL

    // Implementation Pending Handshake Protocol
    throw UnimplementedError(
      "Secure Image Transmission requires Key Exchange Implementation.",
    );
  }
}
