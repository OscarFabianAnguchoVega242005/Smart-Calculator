// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/entities/shift.dart';
import '../../l10n/app_localizations.dart';
import '../app_theme.dart';
import '../formatting.dart';

/// Calculadora rápida con transferencia en 1 toque al turno.
///
/// Operaciones enteras (+ − × ÷ con división entera). El resultado puede
/// enviarse como venta, como compra o como fondo inicial de apertura.
class CalculatorPanel extends StatefulWidget {
  const CalculatorPanel({
    super.key,
    required this.currencyConfig,
    required this.onTransfer,
    required this.onOpening,
  });

  /// Moneda configurada: el display agrupa en unidades principales y las
  /// transferencias salen en unidades menores (centavos).
  final CurrencyConfig currencyConfig;

  /// `(kind, amount)` — venta o compra ya validada (>= 1 unidad menor).
  final void Function(EntryKind kind, int amount) onTransfer;

  /// `(amount)` — fondo inicial (>= 0 unidades menores).
  final void Function(int amount) onOpening;

  @override
  State<CalculatorPanel> createState() => _CalculatorPanelState();
}

class _CalculatorPanelState extends State<CalculatorPanel> {
  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  static const List<String> _operators = <String>['+', '−', '×', '÷'];
  static const double _keyHeight = 60;
  static const double _keyGap = spaceSm;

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
        _expression = _l10n.divCero;
        return;
      }
      out = first ~/ second;
    }
    if (out.abs() > maxAmount) {
      _expression = _l10n.resultadoFueraRango;
      return;
    }
    _display = '$out';
    _expression = '$first $op $second =';
    _firstOperand = null;
    _operator = null;
    _fresh = true;
  }

  bool get _canTransfer =>
      _result != null && _result! >= 1 && _result! <= maxAmount;
  bool get _canSetOpening => _result != null && _result! >= 0;

  @override
  Widget build(BuildContext context) {
    final int? result = _result;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(spaceLg),
      child: Column(
        children: <Widget>[
          _buildDisplay(),
          const SizedBox(height: spaceLg),
          _buildKeypad(),
          const SizedBox(height: spaceLg),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: _canTransfer
                      ? () => widget.onTransfer(EntryKind.sale, result!)
                      : null,
                  child: Text(
                    _l10n.agregarComoVenta,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: spaceSm),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: purchaseColor,
                    side: BorderSide(
                      color: _canTransfer ? purchaseColor : hairlineBorder,
                    ),
                  ),
                  onPressed: _canTransfer
                      ? () => widget.onTransfer(EntryKind.purchase, result!)
                      : null,
                  child: Text(
                    _l10n.agregarComoCompra,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: spaceSm),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed:
                  _canSetOpening ? () => widget.onOpening(result!) : null,
              child: Text(_l10n.usarComoFondo),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisplay() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: spaceXl,
        vertical: spaceLg,
      ),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: hairlineBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                widget.currencyConfig.isoCode,
                style: const TextStyle(
                  color: accentColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(width: spaceMd),
              Expanded(
                child: Text(
                  _expression.isEmpty
                      ? _l10n.tocaNumeros
                      : groupMinorInText(_expression, widget.currencyConfig),
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: mutedColor, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: spaceMd),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              minorToMajorText(
                int.tryParse(_display) ?? 0,
                widget.currencyConfig,
              ),
              style: const TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w600,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeypad() {
    const List<List<String>> rows = <List<String>>[
      <String>['7', '8', '9', '÷'],
      <String>['4', '5', '6', '×'],
      <String>['1', '2', '3', '−'],
      <String>['C', '0', '⌫', '+'],
    ];
    return Column(
      children: <Widget>[
        for (final List<String> row in rows) ...<Widget>[
          SizedBox(
            height: _keyHeight,
            child: Row(
              children: <Widget>[
                for (int i = 0; i < row.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: _keyGap),
                  Expanded(child: _buildKey(row[i])),
                ],
              ],
            ),
          ),
          const SizedBox(height: _keyGap),
        ],
        SizedBox(
          height: _keyHeight,
          width: double.infinity,
          child: _buildKey('='),
        ),
      ],
    );
  }

  Widget _buildKey(String k) {
    final bool isOperator = _operators.contains(k);
    final bool isEquals = k == '=';
    final bool isClear = k == 'C';

    Color background = appSurfaceHigh;
    Color foreground = Colors.white;
    if (isEquals) {
      background = accentColor;
      foreground = const Color(0xFF04140D);
    } else if (isOperator) {
      background = accentColor.withValues(alpha: 0.18);
      foreground = accentColor;
    } else if (isClear) {
      background = dangerColor.withValues(alpha: 0.14);
      foreground = dangerColor;
    }

    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size(minTouch, minTouch),
        padding: EdgeInsets.zero,
        backgroundColor: background,
        foregroundColor: foreground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
        ),
      ),
      onPressed: () => _press(k),
      child: Text(
        k,
        style: TextStyle(
          fontSize: isEquals || isOperator ? 26 : 24,
          fontWeight: isEquals ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
    );
  }
}
