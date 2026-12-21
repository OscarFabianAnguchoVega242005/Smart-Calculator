// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../formatting.dart';

/// Resumen principal del turno: esperado (grande), barra de avance del
/// conteo y, debajo, contado y diferencia con su estado (Exacto/Sobra/Falta).
class ShiftSummaryCard extends StatelessWidget {
  const ShiftSummaryCard({
    super.key,
    required this.expectedCop,
    required this.countedCop,
    required this.varianceCop,
  });

  final int expectedCop;
  final int countedCop;
  final int varianceCop;

  @override
  Widget build(BuildContext context) {
    final bool exact = varianceCop == 0;
    final Color varianceColor = exact ? accentColor : dangerColor;
    final String varianceTitle = exact
        ? 'Diferencia · Exacto'
        : varianceCop > 0
            ? 'Diferencia · Sobra'
            : 'Diferencia · Falta';
    final IconData varianceIcon = exact
        ? Icons.check_circle_outline
        : varianceCop > 0
            ? Icons.trending_up
            : Icons.trending_down;
    final double progress = expectedCop > 0
        ? (countedCop / expectedCop).clamp(0.0, 1.0).toDouble()
        : (countedCop > 0 ? 1.0 : 0.0);

    return Semantics(
      label: 'Esperado ${copFormat.format(expectedCop)}. '
          'Contado ${copFormat.format(countedCop)}. '
          '$varianceTitle ${copFormat.format(varianceCop.abs())}.',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(spaceLg),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[accentColor.withValues(alpha: 0.14), appSurface],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: hairlineBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              children: <Widget>[
                Icon(Icons.payments_outlined, size: 18, color: mutedColor),
                SizedBox(width: spaceSm),
                Text(
                  'Esperado',
                  style: TextStyle(color: mutedColor, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: spaceSm),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                copFormat.format(expectedCop),
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: spaceMd),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: hairlineBorder,
                valueColor: AlwaysStoppedAnimation<Color>(varianceColor),
              ),
            ),
            const SizedBox(height: spaceLg),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: _Stat(
                    label: 'Contado',
                    value: copFormat.format(countedCop),
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: spaceMd),
                Expanded(
                  child: _Stat(
                    label: varianceTitle,
                    value: copFormat.format(varianceCop.abs()),
                    color: varianceColor,
                    icon: varianceIcon,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.color,
    this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: mutedColor, fontSize: 12),
        ),
        const SizedBox(height: spaceXs),
        Row(
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: 18, color: color),
              const SizedBox(width: spaceXs),
            ],
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
