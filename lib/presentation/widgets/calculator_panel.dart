// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/entities/shift.dart';
import '../app_theme.dart';

/// Calculadora rápida con transferencia en 1 toque al turno.
///
/// Operaciones enteras (+ − × ÷ con división entera). El resultado puede
/// enviarse como venta, como compra o como fondo inicial de apertura.
class CalculatorPanel extends StatefulWidget {
  const CalculatorPanel({
    super.key,
    required this.onTransfer,
    required this.onOpening,
  });

  /// `(kind, amountCop)` — venta o compra ya validada (>= 1 COP).
  final void Function(EntryKind kind, int amountCop) onTransfer;

  /// `(amountCop)` — fondo inicial (>= 0 COP).
  final void Function(int amountCop) onOpening;

  @override
  State<CalculatorPanel> createState() => _CalculatorPanelState();
}

class _CalculatorPanelState extends State<CalculatorPanel> {
  static const List<String> _operators = <String>['+', '−', '×', '÷'];

  String _expression = '';
  String _display = '0';
  String? _operator;
  int? _firstOperand;
  bool _fresh = true;

  int? get _result => int.tryParse(_display);

  void _press(String key) {
    setState(() {
      if (key == 'C') {
        _expression = '';
        _display = '0';
        _operator = null;
        _firstOperand = null;
        _fresh = true;
        return;
      }
      if (key == '⌫') {
        if (!_fresh && _display.length > 1) {
          _display = _display.substring(0, _display.length - 1);
          if (_display == '-') {
            _display = '0';
          }
        } else {
          _display = '0';
        }
        return;
      }
      if (_operators.contains(key)) {
        _firstOperand = int.tryParse(_display);
        _operator = key;
        _expression = '$_display $key';
        _fresh = true;
        return;
      }
      if (key == '=') {
        _evaluate();
        return;
      }
      if (_fresh) {
        _display = key;
        _fresh = false;
      } else if (_display.length < 10) {
        _display = _display == '0' ? key : '$_display$key';
      }
      _expression = _operator == null ? _display : '$_expression $_display';
    });
  }

  void _evaluate() {
    final int? first = _firstOperand;
    final String? op = _operator;
    if (first == null || op == null) {
      return;
    }
    final int second = int.tryParse(_display) ?? 0;
    int out = first;
    if (op == '+') {
      out += second;
    } else if (op == '−') {
      out -= second;
    } else if (op == '×') {
      out *= second;
    } else if (op == '÷') {
      if (second == 0) {
        _expression = 'No se puede dividir por cero';
        return;
      }
      out = first ~/ second;
    }
    if (out.abs() > maxAmountCop) {
      _expression = 'Resultado fuera de rango';
      return;
    }
    _display = '$out';
    _expression = '$first $op $second =';
    _firstOperand = null;
    _operator = null;
    _fresh = true;
  }

  bool get _canTransfer =>
      _result != null && _result! >= 1 && _result! <= maxAmountCop;
  bool get _canSetOpening => _result != null && _result! >= 0;

  @override
  Widget build(BuildContext context) {
    final int? result = _result;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: <Widget>[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: appSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: hairlineBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  _expression.isEmpty
                      ? 'Toca los números para calcular'
                      : _expression,
                  style: const TextStyle(color: mutedColor),
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    _display,
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            // Ajusta el aspecto de celda al alto disponible para que las
            // 5 filas (incluido '=') quepan siempre sin recorte.
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                const double spacing = 8;
                const int rows = 5;
                final double cellWidth =
                    (constraints.maxWidth - spacing * 3) / 4;
                final double cellHeight =
                    (constraints.maxHeight - spacing * (rows - 1)) / rows;
                final double aspectRatio =
                    cellHeight > 0 ? cellWidth / cellHeight : 1.0;
                return GridView.count(
                  crossAxisCount: 4,
                  mainAxisSpacing: spacing,
                  crossAxisSpacing: spacing,
                  childAspectRatio: aspectRatio,
                  physics: const NeverScrollableScrollPhysics(),
                  children: _buildKeys(),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: <Widget>[
              OutlinedButton(
                onPressed: _canTransfer
                    ? () => widget.onTransfer(EntryKind.sale, result!)
                    : null,
                child: const Text('Agregar como venta'),
              ),
              OutlinedButton(
                onPressed: _canTransfer
                    ? () => widget.onTransfer(EntryKind.purchase, result!)
                    : null,
                child: const Text('Agregar como compra'),
              ),
              TextButton(
                onPressed:
                    _canSetOpening ? () => widget.onOpening(result!) : null,
                child: const Text('Usar como fondo inicial'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildKeys() {
    const List<String> keys = <String>[
      '7', '8', '9', '÷', //
      '4', '5', '6', '×', //
      '1', '2', '3', '−', //
      'C', '0', '⌫', '+', //
      '', '', '=', '',
    ];
    return keys.map((String k) {
      if (k.trim().isEmpty) {
        return const SizedBox.shrink();
      }
      final bool isOperator = _operators.contains(k) || k == '=';
      return FilledButton(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor:
              isOperator ? accentColor.withValues(alpha: 0.2) : appSurface,
          foregroundColor: isOperator ? accentColor : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: () => _press(k),
        child: Text(k, style: const TextStyle(fontSize: 22)),
      );
    }).toList();
  }
}
