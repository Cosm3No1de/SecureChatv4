import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/biometric_service.dart';
import 'setup_lobby_screen.dart';
import 'dashboard_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  bool _isLoading = false;

  // Web Auth State
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmPinController = TextEditingController();
  String? _errorMessage;
  String? _storedPin;
  bool _isRegistrationMode = false;
  bool _checkingStatus = true;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    // Try auto-auth on mobile
    if (!kIsWeb) {
      _checkMobileAuth();
    } else {
      _checkWebAuthStatus();
    }
  }

  @override
  void dispose() {
    _glowController.dispose();
    _pinController.dispose();
    _confirmPinController.dispose();
    super.dispose();
  }

  // --- Mobile Logic ---
  Future<void> _checkMobileAuth() async {
    setState(() => _isLoading = true);
    final authenticated = await BiometricService.authenticate();
    setState(() => _isLoading = false);

    if (authenticated) {
      _navigateToLobby();
    }
  }

  // --- Web Logic ---
  Future<void> _checkWebAuthStatus() async {
    // Artificial delay for "Security Scan" feeling
    await Future.delayed(const Duration(milliseconds: 800));
    final prefs = await SharedPreferences.getInstance();
    final pin = prefs.getString('cyber_auth_pin');
    if (mounted) {
      setState(() {
        _storedPin = pin;
        _isRegistrationMode = pin == null;
        _checkingStatus = false;
      });
    }
  }

  Future<void> _setNewPin() async {
    final pin = _pinController.text;
    final confirm = _confirmPinController.text;

    if (pin.length < 4) {
      setState(() => _errorMessage = "ERROR: MÍNIMO 4 CARACTERES REQUERIDOS");
      return;
    }

    if (pin != confirm) {
      setState(() => _errorMessage = "ERROR: LOS CÓDIGOS NO COINCIDEN");
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cyber_auth_pin', pin);

    if (mounted) {
      setState(() {
        _storedPin = pin;
        _isRegistrationMode = false;
        _errorMessage = null;
      });
      // Auto-login
      _navigateToLobby();
    }
  }

  Future<void> _verifyPin() async {
    // Dismiss keyboard
    FocusScope.of(context).unfocus();

    if (_isRegistrationMode) {
      await _setNewPin();
      return;
    }

    if (_pinController.text == _storedPin) {
      // Set loading state to show "ACCEDIENDO..."
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        debugPrint("AuthScreen: PIN Verified. Navigating immediately...");
        if (mounted) {
          _navigateToLobby();
        }
      } catch (e, stack) {
        debugPrint("AuthScreen Error: $e");
        debugPrint(stack.toString());
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = "ERROR DE SISTEMA: REINTENTE";
          });
        }
      }
    } else {
      setState(() {
        _errorMessage = "ACCESO DENEGADO: CÓDIGO INVÁLIDO";
        _pinController.clear();
      });
    }
  }

  void _navigateToLobby() {
    // Ensure navigation happens after the current frame to avoid context issues on Web
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const SetupLobbyScreen()),
        );
      } catch (e) {
        debugPrint("AuthScreen Navigation Error: $e");
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    });
  }

  void _promptAdminAccess() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        final aliasCtrl = TextEditingController();
        final passCtrl = TextEditingController();
        bool hasError = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF0D021A),
              shape: RoundedRectangleBorder(
                side: BorderSide(color: const Color(0xFFAA00FF).withOpacity(0.5)),
                borderRadius: BorderRadius.circular(15),
              ),
              title: Text(
                'ACCESO CLASIFICADO',
                style: GoogleFonts.shareTechMono(color: const Color(0xFFAA00FF), fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: aliasCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'ALIAS DE OPERADOR',
                      labelStyle: GoogleFonts.shareTechMono(color: Colors.white54),
                      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: const Color(0xFFC154FF))),
                      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: const Color(0xFFAA00FF))),
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    style: const TextStyle(color: Colors.white, letterSpacing: 3),
                    decoration: InputDecoration(
                      labelText: 'CONTRASEÑA',
                      labelStyle: GoogleFonts.shareTechMono(color: Colors.white54),
                      enabledBorder: const UnderlineInputBorder(borderSide: BorderSide(color: const Color(0xFFC154FF))),
                      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: const Color(0xFFAA00FF))),
                    ),
                  ),
                  if (hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 15),
                      child: Text(
                        'CREDENCIALES INVÁLIDAS',
                        style: GoogleFonts.shareTechMono(color: Colors.redAccent, fontWeight: FontWeight.bold),
                      ),
                    )
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text('CANCELAR', style: GoogleFonts.shareTechMono(color: Colors.white54)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFAA00FF),
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () {
                    // AQUÍ ESTÁN TU ALIAS Y TU CONTRASEÑA
                    // Eres libre de cambiarlos a los que tú quieras.
                    if (aliasCtrl.text.trim() == 'cosm3' && passCtrl.text.trim() == '34717') {
                      Navigator.pop(dialogContext); // Cierra el modal de login
                      
                      // NAVEGA AL DASHBOARD DE SEGURIDAD
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const DashboardScreen()),
                      );
                    } else {
                      setDialogState(() => hasError = true);
                    }
                  },
                  child: Text('VERIFICAR', style: GoogleFonts.shareTechMono(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF05070A), // Brand Dark Color
      body: Stack(
        children: [
          // Background Matrix/Cyber effect
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  const Color(0xFF001F1F), // Deep Cyan/Dark
                  const Color(0xFF05070A), // Brand Dark
                ],
                center: Alignment.center,
                radius: 1.2,
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo con Acceso Oculto al Dashboard
                  GestureDetector(
                    onDoubleTap: _promptAdminAccess,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 40),
                      child: Image.asset(
                        'assets/logo.png',
                        height: 120, // Height 120 as requested
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.security,
                            size: 100,
                            color: const Color(0xFFAA00FF),
                          );
                        },
                      ),
                    ),
                  ),

                  AnimatedBuilder(
                    animation: _glowController,
                    builder: (context, child) {
                      return Text(
                        "ACCESO SEGURO REQUERIDO",
                        style: GoogleFonts.shareTechMono(
                          color: const Color(0xFFAA00FF),
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2.0,
                          shadows: [
                            Shadow(
                              color: const Color(0xFFAA00FF),
                              blurRadius: 5 + (15 * _glowController.value),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 50),

                  if (kIsWeb) _buildWebLogin() else _buildMobileAuth(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileAuth() {
    return Column(
      children: [
        if (_isLoading)
          const CircularProgressIndicator(color: const Color(0xFFAA00FF)),
        if (!_isLoading)
          ElevatedButton.icon(
            onPressed: _checkMobileAuth,
            icon: const Icon(Icons.fingerprint, color: Colors.black),
            label: const Text(
              "AUTENTICAR",
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAA00FF),
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWebLogin() {
    // Show loading indicator if checking status OR processing login
    if (_checkingStatus || _isLoading) {
      return Column(
        children: [
          const CircularProgressIndicator(color: const Color(0xFFAA00FF)),
          const SizedBox(height: 20),
          Text(
            _isLoading
                ? "ACCEDIENDO A LA RED..."
                : "INICIALIZANDO PROTOCOLOS...",
            style: const TextStyle(
              color: const Color(0xFFAA00FF),
              fontFamily: 'Courier',
            ),
          ),
        ],
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(15),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            border: Border.all(color: const Color(0xFFAA00FF).withOpacity(0.3), width: 1.5),
            borderRadius: BorderRadius.circular(15),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFAA00FF).withOpacity(0.1),
                blurRadius: 20,
                spreadRadius: -5,
              )
            ],
          ),
          child: Column(
        children: [
          Text(
            _isRegistrationMode ? "CREAR CLAVE DE ACCESO" : "INGRESAR CLAVE",
            style: const TextStyle(
              color: const Color(0xFFAA00FF),
              fontFamily: 'Courier',
              letterSpacing: 2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),

          TextField(
            controller: _pinController,
            obscureText: true,
            style: const TextStyle(color: Colors.white, letterSpacing: 5),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.grey[900],
              hintText: _isRegistrationMode ? "NUEVO PIN" : "PIN",
              hintStyle: const TextStyle(
                color: Colors.white24,
                letterSpacing: 1,
              ),
              border: const OutlineInputBorder(
                borderSide: BorderSide(color: const Color(0xFFAA00FF)),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(
                  color: const Color(0xFFAA00FF).withValues(alpha: 0.5),
                ),
              ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: const Color(0xFFAA00FF), width: 2),
              ),
            ),
            onSubmitted: (_) => _verifyPin(),
          ),

          if (_isRegistrationMode) ...[
            const SizedBox(height: 15),
            TextField(
              controller: _confirmPinController,
              obscureText: true,
              style: const TextStyle(color: Colors.white, letterSpacing: 5),
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[900],
                hintText: "CONFIRMAR",
                hintStyle: const TextStyle(
                  color: Colors.white24,
                  letterSpacing: 1,
                ),
                border: const OutlineInputBorder(
                  borderSide: BorderSide(color: const Color(0xFFAA00FF)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(
                    color: const Color(0xFFAA00FF).withValues(alpha: 0.5),
                  ),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: const Color(0xFFAA00FF), width: 2),
                ),
              ),
              onSubmitted: (_) => _verifyPin(),
            ),
          ],

          if (_errorMessage != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.redAccent,
                fontSize: 12,
                fontFamily: 'Courier',
                fontWeight: FontWeight.bold,
              ),
            ),
          ],

          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _verifyPin,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFAA00FF),
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(5),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
            ),
            child: Text(
              _isRegistrationMode
                  ? "INICIALIZAR SISTEMA"
                  : "DESBLOQUEAR TERMINAL",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),

          if (!_isRegistrationMode) ...[
            const SizedBox(height: 15),
            TextButton(
              onPressed: _resetPin,
              child: const Text(
                "¿OLVIDÓ SU CLAVE DE ACCESO?",
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                  fontFamily: 'Courier',
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ],
      ),
    )));
  }

  Future<void> _resetPin() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Colors.redAccent),
        ),
        title: const Text(
          "ANULACIÓN DEL SISTEMA",
          style: TextStyle(
            color: Colors.redAccent,
            fontFamily: 'Courier',
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          "ADVERTENCIA: Esto restablecerá su configuración de seguridad local. Necesitará crear una nueva clave de acceso.\n\n¿Proceder?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              "CANCELAR",
              style: TextStyle(color: Colors.white),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              "RESTABLECER SISTEMA",
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('cyber_auth_pin');

      if (mounted) {
        setState(() {
          _storedPin = null;
          _isRegistrationMode = true;
          _pinController.clear();
          _confirmPinController.clear();
          _errorMessage =
              "RESET DEL SISTEMA COMPLETADO. RE-INICIALICE POR FAVOR.";
        });
      }
    }
  }
}
