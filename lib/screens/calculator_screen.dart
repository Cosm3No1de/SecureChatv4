import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:math_expressions/math_expressions.dart';
import '../providers/decoy_provider.dart';
// import 'secure_chat_screen.dart'; // Will navigate via router or main switch

class CalculatorScreen extends ConsumerStatefulWidget {
  const CalculatorScreen({super.key});

  @override
  ConsumerState<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends ConsumerState<CalculatorScreen> {
  String _expression = '';
  String _result = '0';

  void _onPressed(String text) {
    setState(() {
      if (text == 'C') {
        _expression = '';
        _result = '0';
      } else if (text == '=') {
        // Security Check First!
        // We append '=' to the expression to check against the code e.g. "1234="
        if (ref
            .read(decoyControllerProvider.notifier)
            .checkCode('$_expression=')) {
          // Unlock happens in provider, parent widget should react to state change
          _expression = "";
          _result = "Welcome";
          return;
        }

        try {
          ShuntingYardParser p = ShuntingYardParser();
          Expression exp = p.parse(
            _expression.replaceAll('x', '*').replaceAll('÷', '/'),
          );
          ContextModel cm = ContextModel();
          // ignore: deprecated_member_use
          double eval = exp.evaluate(EvaluationType.REAL, cm);
          _result = eval.toString();
          // Remove decimal if integer
          if (_result.endsWith(".0")) {
            _result = _result.substring(0, _result.length - 2);
          }
        } catch (e) {
          debugPrint("Calc Error: $e");
          _result = 'Error';
        }
      } else {
        if (_expression == '0') {
          _expression = text;
        } else {
          _expression += text;
        }
      }
    });
  }

  Widget _buildButton(String text, {Color? textColor, Color? bgColor}) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.all(8),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor ?? const Color(0xFF333333),
            shape: const CircleBorder(),
            padding: const EdgeInsets.all(20),
          ),
          onPressed: () => _onPressed(text),
          child: Text(
            text,
            style: GoogleFonts.roboto(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: textColor ?? Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            // Display Area
            Expanded(
              flex: 2,
              child: Container(
                alignment: Alignment.bottomRight,
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      _expression,
                      style: GoogleFonts.roboto(
                        color: Colors.white54,
                        fontSize: 24,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _result,
                      style: GoogleFonts.roboto(
                        color: Colors.white,
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Buttons
            Expanded(
              flex: 4,
              child: Column(
                children: [
                  Row(
                    children: [
                      _buildButton('C', textColor: Colors.redAccent),
                      _buildButton('(', textColor: const Color(0xFFC154FF)),
                      _buildButton(')', textColor: const Color(0xFFC154FF)),
                      _buildButton('÷', textColor: Colors.amber),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('7'),
                      _buildButton('8'),
                      _buildButton('9'),
                      _buildButton('x', textColor: Colors.amber),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('4'),
                      _buildButton('5'),
                      _buildButton('6'),
                      _buildButton('-', textColor: Colors.amber),
                    ],
                  ),
                  Row(
                    children: [
                      _buildButton('1'),
                      _buildButton('2'),
                      _buildButton('3'),
                      _buildButton('+', textColor: Colors.amber),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(child: SizedBox()), // Placeholder for alignment
                      _buildButton('0'),
                      _buildButton('.'),
                      _buildButton('=', bgColor: Colors.amber),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
