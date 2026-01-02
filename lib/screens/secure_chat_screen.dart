import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
// import 'dart:ui' as ui;
// import 'dart:io';
// import 'package:path_provider/path_provider.dart';
import 'decoy_screen.dart';
import 'package:intl/intl.dart';
// import 'package:share_plus/share_plus.dart';

import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/encryption_service.dart';
import '../models/message_model.dart';
import '../services/notification_service.dart';
import '../services/sound_haptic_service.dart';
import '../widgets/decryption_text_animator.dart';
import '../services/history_service.dart';

class SecureChatScreen extends StatefulWidget {
  final String channelId;
  final String senderAlias;
  const SecureChatScreen({
    super.key,
    required this.channelId,
    this.senderAlias = "Anónimo",
  });

  @override
  State<SecureChatScreen> createState() => _SecureChatScreenState();
}

class _SecureChatScreenState extends State<SecureChatScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String? _myUserId;
  bool _isLoading = true;
  Timer? _typingDebounce;
  bool _showScrollFab = false;

  // TTL (Time To Live) State
  Duration? _ttlDuration;
  String _ttlLabel = "OFF";

  // Design System Colors
  final Color _bgTop = Colors.black;
  final Color _bgCenter = const Color(0xFF05101A);
  final Color _bgBottom = const Color(0xFF00151C);
  final Color _cyanAccent = Colors.cyanAccent;
  final Color _blueAccent = Colors.blueAccent;
  final Color _orangeAlert = const Color(0xFFFF3D00);

  // App Lifecycle State for Notifications
  AppLifecycleState _appState = AppLifecycleState.resumed;

  // New Message Detection State
  String? _lastKnownMessageId;

  @override
  void initState() {
    super.initState();
    _initUser();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addObserver(this);
    NotificationService().init();
    HistoryService.saveChannel(widget.channelId);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appState = state;
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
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

  Future<void> _initUser() async {
    final uid = await AuthService.getUserId();
    if (mounted) {
      setState(() {
        _myUserId = uid;
        _isLoading = false;
      });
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

  void _onTextChanged(String value) {
    if (_myUserId == null) return;
    _typingDebounce?.cancel();
    _firestoreService.setTypingStatus(widget.channelId, _myUserId!, true);
    _typingDebounce = Timer(const Duration(seconds: 2), () {
      _firestoreService.setTypingStatus(widget.channelId, _myUserId!, false);
    });
  }

  bool _isSending = false; // Anti-duplicate flag

  void _sendMessage() async {
    // 1. Bloqueo Estricto (Prevención de Rebote)
    if (_isSending) return;

    final String rawText = _messageController.text.trim();
    if (rawText.isEmpty || _myUserId == null) return;

    // 2. Bloqueo de UI y Limpieza Inmediata
    // Esto evita que el usuario vea el texto y crea que no se envió si pulsa de nuevo.
    setState(() {
      _isSending = true;
      _messageController.clear();
    });

    try {
      // 3. Cifrado (Sobre la variable capturada rawText)
      final encryptedContent = EncryptionService.encrypt(rawText);

      final DateTime? expires = _ttlDuration != null
          ? DateTime.now().add(_ttlDuration!)
          : null;

      // 4. Envío a Red
      await _firestoreService.sendMessage(
        channelId: widget.channelId,
        encryptedContent: encryptedContent,
        senderId: _myUserId!,
        expiresAt: expires,
        senderAlias: widget.senderAlias,
      );

      // Reset features
      _typingDebounce?.cancel();
      _firestoreService.setTypingStatus(widget.channelId, _myUserId!, false);

      _scrollToBottom();
      SoundHapticService.playSent();
    } catch (e) {
      debugPrint("Error sending message: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error al enviar: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // 5. Desbloqueo garantizado
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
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
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: _cyanAccent)),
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
                          color: isCurrent ? _cyanAccent : Colors.cyan,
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
              Text(
                "Toca para copiar Código",
                style: GoogleFonts.inter(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 10,
                ),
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

            // CHAT LIST
            Expanded(
              child: StreamBuilder<List<MessageModel>>(
                stream: _firestoreService.getMessages(widget.channelId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        "Connection Error",
                        style: GoogleFonts.inter(color: Colors.red),
                      ),
                    );
                  }
                  if (!snapshot.hasData) {
                    return Center(
                      child: CircularProgressIndicator(color: _cyanAccent),
                    );
                  }

                  // 3. Mark unread messages as READ
                  if (snapshot.hasData && _myUserId != null) {
                    // Optimized: Only trigger if we see unread messages not from us
                    // We do this inside the builder which is called on stream updates
                    // Debouncing might be better but for now direct call is ok for MVP
                    final hasUnread = snapshot.data!.any(
                      (m) => m.senderId != _myUserId && m.status < 2,
                    );
                    if (hasUnread) {
                      _firestoreService.markMessagesAsRead(
                        widget.channelId,
                        _myUserId!,
                      );
                    }

                    // 4. Notification Trigger (If backgrounded)
                    // We check if there are unread messages and app is NOT resumed (paused/inactive)
                    if (hasUnread && _appState != AppLifecycleState.resumed) {
                      NotificationService().showNotification(
                        "Cosm3 Secure",
                        "Nuevo mensaje cifrado recibido.",
                      );
                    }
                  }

                  final now = DateTime.now();
                  final messages = snapshot.data!.where((msg) {
                    if (msg.expiresAt == null) return true;
                    return msg.expiresAt!.toDate().isAfter(now);
                  }).toList();

                  // 5. Sound Detection (Strict ID-based De-duplication)
                  if (snapshot.hasData) {
                    final allMsgs = snapshot.data!;
                    if (allMsgs.isNotEmpty) {
                      final newest = allMsgs.first;

                      // Identify if this is a NEW message or just an update (read receipt)
                      if (_lastKnownMessageId != null &&
                          newest.id != _lastKnownMessageId) {
                        if (newest.senderId != _myUserId) {
                          SoundHapticService.playReceived();
                        }
                      }

                      // Initialize or Update the tracker
                      // We don't play sound on FIRST load (when _lastKnownMessageId is null)
                      // to avoid noise blast on open.
                      _lastKnownMessageId = newest.id;
                    }
                  }

                  if (messages.isEmpty) {
                    return _buildEmptyView();
                  }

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
                      final isMe = msg.senderId == _myUserId;
                      final isEphemeral = msg.expiresAt != null;

                      String decryptedText;
                      bool isError = false;
                      try {
                        decryptedText = EncryptionService.decrypt(
                          msg.encryptedContent,
                        );
                      } catch (e) {
                        decryptedText = "🔒 Encrypted Content";
                        isError = true;
                      }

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
                            border: Border.all(
                              color: isEphemeral
                                  ? _orangeAlert.withValues(alpha: 0.6)
                                  : (isMe
                                        ? _cyanAccent.withValues(alpha: 0.3)
                                        : Colors.white.withValues(alpha: 0.1)),
                            ),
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
                            boxShadow: isEphemeral
                                ? [
                                    BoxShadow(
                                      color: _orangeAlert.withValues(
                                        alpha: 0.2,
                                      ),
                                      blurRadius: 10,
                                    ),
                                  ]
                                : [],
                          ),
                          child: GestureDetector(
                            onLongPress: () =>
                                _showMessageOptions(msg, decryptedText),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (!isMe && msg.senderAlias != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      msg.senderAlias!,
                                      style: GoogleFonts.inter(
                                        color: Colors.white.withValues(
                                          alpha: 0.5,
                                        ),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                isMe
                                    ? Text(
                                        decryptedText,
                                        style: GoogleFonts.inter(
                                          color: Colors.white,
                                          fontSize: 15,
                                          height: 1.4,
                                        ),
                                      )
                                    : DecryptionTextAnimator(
                                        text: decryptedText,
                                        style: GoogleFonts.inter(
                                          color: isError
                                              ? Colors.redAccent
                                              : Colors.white70,
                                          fontSize: 15,
                                          height: 1.4,
                                        ),
                                      ),
                                if (isEphemeral) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.local_fire_department,
                                        size: 12,
                                        color: _orangeAlert,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        "Self-destruct",
                                        style: GoogleFonts.inter(
                                          color: _orangeAlert,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],

                                // Metadata Row (Time + Ticks)
                                const SizedBox(height: 5),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        DateFormat(
                                          'HH:mm',
                                        ).format(msg.timestamp.toDate()),
                                        style: GoogleFonts.inter(
                                          color: Colors.white54,
                                          fontSize: 10,
                                        ),
                                      ),
                                      if (isMe) ...[
                                        const SizedBox(width: 5),
                                        Icon(
                                          msg.status == 2
                                              ? Icons.done_all
                                              : (msg.status == 1
                                                    ? Icons.check
                                                    : Icons.access_time),
                                          size: 14,
                                          color: msg.status == 2
                                              ? _cyanAccent
                                              : Colors.white54,
                                        ),
                                      ],
                                    ],
                                  ),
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

            // TYPING INDICATOR
            StreamBuilder<DocumentSnapshot>(
              stream: _firestoreService.getChannelStream(widget.channelId),
              builder: (context, snapshot) {
                if (!snapshot.hasData || !snapshot.data!.exists) {
                  return const SizedBox.shrink();
                }
                final data = snapshot.data!.data() as Map<String, dynamic>?;
                if (data == null || !data.containsKey('typingUsers')) {
                  return const SizedBox.shrink();
                }

                bool isSomeoneElseTyping = false;
                (data['typingUsers'] as Map<String, dynamic>).forEach((
                  uid,
                  isTyping,
                ) {
                  if (uid != _myUserId && isTyping == true) {
                    isSomeoneElseTyping = true;
                  }
                });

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
            ),

            // INPUT CAPSULE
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
                onPressed: _isSending ? null : _sendMessage,
                icon: _isSending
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
