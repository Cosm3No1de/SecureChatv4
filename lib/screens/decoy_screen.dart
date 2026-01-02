import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart';
import 'package:flutter/services.dart';

class DecoyScreen extends StatefulWidget {
  const DecoyScreen({super.key});

  @override
  State<DecoyScreen> createState() => _DecoyScreenState();
}

class _DecoyScreenState extends State<DecoyScreen> {
  String _expression = "";
  String _result = "0";

  void _onPressed(String text) {
    setState(() {
      _expression += text;
    });
  }

  void _calculate() {
    try {
      ShuntingYardParser p = ShuntingYardParser();
      Expression exp = p.parse(_expression.replaceAll('x', '*'));
      double eval = RealEvaluator().evaluate(exp).toDouble();
      setState(() {
        _result = eval.toString();
        _expression = "";
      });
    } catch (e) {
      setState(() {
        _result = "Error";
      });
    }
  }

  void _clear() {
    setState(() {
      _expression = "";
      _result = "0";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Column(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24),
              alignment: Alignment.bottomRight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _expression,
                    style: const TextStyle(color: Colors.grey, fontSize: 24),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _result,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _buildKeypad(),
        ],
      ),
    );
  }

  Widget _buildKeypad() {
    return Container(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          _buildRow(["C", "(", ")", "/"], isFunction: true),
          _buildRow(["7", "8", "9", "x"]),
          _buildRow(["4", "5", "6", "-"]),
          _buildRow(["1", "2", "3", "+"]),
          Row(
            children: [
              _buildButton("0", flex: 2),
              _buildButton(".", flex: 1),
              // EL BOTÓN SECRETO "="
              Expanded(
                flex: 1,
                child: GestureDetector(
                  onTap: _calculate,
                  onLongPress: () {
                    // AL MANTENER PRESIONADO, VUELVE AL CHAT
                    Navigator.pop(context);
                    HapticFeedback.heavyImpact();
                  },
                  child: Container(
                    margin: const EdgeInsets.all(8),
                    height: 80,
                    decoration: const BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text(
                        "=",
                        style: TextStyle(fontSize: 32, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRow(List<String> keys, {bool isFunction = false}) {
    return Row(
      children: keys.map((k) {
        if (k == "/") return _buildButton(k, color: Colors.orange);
        if (k == "x") return _buildButton(k, color: Colors.orange);
        if (k == "-") return _buildButton(k, color: Colors.orange);
        if (k == "+") return _buildButton(k, color: Colors.orange);
        if (k == "C") return _buildButton(k, color: Colors.grey, onTap: _clear);
        return _buildButton(
          k,
          color: isFunction ? Colors.grey : const Color(0xFF333333),
        );
      }).toList(),
    );
  }

  Widget _buildButton(
    String text, {
    Color? color,
    VoidCallback? onTap,
    int flex = 1,
  }) {
    return Expanded(
      flex: flex,
      child: GestureDetector(
        onTap: onTap ?? () => _onPressed(text),
        child: Container(
          margin: const EdgeInsets.all(8),
          height: 80,
          decoration: BoxDecoration(
            color: color ?? const Color(0xFF333333),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              text,
              style: const TextStyle(fontSize: 32, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
