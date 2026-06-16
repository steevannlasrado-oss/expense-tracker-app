import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Simple calculator dialog for entering transaction amounts.
/// No currency conversion — returns the calculated amount directly.
class CalculatorDialog extends StatefulWidget {
  const CalculatorDialog({super.key});

  @override
  State<CalculatorDialog> createState() => _CalculatorDialogState();
}

class _CalculatorDialogState extends State<CalculatorDialog> {
  String _expression = '';
  String _display = '0';
  double? _result;
  bool _hasResult = false;

  void _onDigit(String digit) {
    setState(() {
      if (_hasResult) {
        _expression = '';
        _display = '0';
        _hasResult = false;
        _result = null;
      }
      _expression += digit;
      _display = _expression;
    });
  }

  void _onOperator(String op) {
    setState(() {
      if (_hasResult) {
        _expression = _formatNumber(_result ?? 0);
        _hasResult = false;
      }
      _expression += op;
      _display = _expression;
    });
  }

  void _onClear() {
    setState(() {
      _expression = '';
      _display = '0';
      _result = null;
      _hasResult = false;
    });
  }

  void _onBackspace() {
    if (_expression.isNotEmpty) {
      setState(() {
        _expression = _expression.substring(0, _expression.length - 1);
        _display = _expression.isEmpty ? '0' : _expression;
        _hasResult = false;
        _result = null;
      });
    }
  }

  void _evaluate() {
    try {
      final sanitized = _expression.replaceAll('×', '*').replaceAll('÷', '/');
      final result = _calculate(sanitized);
      setState(() {
        _result = result;
        _hasResult = true;
        _display = _formatNumber(result);
      });
    } catch (_) {
      setState(() {
        _display = 'Error';
        _hasResult = false;
      });
    }
  }

  double _calculate(String expr) {
    final tokens = <dynamic>[];
    final numBuffer = StringBuffer();

    for (int i = 0; i < expr.length; i++) {
      final ch = expr[i];
      if ('+-*/'.contains(ch)) {
        if (numBuffer.isNotEmpty) {
          tokens.add(double.parse(numBuffer.toString()));
          numBuffer.clear();
        }
        tokens.add(ch);
      } else {
        numBuffer.write(ch);
      }
    }
    if (numBuffer.isNotEmpty) {
      tokens.add(double.parse(numBuffer.toString()));
    }

    // First pass: handle * and /
    final afterMulDiv = <dynamic>[];
    int i = 0;
    while (i < tokens.length) {
      if (tokens[i] == '*' || tokens[i] == '/') {
        final left = (afterMulDiv.removeLast()) as double;
        final right = (tokens[i + 1]) as double;
        afterMulDiv.add(tokens[i] == '*' ? left * right : left / right);
        i += 2;
      } else {
        afterMulDiv.add(tokens[i]);
        i++;
      }
    }

    // Second pass: handle + and -
    double result = afterMulDiv[0] as double;
    for (int j = 1; j < afterMulDiv.length; j += 2) {
      final op = afterMulDiv[j] as String;
      final val = afterMulDiv[j + 1] as double;
      if (op == '+') {
        result += val;
      } else {
        result -= val;
      }
    }
    return result;
  }

  String _formatNumber(double value) {
    if (value == value.truncateToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 520),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Calculator',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Display
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _display,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.right,
                  ),
                  if (_hasResult && _result != null)
                    Text(
                      '= ${_formatNumber(_result!)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Keypad
            _buildKeypad(),

            const SizedBox(height: 12),

            // Insert button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _hasResult && _result != null
                    ? () {
                        Navigator.pop(context, _result);
                      }
                    : null,
                icon: const Icon(Icons.check, size: 18),
                label: const Text('Insert Amount'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final buttons = [
      ['C', '⌫', '÷', '×'],
      ['7', '8', '9', '-'],
      ['4', '5', '6', '+'],
      ['1', '2', '3', '='],
      ['0', '.', '⌫', ''],
    ];

    return Column(
      children: buttons.map((row) {
        return Row(
          children: row.map((label) {
            if (label.isEmpty) return const Expanded(child: SizedBox());
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: _buildButton(label),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }

  Widget _buildButton(String label) {
    Color? bgColor;
    Color? textColor;

    if (label == 'C') {
      bgColor = Colors.red.shade100;
      textColor = Colors.red.shade700;
    } else if (label == '=') {
      bgColor = Colors.blue.shade100;
      textColor = Colors.blue.shade700;
    } else if (['+', '-', '×', '÷', '⌫'].contains(label)) {
      bgColor = Colors.grey.shade200;
    }

    return SizedBox(
      height: 48,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: textColor,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        onPressed: () {
          HapticFeedback.lightImpact();
          switch (label) {
            case 'C':
              _onClear();
              break;
            case '⌫':
              _onBackspace();
              break;
            case '=':
              _evaluate();
              break;
            case '+':
            case '-':
            case '×':
            case '÷':
              _onOperator(label);
              break;
            default:
              _onDigit(label);
          }
        },
        child: Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
