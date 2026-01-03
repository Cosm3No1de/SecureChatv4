import 'package:flutter/material.dart';

import '../services/encryption_service.dart';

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

  @override
  void initState() {
    super.initState();
    _decrypt();
  }

  @override
  void didUpdateWidget(covariant SecureMessageBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.encryptedContent != widget.encryptedContent) {
      _decrypt();
    }
  }

  Future<void> _decrypt() async {
    if (!mounted) return;
    // Optimization: If text is short (<50 chars), do it sync to avoid Isolate overhead
    // For longer text, use optimized isolate.
    if (widget.encryptedContent.length < 50) {
      final text = EncryptionService.decrypt(widget.encryptedContent);
      if (mounted) {
        setState(() {
          _decryptedText = text;
          _isDecrypting = false;
        });
      }
      return;
    }

    final text = await EncryptionService.decryptOptimized(
      widget.encryptedContent,
    );
    if (mounted) {
      setState(() {
        _decryptedText = text;
        _isDecrypting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isDecrypting) {
      return SizedBox(
        width: 100,
        child: LinearProgressIndicator(
          backgroundColor: Colors.transparent,
          color: widget.isMe
              ? Colors.white.withValues(alpha: 0.7)
              : Colors.white.withValues(alpha: 0.7),
        ),
      );
    }

    return Text(_decryptedText ?? "Error", style: widget.textStyle);
  }
}
