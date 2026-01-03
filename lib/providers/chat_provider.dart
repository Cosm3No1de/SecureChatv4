import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/firestore_service.dart';
import '../services/encryption_service.dart';
import '../models/message_model.dart';
import 'auth_provider.dart';

// 1. Chat State class
class ChatState {
  final bool isSending;
  final String? error;

  const ChatState({this.isSending = false, this.error});

  ChatState copyWith({bool? isSending, String? error}) {
    return ChatState(isSending: isSending ?? this.isSending, error: error);
  }
}

// 2. Chat Controller (Notifier)
class ChatController extends Notifier<ChatState> {
  late final FirestoreService _firestoreService;

  @override
  ChatState build() {
    _firestoreService = ref.watch(firestoreServiceProvider);
    return const ChatState();
  }

  Future<void> sendMessage({
    required String channelId,
    required String text,
    required String senderAlias,
    Duration? ttl,
  }) async {
    // Prevent duplicate sends
    if (state.isSending) return;

    final user = ref.read(authProvider);
    if (user.userId == null) {
      state = state.copyWith(error: "User not authenticated");
      return;
    }

    state = state.copyWith(isSending: true, error: null);

    try {
      final encryptedContent = await EncryptionService.encryptOptimized(text);

      final DateTime? expires = ttl != null ? DateTime.now().add(ttl) : null;

      await _firestoreService.sendMessage(
        channelId: channelId,
        encryptedContent: encryptedContent,
        senderId: user.userId!,
        expiresAt: expires,
        senderAlias: senderAlias,
      );

      // Success state (isSending becomes false)
      state = state.copyWith(isSending: false);
    } catch (e) {
      state = state.copyWith(isSending: false, error: e.toString());
    }
  }

  void setTyping(String channelId, bool isTyping) {
    final uid = ref.read(authProvider).userId;
    if (uid != null) {
      _firestoreService.setTypingStatus(channelId, uid, isTyping);
    }
  }
}

// 3. Providers

// Dependency Injection for FirestoreService
final firestoreServiceProvider = Provider((ref) => FirestoreService());

// Chat Controller Provider
final chatControllerProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);

// Messages Stream Provider (Family to accept channelId)
final chatMessagesProvider = StreamProvider.family<List<MessageModel>, String>((
  ref,
  channelId,
) {
  final fs = ref.watch(firestoreServiceProvider);
  return fs.getMessages(channelId);
});

// Typing Status Stream Provider
final typingStatusProvider = StreamProvider.family<List<String>, String>((
  ref,
  channelId,
) {
  final fs = ref.read(firestoreServiceProvider); // read is fine here
  // Mapping the specific typing logic from the UI to here is better
  return fs.getChannelStream(channelId).map((snapshot) {
    if (!snapshot.exists) return [];

    final data = snapshot.data() as Map<String, dynamic>?;
    if (data == null || !data.containsKey('typingUsers')) return [];

    final typingMap = data['typingUsers'] as Map<String, dynamic>;
    final myUid = ref.read(authProvider).userId;

    final typingUsers = <String>[];
    typingMap.forEach((uid, isTyping) {
      if (uid != myUid && isTyping == true) {
        typingUsers.add(uid);
      }
    });
    return typingUsers;
  });
});
