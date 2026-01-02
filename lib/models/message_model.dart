import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String id;
  final String senderId;
  final String encryptedContent;
  final Timestamp timestamp;
  final String type; // 'text', 'image'
  final Timestamp? expiresAt; // For ephemeral messages (TTL)
  final bool isEncrypted;
  final String? senderAlias;
  final int status; // 0=Sending, 1=Sent, 2=Read

  MessageModel({
    required this.id,
    required this.senderId,
    required this.encryptedContent,
    required this.timestamp,
    this.type = 'text',
    this.expiresAt,
    this.isEncrypted = true,
    this.senderAlias,
    this.status = 1, // Default processing assumes sent if hitting firestore
  });

  /// Converts the message to a Map for uploading to Firestore
  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'encryptedContent': encryptedContent,
      'timestamp': timestamp,
      'type': type,
      'expiresAt': expiresAt,
      'isEncrypted': isEncrypted,
      'senderAlias': senderAlias,
      'status': status,
    };
  }

  /// Creates a MessageModel from a Firestore document map
  factory MessageModel.fromMap(String id, Map<String, dynamic> map) {
    try {
      return MessageModel(
        id: id,
        senderId: map['senderId']?.toString() ?? 'Unknown',
        encryptedContent:
            map['encryptedContent']?.toString() ?? 'Error de datos',
        timestamp: (map['timestamp'] != null && map['timestamp'] is Timestamp)
            ? map['timestamp'] as Timestamp
            : Timestamp.now(),
        type: map['type']?.toString() ?? 'text',
        expiresAt: (map['expiresAt'] != null && map['expiresAt'] is Timestamp)
            ? map['expiresAt'] as Timestamp
            : null,
        isEncrypted: map['isEncrypted'] as bool? ?? true,
        senderAlias: map['senderAlias']?.toString(),
        status: (map['status'] as int?) ?? 1,
      );
    } catch (e) {
      // Fallback de Emergencia: Si el mapa está corrupto, devolvemos un mensaje de error seguro.
      return MessageModel(
        id: id,
        senderId: 'System',
        encryptedContent: 'Error de integridad de datos',
        timestamp: Timestamp.now(),
        isEncrypted: false,
        status: 2,
        type: 'error',
      );
    }
  }
}
