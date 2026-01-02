import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

class DecryptionTextAnimator extends StatefulWidget {
  final String text;
  final TextStyle? style;

  const DecryptionTextAnimator({super.key, required this.text, this.style});

  @override
  State<DecryptionTextAnimator> createState() => _DecryptionTextAnimatorState();
}

class _DecryptionTextAnimatorState extends State<DecryptionTextAnimator> {
  String _currentText = "";
  late Timer _timer;
  final String _chars = 'Xk#9@pL&m%Qz!w*2^4\$8';
  final Random _rnd = Random();
  int _ticks = 0;
  final int _maxTicks = 10; // Animation duration ~500ms

  @override
  void initState() {
    super.initState();
    _startAnimation();
  }

  void _startAnimation() {
    // Fill with random garbage initially
    _currentText = List.generate(
      widget.text.length,
      (_) => _chars[_rnd.nextInt(_chars.length)],
    ).join();

    _timer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _ticks++;
        if (_ticks >= _maxTicks) {
          _currentText = widget.text;
          timer.cancel();
        } else {
          // Progressively reveal characters
          double progress = _ticks / _maxTicks;
          int revealCount = (widget.text.length * progress).floor();

          List<String> chars = _currentText.split('');
          List<String> realChars = widget.text.split('');

          for (int i = 0; i < chars.length; i++) {
            if (i < revealCount) {
              chars[i] = realChars[i];
            } else {
              // Still random
              chars[i] = _chars[_rnd.nextInt(_chars.length)];
            }
          }
          _currentText = chars.join();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(_currentText, style: widget.style);
  }
}
