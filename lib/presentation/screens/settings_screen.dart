// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/entities/shift.dart';
import '../../services/actualizaciones.dart';
import '../../l10n/app_localizations.dart';
import '../app_theme.dart';
import '../formatting.dart';

/// Ajustes de la app: resumen de datos locales, moneda configurable,
/// actualizaciones y borrado total.
///
/// Todo el almacenamiento es local en el dispositivo (sin cuenta ni nube):
/// por eso el borrado vive aquí y requiere confirmación explícita.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.currentEntriesCount,
    required this.closingsCount,
    required this.currencyConfig,
    required this.onClearAllData,
    required this.onSaveCurrency,
    required this.onExportBackup,
    required this.onImportBackup,
  });

  /// Movimientos del turno actualmente abierto.
  final int currentEntriesCount;

  /// Cierres guardados en el historial.
  final int closingsCount;

  /// Moneda configurada al abrir ajustes.
  final CurrencyConfig currencyConfig;

  /// Borra turno actual e historial completos. Lo ejecuta el dueño de la
  /// navegación (HomeScreen) para refrescar su estado al volver.
  final Future<void> Function() onClearAllData;

  /// Guarda una nueva moneda/denominaciones y adapta el turno abierto
  /// (cambio de moneda lo reinicia; mismas monedas remapean el conteo).
  final Future<void> Function(CurrencyConfig config) onSaveCurrency;

  /// Exporta todos los datos locales como JSON (copia de seguridad).
  final Future<String> Function() onExportBackup;

  /// Importa una copia exportada, reemplazando los datos actuales.
  final Future<void> Function(String json) onImportBackup;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppLocalizations get l10n => AppLocalizations.of(context)!;

  late CurrencyConfig _config;

  @override
  void initState() {
    super.initState();
    _config = widget.currencyConfig;
  }

  Future<void> _applyConfig(CurrencyConfig next) async {
    await widget.onSaveCurrency(next);
    if (!mounted) return;
    setState(() => _config = next);
  }

  Future<void> _pickCurrency() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final CurrencyConfig? chosen = await showDialog<CurrencyConfig>(
      context: context,
      builder: (BuildContext ctx) => SimpleDialog(
        title: Text(l10n.seleccionarMoneda),
        children: <Widget>[
          for (final CurrencyConfig preset in CurrencyConfig.presets)
            RadioListTile<String>(
              value: preset.isoCode,
              groupValue: _config.isoCode,
              onChanged: (String? _) => Navigator.pop(ctx, preset),
              title: Text(preset.isoCode),
              subtitle: Text(
                '${preset.symbol} · ${preset.locale} · '
                '${l10n.decimalesCuenta(preset.decimalDigits)}',
              ),
              secondary: Text(
                formatMoney(preset.denominations.first, preset),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
    if (chosen == null || chosen.isoCode == _config.isoCode || !mounted) {
      return;
    }
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.cambiarMonedaTitulo),
        content: Text(l10n.cambiarMonedaCuerpo),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancelar),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.cambiarMonedaBoton),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _applyConfig(chosen);
  }

  Future<void> _addDenomination() async {
    final int? value = await showDialog<int>(
      context: context,
      builder: (BuildContext ctx) => _AddDenominationDialog(
        currency: _config,
        existing: _config.denominations,
      ),
    );
    if (value == null || !mounted) return;
    final List<int> next = <int>[..._config.denominations, value]..sort();
    await _applyConfig(_config.copyWith(denominations: next));
  }

  void _removeDenomination(int denomination) {
    if (_config.denominations.length <= 1) return;
    final List<int> next =
        _config.denominations.where((int d) => d != denomination).toList();
    _applyConfig(_config.copyWith(denominations: next));
  }

  Future<void> _exportBackup() async {
    final String json = await widget.onExportBackup();
    if (!mounted) return;
    await Share.share(
      json,
      subject: AppLocalizations.of(context)!.copiaAsunto,
    );
  }

  Future<void> _importBackup() async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String? text = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => const _ImportBackupDialog(),
    );
    if (text == null || !mounted) return;
    try {
      await widget.onImportBackup(text);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.copiaInvalida)));
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.copiaImportada)));
    Navigator.pop(context);
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.eliminarTodosConfirmTitulo),
        content: Text(
          l10n.eliminarTodosConfirmCuerpo(
            widget.currentEntriesCount,
            widget.closingsCount,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancelar),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: dangerColor,
              foregroundColor: const Color(0xFF2A0E0E),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.eliminarTodo),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    await widget.onClearAllData();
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

  Widget _buildCurrencySection() {
    final bool canRemove = _config.denominations.length > 1;
    return Card(
      child: Column(
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.payments_outlined, color: mutedColor),
            title: Text(l10n.moneda),
            subtitle: Text(
              '${_config.symbol} · ${_config.isoCode} · ${_config.locale}',
              style: const TextStyle(color: mutedColor, fontSize: 12),
            ),
            trailing: TextButton(
              onPressed: _pickCurrency,
              child: Text(l10n.cambiar),
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(spaceLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.billetesYMonedas,
                  style: TextStyle(color: mutedColor, fontSize: 13),
                ),
                const SizedBox(height: spaceSm),
                Wrap(
                  spacing: spaceSm,
                  runSpacing: spaceSm,
                  children: <Widget>[
                    for (final int d in _config.denominations)
                      Chip(
                        backgroundColor: appSurfaceHigh,
                        side: const BorderSide(color: hairlineBorder),
                        deleteIconColor: dangerColor,
                        label: Text(
                          formatMoney(d, _config),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        onDeleted:
                            canRemove ? () => _removeDenomination(d) : null,
                      ),
                  ],
                ),
                const SizedBox(height: spaceMd),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: _addDenomination,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.agregarDenominacion),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: spaceLg,
        title: Text(l10n.tabAjustes),
        backgroundColor: appBackground,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(spaceLg),
        children: <Widget>[
          _sectionTitle(l10n.datosDispositivo),
          Card(
            child: Column(
              children: <Widget>[
                _infoRow(
                  Icons.receipt_long_outlined,
                  l10n.movimientosTurnoActual,
                  '${widget.currentEntriesCount}',
                ),
                const Divider(),
                _infoRow(
                  Icons.history,
                  l10n.cierresGuardados,
                  '${widget.closingsCount}',
                ),
              ],
            ),
          ),
          const SizedBox(height: spaceXl),
          _sectionTitle(l10n.monedaSeccion),
          _buildCurrencySection(),
          const SizedBox(height: spaceXl),
          _sectionTitle(l10n.actualizacionesSeccion),
          Card(
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.system_update, color: mutedColor),
                  title: Text(l10n.versionActual),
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
                              l10n.hayVersionNueva(nueva.version),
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
                              onPressed: () => Actualizaciones.revisionManual(
                                context,
                              ),
                              icon: const Icon(Icons.system_update),
                              label: Text(l10n.buscarActualizaciones),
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
          _sectionTitle(l10n.copiaSeguridadSeccion),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(spaceLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.copiaSeguridadCuerpo,
                    style: const TextStyle(color: mutedColor, fontSize: 13),
                  ),
                  const SizedBox(height: spaceMd),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: _exportBackup,
                          icon: const Icon(Icons.share_outlined),
                          label: Text(l10n.exportarCopia),
                        ),
                      ),
                      const SizedBox(width: spaceSm),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: _importBackup,
                          icon: const Icon(Icons.file_upload_outlined),
                          label: Text(l10n.importarCopia),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: spaceXl),
          _sectionTitle(l10n.eliminarDatosSeccion),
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
                  Row(
                    children: <Widget>[
                      const Icon(Icons.delete_forever_outlined,
                          color: dangerColor),
                      SizedBox(width: spaceMd),
                      Expanded(
                        child: Text(
                          l10n.eliminarTodosTitulo,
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
                  Text(
                    l10n.eliminarTodosCuerpo,
                    style: const TextStyle(color: mutedColor, fontSize: 13),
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
                      label: Text(l10n.eliminarTodo),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: spaceXl),
          const _Firma(),
          const SizedBox(height: spaceXl),
        ],
      ),
    );
  }
}

