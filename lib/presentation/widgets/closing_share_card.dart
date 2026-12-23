// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/shift.dart';
import '../app_theme.dart';
import '../formatting.dart';
import '../../l10n/app_localizations.dart';

/// Tarjeta-imagen de un cierre para compartir (capturada con
/// `RepaintBoundary` y enviada como PNG). Solo presentación: los montos
/// vienen ya calculados en la foto del turno.
class ClosingShareCard extends StatelessWidget {
  const ClosingShareCard({super.key, required this.snapshot});

  final ShiftSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final CurrencyConfig config = snapshot.currency;
    final bool exact = snapshot.variance == 0;
    final Color varianceColor = exact ? accentColor : dangerColor;
    final String date = DateFormat(
      'EEEE d MMM · HH:mm',
      config.locale,
    ).format(snapshot.createdAt);

    Widget row(String label, String value, {Color? color, bool bold = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: spaceXs),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(label, style: const TextStyle(color: mutedColor)),
            ),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    final List<int> countedDenoms = config.denominations
        .where((int d) => (snapshot.noteCounts[d] ?? 0) > 0)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(spaceLg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[accentColor.withValues(alpha: 0.14), appSurface],
        ),
        borderRadius: BorderRadius.circular(radiusLg),
        border: Border.all(color: hairlineBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.payments_outlined, color: mutedColor),
              const SizedBox(width: spaceSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Smart Calculator',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      date,
                      style: const TextStyle(color: mutedColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: varianceColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  exact
                      ? l10n.exacto
                      : snapshot.variance > 0
                          ? l10n.sobra
                          : l10n.falta,
                  style: TextStyle(
                    color: varianceColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: spaceMd),
          const Divider(),
          const SizedBox(height: spaceSm),
          row(l10n.esperado, formatMoney(snapshot.expected, config)),
          row(l10n.contado, formatMoney(snapshot.counted, config)),
          row(
            l10n.diferencia,
            exact ? l10n.exacto : formatMoney(snapshot.variance, config),
            color: varianceColor,
            bold: true,
          ),
          const SizedBox(height: spaceSm),
          Text(
            l10n.resumenBilletes,
            style: const TextStyle(
              color: mutedColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: spaceXs),
          if (countedDenoms.isEmpty)
            Text(
              l10n.resumenSinBilletes,
              style: const TextStyle(color: mutedColor),
            )
          else
            for (final int d in countedDenoms)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: spaceXs),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '• ${formatMoney(d, config)} × ${snapshot.noteCounts[d]}',
                      ),
                    ),
                    Text(
                      formatMoney(d * (snapshot.noteCounts[d] ?? 0), config),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          const SizedBox(height: spaceSm),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.monedasSencillo,
                  style: const TextStyle(color: mutedColor),
                ),
              ),
              Text(
                formatMoney(snapshot.coins, config),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: spaceLg),
          Center(
            child: Text(
              '${l10n.firmaDisenadoPor}${l10n.firmaNombre}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 11,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
