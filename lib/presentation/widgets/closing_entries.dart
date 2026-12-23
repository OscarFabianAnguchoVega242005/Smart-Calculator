// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../domain/entities/shift.dart';
import '../../l10n/app_localizations.dart';
import '../app_theme.dart';
import '../formatting.dart';

/// Movimientos de un tipo que componen el total de un cierre, en orden
/// cronológico. Sin filas en cierres viejos, que no guardaban el detalle.
class ClosingEntryRows extends StatelessWidget {
  const ClosingEntryRows({
    super.key,
    required this.snapshot,
    required this.kind,
  });

  final ShiftSnapshot snapshot;
  final EntryKind kind;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final LedgerEntry e in closingEntries(snapshot, kind))
          Padding(
            padding: const EdgeInsets.only(left: spaceMd, top: 1, bottom: 1),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '• ${closingEntryLabel(e, l10n)}',
                    style: const TextStyle(color: mutedColor, fontSize: 12),
                  ),
                ),
                const SizedBox(width: spaceSm),
                Text(
                  formatMoney(e.amount, snapshot.currency),
                  style: const TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Sección desplegable de la pestaña Cierres con las ventas y compras que
/// forman los totales. No ocupa espacio si el cierre no guardó detalle.
class ClosingDetailTile extends StatelessWidget {
  const ClosingDetailTile({super.key, required this.snapshot});

  final ShiftSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    if (snapshot.entries.isEmpty) {
      return const SizedBox.shrink();
    }
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    Widget section(String title, EntryKind kind) => Padding(
          padding: const EdgeInsets.only(bottom: spaceSm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              ClosingEntryRows(snapshot: snapshot, kind: kind),
            ],
          ),
        );
    return ExpansionTile(
      // Conserva abierto/cerrado por cierre aunque la lista recicle filas.
      key: PageStorageKey<String>('detalle-cierre-${snapshot.id}'),
      tilePadding: EdgeInsets.zero,
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(
        l10n.verDetalleCierre(snapshot.entries.length),
        style: const TextStyle(fontSize: 14),
      ),
      children: <Widget>[
        for (final (String, EntryKind) s in <(String, EntryKind)>[
          (l10n.ventas, EntryKind.sale),
          (l10n.compras, EntryKind.purchase),
        ])
          if (closingEntries(snapshot, s.$2).isNotEmpty) section(s.$1, s.$2),
      ],
    );
  }
}
