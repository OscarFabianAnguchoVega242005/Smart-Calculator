// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../services/actualizaciones.dart';
import '../app_theme.dart';

/// Ajustes de la app: resumen de datos locales y borrado total.
///
/// Todo el almacenamiento es local en el dispositivo (sin cuenta ni nube):
/// por eso el borrado vive aquí y requiere confirmación explícita.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.currentEntriesCount,
    required this.closingsCount,
    required this.onClearAllData,
  });

  /// Movimientos del turno actualmente abierto.
  final int currentEntriesCount;

  /// Cierres guardados en el historial.
  final int closingsCount;

  /// Borra turno actual e historial completos. Lo muestra el dueño de la
  /// navegación (HomeScreen) para refrescar su estado al volver.
  final Future<void> Function() onClearAllData;

  Future<void> _confirmClearAll(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('¿Eliminar todos los datos?'),
        content: Text(
          'Se borrarán el fondo inicial, los $currentEntriesCount '
          'movimientos del turno, el conteo de billetes y monedas, y los '
          '$closingsCount cierres guardados. Esta acción no se puede '
          'deshacer.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: dangerColor,
              foregroundColor: const Color(0xFF2A0E0E),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar todo'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    await onClearAllData();
    if (!context.mounted) {
      return;
    }
    Navigator.pop(context);
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: spaceMd, bottom: spaceSm),
      child: Text(
        title,
        style: const TextStyle(
          color: mutedColor,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: mutedColor),
      title: Text(label),
      trailing: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: spaceLg,
        title: const Text('Ajustes'),
        backgroundColor: appBackground,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(spaceLg),
        children: <Widget>[
          _sectionTitle('DATOS EN ESTE DISPOSITIVO'),
          Card(
            child: Column(
              children: <Widget>[
                _infoRow(
                  Icons.receipt_long_outlined,
                  'Movimientos del turno actual',
                  '$currentEntriesCount',
                ),
                const Divider(),
                _infoRow(Icons.history, 'Cierres guardados', '$closingsCount'),
              ],
            ),
          ),
          const SizedBox(height: spaceXl),
          _sectionTitle('ACTUALIZACIONES'),
          Card(
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(
                    Icons.system_update,
                    color: mutedColor,
                  ),
                  title: const Text('Versión actual'),
                  trailing: FutureBuilder<String>(
                    future: Actualizaciones.versionActual(),
                    builder:
                        (BuildContext context, AsyncSnapshot<String> snap) {
                      return Text(
                        snap.data ?? '…',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      );
                    },
                  ),
                ),
                const Divider(),
                ValueListenableBuilder<VersionPublicada?>(
                  valueListenable: Actualizaciones.pendiente,
                  builder: (
                    BuildContext context,
                    VersionPublicada? nueva,
                    _,
                  ) {
                    return Padding(
                      padding: const EdgeInsets.all(spaceLg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          if (nueva != null) ...<Widget>[
                            Text(
                              'Hay una versión nueva disponible: '
                              '${nueva.version}',
                              style: const TextStyle(
                                color: accentColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: spaceSm),
                          ],
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                              ),
                              onPressed: () =>
                                  Actualizaciones.revisionManual(context),
                              icon: const Icon(Icons.system_update),
                              label: const Text('Buscar actualizaciones'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: spaceXl),
          _sectionTitle('ELIMINAR DATOS'),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusLg),
              side: const BorderSide(color: dangerColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(spaceLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Row(
                    children: <Widget>[
                      Icon(
                        Icons.delete_forever_outlined,
                        color: dangerColor,
                      ),
                      SizedBox(width: spaceMd),
                      Expanded(
                        child: Text(
                          'Eliminar todos los datos',
                          style: TextStyle(
                            color: dangerColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: spaceSm),
                  const Text(
                    'Borra el turno abierto y todos los cierres guardados '
                    'de este dispositivo. Sin cuenta ni copia en la nube: '
                    'no se puede deshacer.',
                    style: TextStyle(color: mutedColor, fontSize: 13),
                  ),
                  const SizedBox(height: spaceMd),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: dangerColor,
                        foregroundColor: const Color(0xFF2A0E0E),
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () => _confirmClearAll(context),
                      icon: const Icon(Icons.delete_forever_outlined),
                      label: const Text('Eliminar todo'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: spaceXl),
        ],
      ),
    );
  }
}
