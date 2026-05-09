import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import 'dart:ui' as ui;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/auth_service.dart';
import '../services/logger_service.dart';
import '../services/invitation_service.dart';
import 'secure_chat_screen.dart';
import '../services/sound_haptic_service.dart';
import '../utils/cyber_transition.dart';

class SetupLobbyScreen extends StatefulWidget {
  const SetupLobbyScreen({super.key});

  @override
  State<SetupLobbyScreen> createState() => _SetupLobbyScreenState();
}

class _SetupLobbyScreenState extends State<SetupLobbyScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _nicknameController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _aliasController = TextEditingController();

  bool _isLoading = true;
  bool _hasNickname = false;
  String? _myNickname;
  String? _myUserId;
  bool _isHovering = false;

  // History State
  List<String> _recentCodes = [];

  // Creation State
  String? _generatedCode;
  String? _generatedChannelId;

  // Design System Colors (Ghost Protocol Synthwave V4)
  final Color _bgTop = const Color(0xFF030008); // Dark Amethyst
  final Color _bgCenter = const Color(0xFF0D021A); // Deep Synth Violet
  final Color _bgBottom = const Color(0xFF080112); // Abyss Purple
  final Color _cyanAccent = const Color(0xFFAA00FF); // Neon Purple
  final Color _blueAccent = const Color(0xFF00E5FF); // Electric Cyan

  @override
  void initState() {
    super.initState();
    _performStartupChecks();
    _loadRecentCodes();
    // Rebuild when code changes to update button state
    _codeController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _codeController.dispose();
    _aliasController.dispose();
    super.dispose();
  }

  Future<void> _performStartupChecks() async {
    // Authentication is now handled by AuthScreen before reaching this screen.
    // Redundant checks removed to prevent Web crashes (BiometricService returns false on Web).

    _myUserId = await AuthService.getUserId();
    _myNickname = await AuthService.getNickname();

    if (mounted) {
      setState(() {
        _hasNickname = _myNickname != null && _myNickname!.isNotEmpty;
        _isLoading = false;
      });

      if (kIsWeb) {
        final codeFromUrl = Uri.base.queryParameters['code'];
        if (codeFromUrl != null && codeFromUrl.isNotEmpty) {
          setState(() {
            _codeController.text = codeFromUrl;
            // Optional: Auto-join could be triggered here
          });
        }
      }

      // Load saved alias
      final prefs = await SharedPreferences.getInstance();
      final savedAlias = prefs.getString('user_alias');
      if (savedAlias != null) {
        _aliasController.text = savedAlias;
      } else if (_myNickname != null) {
        _aliasController.text = _myNickname!;
      }
    }
  }

  Future<void> _loadRecentCodes() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _recentCodes = prefs.getStringList('recent_codes') ?? [];
      });
    }
  }

  Future<void> _saveRecentCode(String code) async {
    if (code.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    List<String> history = prefs.getStringList('recent_codes') ?? [];

    // Remove if exists to move to top, ensuring uniqueness
    history.remove(code);
    history.insert(0, code);

    // Keep max 3
    if (history.length > 3) history = history.sublist(0, 3);

    await prefs.setStringList('recent_codes', history);
    if (mounted) {
      setState(() => _recentCodes = history);
    }
  }

  Future<void> _clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('recent_codes');
    if (mounted) {
      setState(() => _recentCodes = []);
    }
  }

  Future<void> _launchLinktree() async {
    final Uri url = Uri.parse('https://linktr.ee/cosmenoide');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not launch $url')));
      }
    }
  }

  Future<void> _saveNickname() async {
    final nick = _nicknameController.text.trim();
    if (nick.isNotEmpty) {
      await AuthService.setNickname(nick);
      await LoggerService.updatePresence(nick); // <- PRESENCE TRACK
      setState(() {
        _myNickname = nick;
        _hasNickname = true;
      });
    }
  }

  Future<void> _saveAlias() async {
    final alias = _aliasController.text.trim();
    if (alias.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_alias', alias);
      await LoggerService.updatePresence(alias); // <- PRESENCE TRACK
    }
  }

  Future<void> _createChannel() async {
    if (_myUserId == null || _myNickname == null) return;
    await _saveAlias();

    setState(() => _isLoading = true);

    try {
      final result = await InvitationService.createSecureChannel(
        hostId: _myUserId!,
        hostNickname: _aliasController.text.isNotEmpty
            ? _aliasController.text
            : _myNickname!,
      );

      final code = result['code'];
      if (code != null) _saveRecentCode(code);

      setState(() {
        _generatedCode = result['code'];
        _generatedChannelId = result['channelId'];
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  void _shareCode() {
    if (_generatedCode == null) return;
    final String link =
        "https://shieldchat-9434d.web.app/?code=$_generatedCode";

    if (kIsWeb) {
      Clipboard.setData(ClipboardData(text: link));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "📋 Enlace copiado al portapapeles",
            style: GoogleFonts.inter(color: Colors.black),
          ),
          backgroundColor: _cyanAccent,
        ),
      );
    } else {
      // ignore: deprecated_member_use
      Share.share(link);
    }
  }

  Future<void> _pasteCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final clipText = data?.text?.trim();

    if (clipText != null && clipText.isNotEmpty) {
      setState(() {
        _codeController.text = clipText;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Código pegado",
              style: GoogleFonts.inter(color: Colors.black),
            ),
            backgroundColor: _cyanAccent,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    }
  }

  Future<void> _scanQrCode() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text("Escanear Código", style: GoogleFonts.outfit()),
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: MobileScanner(
            onDetect: (capture) {
              final List<Barcode> barcodes = capture.barcodes;
              if (barcodes.isNotEmpty) {
                final String? code = barcodes.first.rawValue;
                if (code != null) {
                  Navigator.pop(context, code);
                }
              }
            },
          ),
        ),
      ),
    );

    if (result != null && result is String) {
      if (mounted) {
        setState(() {
          _codeController.text = result;
        });
        _joinChannel();
      }
    }
  }

  void _enterChatAsHost() {
    if (_generatedChannelId != null) {
      Navigator.of(context).push(
        createCyberRoute(
          SecureChatScreen(
            channelId: _generatedChannelId!,
            senderAlias: _aliasController.text.isNotEmpty
                ? _aliasController.text
                : "Host",
          ),
        ),
      );
    }
  }

  Future<void> _joinChannel() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.isEmpty || _myUserId == null || _myNickname == null) return;

    setState(() => _isLoading = true);

    try {
      final channelId = await InvitationService.joinChannel(
        code: code,
        guestId: _myUserId!,
        guestNickname: _myNickname!,
      );

      setState(() => _isLoading = false);

      if (channelId != null) {
        await _saveRecentCode(code);
        await _saveAlias();
        if (mounted) {
          Navigator.of(context).push(
            createCyberRoute(
              SecureChatScreen(
                channelId: channelId,
                senderAlias: _aliasController.text.isNotEmpty
                    ? _aliasController.text
                    : _myNickname ?? "Guest",
              ),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Canal no encontrado o ya ocupado.")),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  void _reconnectTo(String code) {
    setState(() {
      _codeController.text = code;
    });
    _joinChannel();
  }

  void _showChangelogDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: _cyanAccent.withValues(alpha: 0.3)),
          ),
          title: Row(
            children: [
              Icon(Icons.system_update_alt, color: _cyanAccent),
              const SizedBox(width: 10),
              Text(
                "VERSIÓN 5.0",
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "CRONOLOGÍA DE MEJORAS CLASIFICADAS:",
                  style: GoogleFonts.shareTechMono(color: _cyanAccent, fontSize: 12),
                ),
                const SizedBox(height: 15),
                _buildChangelogItem("🛡️ Criptografía ECDH X25519", "Apretón de manos matemático integrado. Ninguna llave es guardada en los servidores."),
                _buildChangelogItem("🌐 Centro de Mandos Web", "Dashboard multi-pestañas: Monitorea Hackers, Salas y Agentes online en tiempo real."),
                _buildChangelogItem("🧹 Wiper de Portapapeles", "La app destruye el contenido de tu portapapeles en segundo plano para evitar robo al cambiar de app."),
                _buildChangelogItem("🚀 Arranque Ultrarrápido", "Se eliminó la calculadora decorativa optimizando el peso de descarga del APK."),
                _buildChangelogItem("🔐 Autenticación Elite", "Control de acceso mejorado para modo Administrador."),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("ENTENDIDO", style: GoogleFonts.inter(color: Colors.white54, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildChangelogItem(String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 2),
          Text(desc, style: GoogleFonts.inter(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: true, // Handle keyboard
      // SYSTEM STATUS BAR
      bottomNavigationBar: Container(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewPadding.bottom + 4,
          top: 4,
        ),
        color: Colors.black.withValues(alpha: 0.85),
        height: 30.0 + MediaQuery.of(context).viewPadding.bottom,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment
              .start, // Align to top of bar (ignoring safe area bottom for content)
          children: [
            // Online Indicator
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Colors.greenAccent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              "ONLINE",
              style: GoogleFonts.robotoMono(
                color: Colors.white54,
                fontSize: 10,
              ),
            ),

            const SizedBox(width: 20),

            // Security Shield
            const Icon(Icons.security, size: 10, color: Colors.white54),
            const SizedBox(width: 6),
            Text(
              "AES-256",
              style: GoogleFonts.robotoMono(
                color: Colors.white54,
                fontSize: 10,
              ),
            ),

            const SizedBox(width: 20),

            // Version (Clickable for Changelog)
            GestureDetector(
              onTap: _showChangelogDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _cyanAccent.withValues(alpha: 0.1),
                  border: Border.all(color: _cyanAccent.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  "v5.0 BUILD",
                  style: GoogleFonts.robotoMono(
                    color: _cyanAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          Container(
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
            child: SafeArea(
              bottom: false, // Let status bar handle bottom padding
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 20,
                    ),
                    child: _isLoading
                        ? Center(
                            child: CircularProgressIndicator(
                              color: _cyanAccent,
                            ),
                          )
                        : (_hasNickname
                              ? _buildMainInterface()
                              : _buildNicknameInput()),
                  ),
                ),
              ),
            ),
          ),
          if (kIsWeb)
            Positioned(
              top: 20,
              right: 20,
              child: ElevatedButton.icon(
                onPressed: () {
                  launchUrl(
                    Uri.parse(
                      'https://www.mediafire.com/file/td5cjyj8iovtimb/Cosm3SecureCh4t.apk/file',
                    ),
                    mode: LaunchMode.externalApplication,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _cyanAccent.withValues(alpha: 0.1),
                  shape: const StadiumBorder(),
                  side: BorderSide(color: _cyanAccent),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                icon: Icon(Icons.android, size: 18, color: _cyanAccent),
                label: Text(
                  "APK",
                  style: GoogleFonts.inter(
                    color: _cyanAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStealthLogo({double size = 100}) {
    // Default request: Normal 90, Hover 100. Ratio ~ 0.9.
    final double hoverSize = size;
    final double normalSize = size * 0.9;
    final double currentSize = _isHovering ? hoverSize : normalSize;

    return Hero(
      tag: 'appLogo',
      child: GestureDetector(
        onTap: _launchLinktree,
        child: MouseRegion(
          onEnter: (_) => setState(() => _isHovering = true),
          onExit: (_) => setState(() => _isHovering = false),
          cursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            width: currentSize,
            height: currentSize,
            decoration: BoxDecoration(
              color: Colors.black, // Force black background
              shape: BoxShape.circle,
              border: Border.all(
                color: _cyanAccent.withValues(alpha: _isHovering ? 1.0 : 0.5),
                width: 2,
              ),
              boxShadow: [
                // Inner Core
                BoxShadow(
                  color: _cyanAccent.withValues(alpha: 0.6),
                  blurRadius: _isHovering ? 30 : 20,
                  spreadRadius: _isHovering ? 2 : -2,
                ),
                // Outer Glow (Explosion)
                BoxShadow(
                  color: const Color(
                    0xFF00E5FF,
                  ).withValues(alpha: _isHovering ? 0.5 : 0.2),
                  blurRadius: _isHovering ? 50 : 20,
                  spreadRadius: _isHovering ? 5 : 0,
                ),
              ],
            ),
            child: ClipOval(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Layer 1: The Image
                  Image.asset('assets/icon.png', fit: BoxFit.cover),

                  // Layer 2: Cyber-Vignette (Hides ugly edges)
                  Container(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.8),
                          Colors.black,
                        ],
                        stops: const [0.6, 0.85, 1.0],
                      ),
                    ),
                  ),

                  // Layer 3: Shine Reflection (Glass effect)
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.1),
                          Colors.transparent,
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.4, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // GLASSMORPHISM COMPONENTS
  Widget _glassContainer({required Widget child, EdgeInsetsGeometry? padding}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding:
              padding ?? const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _cyanAccent.withValues(alpha: 0.2), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _cyanAccent.withValues(alpha: 0.05),
                blurRadius: 20,
                spreadRadius: 2,
              )
            ]
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _glassButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool isPrimary = true,
  }) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: isPrimary
            ? LinearGradient(colors: [_cyanAccent, _blueAccent])
            : null,
        color: isPrimary ? null : Colors.black.withValues(alpha: 0.3),
        border: isPrimary
            ? null
            : Border.all(color: _cyanAccent.withValues(alpha: 0.5)),
        boxShadow: isPrimary
            ? [
                BoxShadow(
                  color: _cyanAccent.withValues(alpha: 0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            SoundHapticService.playClick();
            onPressed();
          },
          borderRadius: BorderRadius.circular(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isPrimary ? Colors.black : Colors.white,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isPrimary ? Colors.black : Colors.white,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNicknameInput() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: _buildStealthLogo(size: 110)),
        const SizedBox(height: 50),
        Text(
          "IDENTIFICACIÓN",
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 2.0,
            shadows: [
              Shadow(color: _cyanAccent.withValues(alpha: 0.5), blurRadius: 10),
            ],
          ),
        ),
        const SizedBox(height: 30),
        _glassContainer(
          child: TextField(
            controller: _nicknameController,
            style: GoogleFonts.inter(color: Colors.white, fontSize: 18),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: "ALIAS SECRETO",
              hintStyle: GoogleFonts.inter(
                color: Colors.white.withValues(alpha: 0.3),
                letterSpacing: 1.5,
              ),
              border: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(height: 30),
        _glassButton(
          icon: Icons.fingerprint,
          label: "ACCEDER AL SISTEMA",
          onPressed: _saveNickname,
        ),
      ],
    );
  }

  Widget _buildMainInterface() {
    if (_generatedCode != null) {
      return _buildChannelCreatedView();
    }

    final bool isCodeValid = _codeController.text.trim().isNotEmpty;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(child: _buildStealthLogo(size: 100)),
        const SizedBox(height: 30),
        Text(
          "COSM3 SECURE CHAT",
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 2.0,
            shadows: [
              Shadow(color: _cyanAccent.withValues(alpha: 0.5), blurRadius: 15),
            ],
          ),
        ),
        Text(
          "CHAT SEGURO Y ANÓNIMO",
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 12,
            color: _cyanAccent,
            letterSpacing: 4.0,
          ),
        ),
        const SizedBox(height: 50),

        // Action 1: Create
        _glassButton(
          icon: Icons.add_link,
          label: "CREAR NUEVA SALA",
          onPressed: _createChannel,
        ),

        const SizedBox(height: 30),
        Center(
          child: Text(
            "¿TIENES UNA INVITACIÓN?",
            style: GoogleFonts.robotoMono(
              color: Colors.white.withValues(alpha: 0.3),
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Action 2: Join
        // Alias Input
        _glassContainer(
          child: Row(
            children: [
              Icon(Icons.person_outline, color: _cyanAccent),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _aliasController,
                  style: GoogleFonts.outfit(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    hintText: "Tu Alias (ej: Neo, 007)...",
                    hintStyle: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        _glassContainer(
          child: TextField(
            controller: _codeController,
            style: GoogleFonts.robotoMono(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
              letterSpacing: 2.0,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: "Pega el código aquí...",
              hintStyle: GoogleFonts.robotoMono(
                color: Colors.white.withValues(alpha: 0.2),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!kIsWeb)
                    IconButton(
                      icon: Icon(Icons.qr_code_scanner, color: _cyanAccent),
                      onPressed: _scanQrCode,
                      tooltip: "Escanear QR",
                    ),
                  IconButton(
                    icon: const Icon(
                      Icons.paste_rounded,
                      color: Colors.white54,
                    ),
                    onPressed: _pasteCode,
                    tooltip: "Pegar código",
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _glassButton(
          icon: isCodeValid ? Icons.login : Icons.login_outlined,
          label: "ENTRAR AL CHAT",
          onPressed: () {
            SoundHapticService.playClick();
            _joinChannel();
          },
          isPrimary: isCodeValid,
        ),

        // History Section
        _buildRecentHistory(),

        // Footer Copy
        const SizedBox(height: 30),
        Text(
          "Tus mensajes se borran al cerrar. 100% Privado.",
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            color: Colors.white.withValues(alpha: 0.3),
            fontSize: 10,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 30), // Padding for status bar overlap if needed
      ],
    );
  }

  Widget _buildRecentHistory() {
    if (_recentCodes.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        const SizedBox(height: 40),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              "RECONEXIÓN RÁPIDA",
              style: GoogleFonts.robotoMono(
                color: _cyanAccent.withValues(alpha: 0.7),
                fontSize: 10,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(width: 10),
            InkWell(
              onTap: _clearHistory,
              child: Icon(
                Icons.delete_outline,
                size: 14,
                color: Colors.white.withValues(alpha: 0.3),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: _recentCodes.map((code) {
            return GestureDetector(
              onTap: () => _reconnectTo(code),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  border: Border.all(color: _cyanAccent.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.history, size: 12, color: Colors.white70),
                    const SizedBox(width: 8),
                    Text(
                      code,
                      style: GoogleFonts.robotoMono(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildChannelCreatedView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.check_circle_outline, size: 50, color: _cyanAccent),
        const SizedBox(height: 10),
        Text(
          "SALA ASEGURADA",
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            color: _cyanAccent,
            fontSize: 20,
            fontWeight: FontWeight.bold,
            letterSpacing: 2.0,
            shadows: [Shadow(color: _cyanAccent.withValues(alpha: 0.5), blurRadius: 20)],
          ),
        ),
        const SizedBox(height: 30),

        // THE TICKET
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: _cyanAccent.withValues(alpha: 0.5), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _cyanAccent.withValues(alpha: 0.1),
                blurRadius: 30,
                spreadRadius: 2,
              )
            ]
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _cyanAccent.withValues(alpha: 0.2),
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(13), topRight: Radius.circular(13)),
                ),
                child: Text(
                  "TARJETA DE ACCESO CLASIFICADO",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.shareTechMono(color: _cyanAccent, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                ),
              ),
              const SizedBox(height: 20),
              
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.all(10),
                child: QrImageView(
                  data: _generatedChannelId ?? _generatedCode ?? "ERROR",
                  version: QrVersions.auto,
                  size: 140.0,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              
              Text("CÓDIGO ÚNICO", style: GoogleFonts.inter(color: Colors.white54, fontSize: 10, letterSpacing: 2.0)),
              const SizedBox(height: 5),
              SelectableText(
                _generatedCode ?? "---",
                style: GoogleFonts.robotoMono(
                  color: Colors.white,
                  fontSize: 44,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 6.0,
                  shadows: [Shadow(color: _cyanAccent.withValues(alpha: 0.8), blurRadius: 10)],
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: ElevatedButton.icon(
                  onPressed: _shareCode,
                  icon: const Icon(Icons.copy, color: Colors.black),
                  label: Text("COPIAR ENLACE", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _cyanAccent,
                    minimumSize: const Size(double.infinity, 55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
        
        const SizedBox(height: 30),
        _glassButton(
          icon: Icons.meeting_room,
          label: "ENTRAR A LA SALA DE ESPERA",
          onPressed: _enterChatAsHost,
          isPrimary: true,
        ),
      ],
    );
  }
}
