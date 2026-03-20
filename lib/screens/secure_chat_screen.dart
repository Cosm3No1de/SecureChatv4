import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart'; // For kIsWeb
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
// import 'dart:ui' as ui;
// import 'dart:io';
// import 'package:path_provider/path_provider.dart';
import 'decoy_screen.dart';
import 'package:intl/intl.dart';
// import 'package:share_plus/share_plus/share_plus.dart';

import '../services/firestore_service.dart';
import '../services/encryption_service.dart';
import '../services/key_exchange_service.dart';
import '../models/message_model.dart';
import '../services/notification_service.dart';
import '../services/sound_haptic_service.dart';

import '../services/history_service.dart';
import '../widgets/secure_message_bubble.dart';

// Providers
import '../providers/chat_provider.dart';
import '../providers/auth_provider.dart';

class SecureChatScreen extends ConsumerStatefulWidget {
  final String channelId;
  final String senderAlias;
  const SecureChatScreen({
    super.key,
    required this.channelId,
    this.senderAlias = "Anónimo",
  });

  @override
  ConsumerState<SecureChatScreen> createState() => _SecureChatScreenState();
}

class _SecureChatScreenState extends ConsumerState<SecureChatScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Getters to bridge Refactor
  String? get _myUserId => ref.read(authProvider).userId;
  FirestoreService get _firestoreService => ref.read(firestoreServiceProvider);

  // Local UI state (removed business logic state)
  Timer? _typingDebounce;
  bool _showScrollFab = false;
  
  // Handshake listener
  StreamSubscription? _channelSub;
  bool _isE2eeActive = false;

  // TTL State (UI preference, local is fine or could be provider)
  Duration? _ttlDuration;
  String _ttlLabel = "OFF";

  // Design Constants (Ghost Protocol V4)
  final Color _bgTop = const Color(0xFF030008); 
  final Color _bgCenter = const Color(0xFF0D021A); 
  final Color _bgBottom = const Color(0xFF080112); 
  final Color _cyanAccent = const Color(0xFFAA00FF); // Neon Purple
  final Color _blueAccent = const Color(0xFF00E5FF); // Electric Cyan
  final Color _orangeAlert = const Color(0xFFFF2A55); // Neon Carmesi

  // App Lifecycle State for Notifications
  // AppLifecycleState _appState = AppLifecycleState.resumed;

  // New Message Detection State
  // String? _lastKnownMessageId;

  @override
  void initState() {
    super.initState();
    // Auth check is handled by provider
    ref.read(authProvider.notifier).checkAuth();

    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addObserver(this);
    NotificationService().init();
    HistoryService.saveChannel(widget.channelId);

    // 🔑 LISTEN FOR GUEST JOINING TO COMPLETE ECDH HANDSHAKE
    _channelSub = _firestoreService.getChannelStream(widget.channelId).listen((doc) async {
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        
        // E2EE Trigger for visuals
        if (data['guestPubKey'] != null) {
          if (!_isE2eeActive && mounted) {
            setState(() {
              _isE2eeActive = true;
            });
          }

          // If there's a guest key AND I'm the Host
          if (data['hostId'] == _myUserId) {
            final hostKey = await KeyExchangeService.getHostKeyPair(widget.channelId);
            if (hostKey != null) {
              // Guest has joined! Compute secret!
              final sharedSecret = await KeyExchangeService.calculateSharedSecretFromBase64(
                  otherUserPublicBase64: data['guestPubKey'], 
                  myKey: hostKey
              );
              final keyBytes = await sharedSecret.extractBytes();
              EncryptionService.setCustomKey(keyBytes);
              KeyExchangeService.cleanup(widget.channelId); 
              if (mounted) setState(() {}); // Refresh chat view to decrypt!
            }
          }
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // _appState = state;
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    _channelSub?.cancel();
    if (_myUserId != null) {
      _firestoreService.setTypingStatus(widget.channelId, _myUserId!, false);
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    // Since list is reversed, offset 0 is bottom. Higher offset means we are up in history.
    final show = _scrollController.offset > 300;
    if (show != _showScrollFab) {
      setState(() => _showScrollFab = show);
    }
  }

  void _copyChannelId() {
    Clipboard.setData(ClipboardData(text: widget.channelId));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "📋 ID de Canal copiado",
          style: GoogleFonts.inter(
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: const Color(0xFF1F2937),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _cycleTTL() {
    setState(() {
      if (_ttlDuration == null) {
        _ttlDuration = const Duration(seconds: 30);
        _ttlLabel = "30s";
      } else if (_ttlDuration!.inSeconds == 30) {
        _ttlDuration = const Duration(minutes: 1);
        _ttlLabel = "1m";
      } else if (_ttlDuration!.inMinutes == 1) {
        _ttlDuration = const Duration(minutes: 5);
        _ttlLabel = "5m";
      } else {
        _ttlDuration = null;
        _ttlLabel = "OFF";
      }
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        curve: Curves.easeOut,
        duration: const Duration(milliseconds: 300),
      );
    }
  }

  void _sendMessage() async {
    final String rawText = _messageController.text.trim();
    if (rawText.isEmpty) return;

    // UI Feedback immediately
    _messageController.clear();
    _scrollToBottom();
    SoundHapticService.playSent(); // Optimistic UI sound

    // Delegate to Provider
    await ref
        .read(chatControllerProvider.notifier)
        .sendMessage(
          channelId: widget.channelId,
          text: rawText,
          senderAlias: widget.senderAlias,
          ttl: _ttlDuration,
        );

    // Reset Typing
    _typingDebounce?.cancel();
    ref
        .read(chatControllerProvider.notifier)
        .setTyping(widget.channelId, false);
  }

  void _onTextChanged(String value) {
    _typingDebounce?.cancel();
    ref.read(chatControllerProvider.notifier).setTyping(widget.channelId, true);

    _typingDebounce = Timer(const Duration(seconds: 2), () {
      ref
          .read(chatControllerProvider.notifier)
          .setTyping(widget.channelId, false);
    });
  }

  Future<void> _shareQrImage() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Descarga la imagen manualmente en Web.")),
      );
      return;
    }
    /*
    try {
      final qrValidationResult = QrValidator.validate(
        data: widget.channelId,
        version: QrVersions.auto,
        errorCorrectionLevel: QrErrorCorrectLevel.L,
      );

      if (qrValidationResult.status == QrValidationStatus.valid) {
        final qrCode = qrValidationResult.qrCode!;
        final painter = QrPainter.withQr(
          qr: qrCode,
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: Color(0xFF000000),
          ),
          dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: Color(0xFF000000),
          ),
          gapless: true,
          embeddedImageStyle: null,
          embeddedImage: null,
        );

        final directory = await getTemporaryDirectory();
        final path = '${directory.path}/invite_qr.png';

        final picData = await painter.toImageData(
          2048,
          format: ui.ImageByteFormat.png,
        );
        if (picData != null) {
          final file = await File(path).create();
          await file.writeAsBytes(picData.buffer.asUint8List());

          await SharePlus.instance.share(
            ShareParams(
              files: [XFile(path)],
              text: "Escanea para unirte a mi chat seguro en Cosm3.",
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error sharing QR: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error al generar imagen QR",
              style: GoogleFonts.inter(color: Colors.white),
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  */
  }

  void _showQrCodeDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: _cyanAccent.withValues(alpha: 0.3)),
          ),
          title: Text(
            "Invitación QR Segura",
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: QrImageView(
                    data: widget.channelId,
                    version: QrVersions.auto,
                    size: 180.0,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SelectableText(
                widget.channelId,
                style: GoogleFonts.robotoMono(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                "Cerrar",
                style: GoogleFonts.inter(color: Colors.white54),
              ),
            ),
            if (!kIsWeb)
              ElevatedButton.icon(
                onPressed: _shareQrImage,
                icon: const Icon(Icons.share, color: Colors.black, size: 18),
                label: Text(
                  "COMPARTIR IMAGEN",
                  style: GoogleFonts.inter(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _cyanAccent,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // APP BAR HERO LOGO
  Widget _buildAppBarLogo() {
    return Hero(
      tag: 'appLogo',
      child: Container(
        width: 45,
        height: 45,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: _cyanAccent.withValues(alpha: 0.5),
              blurRadius: 20,
              spreadRadius: -5,
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset('assets/icon.png', fit: BoxFit.contain),
        ),
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Opacity(
        opacity: 0.6,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                  border: Border.all(color: _cyanAccent.withValues(alpha: 0.2)),
                ),
                child: Icon(Icons.lock_outline, size: 40, color: _cyanAccent),
              ),
              const SizedBox(height: 20),
              Text(
                "🔒 Estás en una línea segura.",
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Nadie más puede leer esto.",
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: _cyanAccent.withValues(alpha: 0.7),
                  fontSize: 12,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMessageOptions(MessageModel msg, String text) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy, color: Colors.white),
              title: Text(
                "Copiar Texto",
                style: GoogleFonts.inter(color: Colors.white),
              ),
              onTap: () {
                Clipboard.setData(ClipboardData(text: text));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Texto copiado", style: GoogleFonts.inter()),
                    backgroundColor: _cyanAccent,
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: Text(
                "Ocultar Mensaje (Local)",
                style: GoogleFonts.inter(color: Colors.red),
              ),
              onTap: () {
                // Visual removal only for MVP (would need state management for real hide)
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Mensaje ocultado temporalmente"),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Watch Providers
    final messagesAsync = ref.watch(chatMessagesProvider(widget.channelId));
    final typingAsync = ref.watch(typingStatusProvider(widget.channelId));
    final authState = ref.watch(authProvider);

    if (authState.status == AuthStatus.initial) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      drawer: Drawer(
        backgroundColor: const Color(0xFF1E1E1E),
        child: Column(
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [_bgTop, _bgCenter],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/icon.png', height: 60),
                    const SizedBox(height: 10),
                    Text(
                      "CANALES ACTIVOS",
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<String>>(
                future: HistoryService.getChannels(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return Center(
                      child: CircularProgressIndicator(color: _cyanAccent),
                    );
                  }
                  final channels = snapshot.data!;
                  if (channels.isEmpty) {
                    return Center(
                      child: Text(
                        "No saved channels",
                        style: GoogleFonts.inter(color: Colors.white54),
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: channels.length,
                    itemBuilder: (context, index) {
                      final channel = channels[index];
                      final isCurrent = channel == widget.channelId;
                      return ListTile(
                        leading: Icon(
                          Icons.lock_outline,
                          color: isCurrent ? _cyanAccent : const Color(0xFFC154FF),
                        ),
                        title: Text(
                          channel,
                          style: GoogleFonts.inter(
                            color: isCurrent ? _cyanAccent : Colors.white,
                            fontWeight: isCurrent
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () async {
                            await HistoryService.removeChannel(channel);
                            setState(() {});
                          },
                        ),
                        onTap: () {
                          if (channel == widget.channelId) {
                            Navigator.pop(context);
                          } else {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SecureChatScreen(
                                  channelId: channel,
                                  senderAlias: widget.senderAlias,
                                ),
                              ),
                            );
                          }
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: GestureDetector(
          onTap: _copyChannelId,
          child: Column(
            children: [
              _buildAppBarLogo(), // Hero Transition Target
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isE2eeActive ? Icons.lock : Icons.lock_open,
                    color: _isE2eeActive ? Colors.greenAccent : Colors.orangeAccent,
                    size: 10,
                  ),
                  const SizedBox(width: 4),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 500),
                    child: Text(
                      _isE2eeActive ? "X25519 CONECTADO" : "ESPERANDO INVITADO...",
                      key: ValueKey(_isE2eeActive),
                      style: GoogleFonts.inter(
                        color: _isE2eeActive ? Colors.greenAccent : Colors.orangeAccent,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code, color: Colors.white),
            onPressed: _showQrCodeDialog,
            tooltip: "Mostrar Qr",
          ),
          IconButton(
            icon: const Icon(Icons.calculate_outlined, color: Colors.white54),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DecoyScreen()),
              );
            },
            tooltip: "Modo Camuflaje",
          ),
          const SizedBox(width: 10),
        ],
        iconTheme: IconThemeData(color: Colors.white),
      ),
      floatingActionButton: _showScrollFab
          ? FloatingActionButton.small(
              backgroundColor: _cyanAccent.withValues(alpha: 0.8),
              onPressed: _scrollToBottom,
              child: const Icon(Icons.keyboard_arrow_down, color: Colors.black),
            )
          : null,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgCenter, _bgBottom],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: Column(
          children: [
            SizedBox(
              height: kToolbarHeight + MediaQuery.of(context).padding.top + 10,
            ),

            // CHAT MESSAGES LIST (Riverpod Stream)
            Expanded(
              child: messagesAsync.when(
                loading: () => Center(
                  child: CircularProgressIndicator(color: _cyanAccent),
                ),
                error: (err, stack) => Center(
                  child: Text(
                    "Error: $err",
                    style: TextStyle(color: Colors.red),
                  ),
                ),
                data: (messages) {
                  if (messages.isEmpty) return _buildEmptyView();

                  // Handle Side Effects (Read markers, Sound) in data callback or useEffect (flutter_hooks),
                  // but inside build is tricky.
                  // Ideally, use ref.listen outside of build, but for now we process basic logic here or in provider.
                  // The Provider should hypothetically handle business logic like marking as read.

                  return ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      // Filter expired messages using UI logic (since provider returns all for now)
                      if (msg.expiresAt != null &&
                          msg.expiresAt!.toDate().isBefore(DateTime.now())) {
                        return const SizedBox.shrink(); // Hide expired
                      }

                      final isMe = msg.senderId == _myUserId;
                      final isEphemeral = msg.expiresAt != null;
                      return Align(
                        key: ValueKey(msg.id),
                        alignment: isMe
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            gradient: isMe
                                ? LinearGradient(
                                    colors: [
                                      _cyanAccent.withValues(alpha: 0.2),
                                      _blueAccent.withValues(alpha: 0.2),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            color: isMe ? null : const Color(0xFF1F2937),
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(16),
                              topRight: const Radius.circular(16),
                              bottomLeft: isMe
                                  ? const Radius.circular(16)
                                  : Radius.zero,
                              bottomRight: isMe
                                  ? Radius.zero
                                  : const Radius.circular(16),
                            ),
                            border: Border.all(
                              color: isMe
                                  ? _cyanAccent.withValues(alpha: 0.3)
                                  : Colors.white10,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isMe
                                    ? _cyanAccent.withValues(alpha: 0.05)
                                    : Colors.black.withValues(alpha: 0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: GestureDetector(
                            onLongPress: () => _showMessageOptions(
                              msg,
                              EncryptionService.decrypt(msg.encryptedContent),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // SENDER ALIAS (If group or not me)
                                if (!isMe && widget.channelId == 'global') ...[
                                  Text(
                                    msg.senderAlias ?? "Unknown",
                                    style: GoogleFonts.outfit(
                                      color: _cyanAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                ],

                                SecureMessageBubble(
                                  encryptedContent: msg.encryptedContent,
                                  isMe: isMe,
                                  textStyle: GoogleFonts.inter(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 15,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                // METADATA ROW (Time, Icon, Ephemeral)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    if (isEphemeral) ...[
                                      Icon(
                                        Icons.timer_outlined,
                                        size: 10,
                                        color: _orangeAlert,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                    Text(
                                      DateFormat(
                                        'HH:mm',
                                      ).format(msg.timestamp.toDate()),
                                      style: GoogleFonts.inter(
                                        color: Colors.white38,
                                        fontSize: 10,
                                      ),
                                    ),
                                    if (isMe) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        msg.status == 2
                                            ? Icons.done_all
                                            : Icons.check,
                                        size: 12,
                                        color: msg.status == 2
                                            ? _cyanAccent
                                            : Colors.white38,
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // TYPING INDICATOR (Riverpod Stream)
            typingAsync.when(
              data: (typingUsers) {
                bool isSomeoneElseTyping = false;
                // typingUsers is List<String> from the provider!
                if (typingUsers.isNotEmpty) {
                  isSomeoneElseTyping = true;
                }

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: isSomeoneElseTyping ? 30 : 0,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    children: [
                      Text(
                        "Incoming transmission...",
                        style: GoogleFonts.robotoMono(
                          color: _cyanAccent,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 8,
                        height: 8,
                        child: CircularProgressIndicator(
                          strokeWidth: 1,
                          color: _cyanAccent,
                        ),
                      ),
                    ],
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (err, stack) => const SizedBox.shrink(),
            ),

            _buildInputCapsule(context),
          ],
        ),
      ),
    );
  }

  Widget _buildInputCapsule(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 10,
        bottom: 10 + MediaQuery.of(context).viewPadding.bottom,
      ),
      color: Colors.black.withValues(
        alpha: 0.5,
      ), // Semi-transparent overlay base
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: _cyanAccent.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // TTL Toggle
            IconButton(
              onPressed: _cycleTTL,
              icon: Icon(
                _ttlDuration == null
                    ? Icons.timer_outlined
                    : Icons.timer_off_outlined,
                color: _ttlDuration == null ? Colors.white54 : _orangeAlert,
              ),
              tooltip: "TTL: $_ttlLabel",
            ),

            // Text Input
            Expanded(
              child: TextField(
                controller: _messageController,
                cursorColor: _cyanAccent,
                style: GoogleFonts.inter(color: Colors.white),
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,

                // Secure Keyboard Configuration
                enableSuggestions: false,
                autocorrect: false,
                keyboardType: TextInputType.visiblePassword,

                onTap: _scrollToBottom,
                onChanged: _onTextChanged,
                decoration: InputDecoration(
                  hintText: _ttlDuration == null
                      ? "Escribe un mensaje seguro..."
                      : "Mensaje Efímero ($_ttlLabel)...",
                  hintStyle: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.4),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  isDense: true,
                ),
              ),
            ),

            // Send Button
            Container(
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [_cyanAccent, _blueAccent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: IconButton(
                onPressed: ref.watch(chatControllerProvider).isSending
                    ? null
                    : _sendMessage,
                icon: ref.watch(chatControllerProvider).isSending
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color:
                              _cyanAccent, // Requested color, ensuring visibility might depend on background
                        ),
                      )
                    : const Icon(
                        Icons.send_rounded,
                        color: Colors.black,
                        size: 20,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
