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

    // Movimientos que componen el total, en orden cronológico. Vacío en
    // cierres viejos sin detalle guardado: quedan solo los totales.
    List<Widget> detailRows(EntryKind kind) {
      final List<LedgerEntry> list =
          snapshot.entries.where((LedgerEntry e) => e.kind == kind).toList()
            ..sort((LedgerEntry a, LedgerEntry b) {
              final int byTime = a.createdAt.compareTo(b.createdAt);
              return byTime != 0 ? byTime : a.id.compareTo(b.id);
            });
      return <Widget>[
        for (final LedgerEntry e in list)
          Padding(
            padding: const EdgeInsets.only(
              left: spaceMd,
              top: 1,
              bottom: 1,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '• ${e.note.trim().isNotEmpty ? e.note.trim() : kind == EntryKind.sale ? l10n.ventaRapida : l10n.compraRapida}',
                    style: const TextStyle(color: mutedColor, fontSize: 12),
                  ),
                ),
                Text(
                  formatMoney(e.amount, config),
                  style: const TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                    fontFeatures: <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ];
    }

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
          // Mismo orden que el resumen de texto: base, ventas, contado,
          // compras y diferencia. Sin desglose de billetes ni suelto.
          row(l10n.fondoInicial, formatMoney(snapshot.openingFloat, config)),
          row(l10n.ventas, formatMoney(snapshot.sales, config)),
          ...detailRows(EntryKind.sale),
          row(l10n.contado, formatMoney(snapshot.counted, config)),
          row(l10n.compras, formatMoney(snapshot.purchases, config)),
          ...detailRows(EntryKind.purchase),
          row(
            l10n.diferencia,
            exact ? l10n.exacto : formatMoney(snapshot.variance, config),
            color: varianceColor,
            bold: true,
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