/// Firma del autor: discreta, al pie de Ajustes. Abre el portafolio.
class _Firma extends StatelessWidget {
  const _Firma();

  static final Uri _web = Uri.parse('https://devpro-solutions.pages.dev');

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return Semantics(
      link: true,
      label: l10n.firmaCompleta,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => launchUrl(_web, mode: LaunchMode.externalApplication),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: Text.rich(
            TextSpan(
              text: l10n.firmaDisenadoPor,
              children: <TextSpan>[
                TextSpan(
                  text: l10n.firmaNombre,
                  style: const TextStyle(
                    color: Color(0xFF00D9FF),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 12,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Diálogo para agregar una denominación (en unidades principales).
/// El controller vive en el [State] (mismo motivo que los diálogos de
/// `home_screen.dart`: nada se dispone durante la animación de salida).
class _AddDenominationDialog extends StatefulWidget {
  const _AddDenominationDialog({
    required this.currency,
    required this.existing,
  });

  final CurrencyConfig currency;
  final List<int> existing;

  @override
  State<_AddDenominationDialog> createState() => _AddDenominationDialogState();
}

class _AddDenominationDialogState extends State<_AddDenominationDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.pop(context, parseAmount(_controller.text, widget.currency));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.agregarDenominacion),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          inputFormatters: <TextInputFormatter>[
            ThousandsSeparatorFormatter.forConfig(widget.currency),
          ],
          decoration: InputDecoration(
            labelText: l10n.valorDenominacion,
            prefixText: '${widget.currency.symbol} ',
            hintText: minorToMajorText(0, widget.currency),
            hintStyle: TextStyle(color: mutedColor.withValues(alpha: 0.45)),
          ),
          validator: (String? value) {
            final int? parsed = parseAmount(value ?? '', widget.currency);
            if (parsed == null || parsed < 1 || parsed > maxAmount) {
              return l10n.valorInvalido;
            }
            if (widget.existing.contains(parsed)) {
              return l10n.denominacionDuplicada;
            }
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelar),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.agregar)),
      ],
    );
  }
}

/// Diálogo para pegar una copia de seguridad exportada (JSON).
class _ImportBackupDialog extends StatefulWidget {
  const _ImportBackupDialog();

  @override
  State<_ImportBackupDialog> createState() => _ImportBackupDialogState();
}

class _ImportBackupDialogState extends State<_ImportBackupDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l10n.importarCopiaTitulo),
      content: TextField(
        controller: _controller,
        autofocus: true,
        minLines: 4,
        maxLines: 8,
        decoration: InputDecoration(
          labelText: l10n.importarCopia,
          hintText: l10n.importarCopiaHint,
          hintStyle: TextStyle(color: mutedColor.withValues(alpha: 0.45)),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelar),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.importar),
        ),
      ],
    );
  }
}
