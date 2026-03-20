import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:google_fonts/google_fonts.dart';
import '../services/encryption_service.dart';
import 'dart:ui' as ui;

class SecureMessageBubble extends StatefulWidget {
  final String encryptedContent;
  final bool isMe;
  final TextStyle textStyle;

  const SecureMessageBubble({
    super.key,
    required this.encryptedContent,
    required this.isMe,
    required this.textStyle,
  });

  @override
  State<SecureMessageBubble> createState() => _SecureMessageBubbleState();
}

class _SecureMessageBubbleState extends State<SecureMessageBubble> {
  String? _decryptedText;
  bool _isDecrypting = true;
  String _glitchText = "";
  Timer? _glitchTimer;
  final _random = Random();
  final String _chars = r"@#$%^&*<>?{}[]|ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";

  @override
  void initState() {
    super.initState();
    _startGlitch();
    _decrypt();
  }

  @override
  void didUpdateWidget(covariant SecureMessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.encryptedContent != widget.encryptedContent) {
      _startGlitch();
      _decrypt();
    }
  }

  void _startGlitch() {
    _isDecrypting = true;
    _glitchTimer?.cancel();
    _glitchTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (mounted) {
        setState(() {
          _glitchText = String.fromCharCodes(Iterable.generate(
            15,
            (_) => _chars.codeUnitAt(_random.nextInt(_chars.length)),
          ));
        });
      }
    });
  }

  Future<void> _decrypt() async {
    if (!mounted) return;
    
    // Simulate complex decryption time for the visual effect if it's too fast
    await Future.delayed(const Duration(milliseconds: 800));

    String text;
    if (widget.encryptedContent.length < 50) {
      text = EncryptionService.decrypt(widget.encryptedContent);
    } else {
      text = await EncryptionService.decryptOptimized(widget.encryptedContent);
    }
    
    if (mounted) {
      _glitchTimer?.cancel();
      setState(() {
        _decryptedText = text;
        _isDecrypting = false;
      });
    }
  }

  @override
  void dispose() {
    _glitchTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(16),
        topRight: const Radius.circular(16),
        bottomLeft: Radius.circular(widget.isMe ? 16 : 4),
        bottomRight: Radius.circular(widget.isMe ? 4 : 16),
      ),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: widget.isMe 
                ? const Color(0xFFAA00FF).withValues(alpha: 0.15) 
                : Colors.white.withValues(alpha: 0.05),
            border: Border.all(
              color: widget.isMe 
                  ? const Color(0xFFAA00FF).withValues(alpha: 0.3) 
                  : Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(widget.isMe ? 16 : 4),
              bottomRight: Radius.circular(widget.isMe ? 4 : 16),
            ),
            boxShadow: [
              if (widget.isMe)
                BoxShadow(
                  color: const Color(0xFFAA00FF).withValues(alpha: 0.1),
                  blurRadius: 10,
                  spreadRadius: 2,
                )
            ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: _isDecrypting
              ? Text(
                  _glitchText,
                  style: GoogleFonts.shareTechMono(
                    color: const Color(0xFFAA00FF), // Neon Purple
                    fontSize: 14,
                    letterSpacing: 2,
                  ),
                )
              : Text(
                  _decryptedText ?? "Error",
                  style: widget.textStyle.copyWith(
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }
}
