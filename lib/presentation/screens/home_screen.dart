// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/shift.dart';
import '../../domain/repositories/shift_storage_repository.dart';
import '../../services/actualizaciones.dart';
import '../../l10n/app_localizations.dart';
import '../app_theme.dart';
import '../formatting.dart';
import '../widgets/calculator_panel.dart';
import '../widgets/closing_entries.dart';
import '../widgets/closing_share_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/kpi_card.dart';
import 'settings_screen.dart';
import '../widgets/shift_summary_card.dart';

/// Color de referencia de cada billete colombiano (solo visual).
const Map<int, Color> _noteColors = <int, Color>{
  2000: Color(0xFF5B9BD5),
  5000: Color(0xFFB07A4F),
  10000: Color(0xFFE5645F),
  20000: Color(0xFFF0A04B),
  50000: Color(0xFFA77BDB),
  100000: Color(0xFF6DBE5A),
};

/// Pantalla principal: Turno / Movimientos / Calculadora / Cierres.
///
/// Toda persistencia pasa por [ShiftStorageRepository]; la UI nunca toca
/// claves crudas de almacenamiento. Estados: Loading, Error (+retry),
/// Empty y Success (contenido + confirmación).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository});

  final ShiftStorageRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  bool _recovered = false;
  bool _bannerDismissed = false;
  CurrentShift _shift = CurrentShift.empty();
  List<ShiftSnapshot> _history = <ShiftSnapshot>[];
  CurrencyConfig _config = CurrencyConfig.cop;
  final Map<int, TextEditingController> _denomControllers =
      <int, TextEditingController>{};
  final Map<int, FocusNode> _denomFocusNodes = <int, FocusNode>{};
  bool _oldShiftBannerDismissed = false;
  Timer? _timerActualizaciones;

  ShiftStorageRepository get _repo => widget.repository;

  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  int get _sales => _shift.sales;
  int get _purchases => _shift.purchases;
  int get _expected => _shift.expected;
  int get _counted => _shift.counted;
  int get _variance => _shift.variance;

  @override
  void initState() {
    super.initState();
    _loadInitial();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Actualizaciones.verificarAlIniciar(context);
      }
    });
    _timerActualizaciones = Timer.periodic(const Duration(hours: 1), (_) {
      if (mounted) {
        Actualizaciones.verificarAlIniciar(context);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      Actualizaciones.verificarAlIniciar(context);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timerActualizaciones?.cancel();
    for (final TextEditingController c in _denomControllers.values) {
      c.dispose();
    }
    for (final FocusNode n in _denomFocusNodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  String _countText(int denomination) {
    final int count = _shift.noteCounts[denomination] ?? 0;
    return count == 0 ? '' : '$count';
  }

  TextEditingController _denomController(int denomination) {
    return _denomControllers.putIfAbsent(
      denomination,
      () => TextEditingController(text: _countText(denomination)),
    );
  }

  FocusNode _denomFocusNode(int denomination) {
    return _denomFocusNodes.putIfAbsent(denomination, () {
      final FocusNode node = FocusNode();
      node.addListener(() {
        if (node.hasFocus) {
          final TextEditingController? c = _denomControllers[denomination];
          if (c != null) {
            c.selection = TextSelection(
              baseOffset: 0,
              extentOffset: c.text.length,
            );
          }
        }
      });
      return node;
    });
  }

  /// Sincroniza controllers/focos con el conteo y la moneda vigentes
  /// (tras cargar, mutar o cambiar de moneda).
  void _syncDenomControllers() {
    final List<int> stale = _denomControllers.keys
        .where((int d) => !_config.denominations.contains(d))
        .toList();
    for (final int d in stale) {
      _denomControllers.remove(d)?.dispose();
      _denomFocusNodes.remove(d)?.dispose();
    }
    for (final int d in _config.denominations) {
      final TextEditingController c = _denomController(d);
      _denomFocusNode(d);
      final String want = _countText(d);
      if (c.text != want) {
        c.value = TextEditingValue(
          text: want,
          selection: TextSelection.collapsed(offset: want.length),
        );
      }
    }
  }

  /// Tras confirmar una cantidad, el foco salta a la siguiente denominación
  /// (conteo rápido con el teclado numérico).
  void _focusNextDenomination(int current) {
    final int index = _config.denominations.indexOf(current);
    if (index < 0 || index >= _config.denominations.length - 1) {
      _denomFocusNodes[current]?.unfocus();
      return;
    }
    final int next = _config.denominations[index + 1];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _denomFocusNodes[next]?.requestFocus();
    });
  }

  bool get _shiftIsOld {
    if (_shift.entries.isEmpty) return false;
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    return _shift.entries.any(
      (LedgerEntry e) =>
          DateTime(e.createdAt.year, e.createdAt.month, e.createdAt.day)
              .isBefore(today),
    );
  }

  Future<void> _closeAndRestart() async {
    final DateTime now = DateTime.now();
    final ShiftSnapshot snapshot = _shift.toSnapshot(
      id: now.microsecondsSinceEpoch,
      createdAt: now,
    );
    await _runMutation(() async {
      await _repo.saveClosing(snapshot);
      await _repo.resetCurrentShift(newOpeningFloat: snapshot.counted);
    }, successMessage: _l10n.turnoNuevoIniciado);
    if (mounted) {
      setState(() {
        _oldShiftBannerDismissed = true;
        _tab = 0;
      });
    }
  }

  /// Carga inicial sin `setState` síncrono en `initState`: los valores por
  /// defecto ya son `_loading=true` y `_error=null`, y un `setState` antes
  /// del primer frame compite con la activación del árbol inicial.
  Future<void> _loadInitial() async {
    await _refresh();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _refresh();
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  /// Recarga desde el repositorio sin mostrar spinner (tras mutaciones ya
  /// persistidas) para reflejar exactamente lo guardado en el dispositivo.
  Future<void> _refresh() async {
    try {
      final ShiftLoadResult result = await _repo.loadState();
      if (!mounted) {
        return;
      }
      setState(() {
        _shift = result.currentShift;
        _history = result.history;
        _config = result.currencyConfig;
        _recovered = result.recoveredFromCorruption;
        if (result.recoveredFromCorruption) {
          _bannerDismissed = false;
        }
        _error = null;
      });
      _syncDenomControllers();
    } on ShiftStorageException catch (_) {
      if (mounted) {
        setState(() => _error = _l10n.errorCarga);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = _l10n.errorCarga);
      }
    }
  }

  Future<void> _runMutation(
    Future<void> Function() action, {
    String? successMessage,
  }) async {
    try {
      await action();
      await _refresh();
      if (successMessage != null && mounted) {
        _message(successMessage);
      }
    } on ArgumentError catch (_) {
      if (mounted) _message(_l10n.errorGuardarValor);
    } on ShiftStorageException catch (_) {
      if (mounted) _message(_l10n.errorCarga);
    } catch (_) {
      if (mounted) _message(_l10n.errorGuardarValor);
    }
  }

  /// El estilo del SnackBar (flotante, superficie oscura, borde) viene del
  /// tema; aquí solo se muestra el texto.
  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  // --- Mutaciones (persistencia inmediata vía repositorio) --------------- //

  Future<void> _setOpening(int value) =>
      _runMutation(() => _repo.setOpeningFloat(value));

  Future<void> _setCoins(int value) =>
      _runMutation(() => _repo.setCoins(value));

  Future<void> _setNoteCount(int denomination, int count) => _runMutation(
        () => _repo.setNoteCount(denomination, count),
      );

  Future<void> _addEntry(EntryKind kind, int amount, String note) =>
      _runMutation(
        () async {
          await _repo.addEntry(kind: kind, amount: amount, note: note);
        },
        successMessage:
            kind == EntryKind.sale ? _l10n.ventaAgregada : _l10n.compraAgregada,
      );

  void _showUndoSnackBar(String text, Future<void> Function() undo) {
    final AppLocalizations l10n = _l10n;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        action: SnackBarAction(
          label: l10n.deshacer,
          textColor: accentColor,
          onPressed: () => _runMutation(undo),
        ),
      ),
    );
  }

  Future<void> _deleteEntryWithUndo(LedgerEntry entry) async {
    await _runMutation(() => _repo.deleteEntry(entry.id));
    if (!mounted) return;
    _showUndoSnackBar(
      _l10n.movimientoEliminado,
      () => _repo.restoreEntry(entry),
    );
  }

  Future<void> _deleteClosing(ShiftSnapshot snapshot) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(_l10n.eliminarCierreTitulo),
        content: Text(
          _l10n.eliminarCierreCuerpo(
            DateFormat(
              'dd/MM/yyyy · HH:mm',
              Localizations.localeOf(context).toString(),
            ).format(snapshot.createdAt),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_l10n.cancelar),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: dangerColor),
            child: Text(_l10n.eliminar),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await _runMutation(() => _repo.deleteClosing(snapshot.id));
    if (!mounted) return;
    _showUndoSnackBar(
      _l10n.cierreEliminado,
      () => _repo.restoreClosing(snapshot),
    );
  }

  Future<void> _clearAllData() => _runMutation(
        () => _repo.clearAllData(),
        successMessage: _l10n.datosEliminados,
      );

  Future<void> _saveCurrencyConfig(CurrencyConfig config) => _runMutation(
        () => _repo.saveCurrencyConfig(config),
        successMessage: _l10n.monedaActualizada,
      );

  /// Botón de actualizaciones del AppBar: delega en el servicio (la misma
  /// revisión manual está disponible desde Ajustes).
  Future<void> _onUpdateButtonPressed() =>
      Actualizaciones.revisionManual(context);

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => SettingsScreen(
          currentEntriesCount: _shift.entries.length,
          closingsCount: _history.length,
          currencyConfig: _config,
          onClearAllData: _clearAllData,
          onSaveCurrency: _saveCurrencyConfig,
          onExportBackup: () => _repo.exportBackup(),
          onImportBackup: (String json) => _repo.importBackup(json),
        ),
      ),
    );
    await _refresh();
  }

  Future<void> _saveClosing() async {
    final DateTime now = DateTime.now();
    final ShiftSnapshot snapshot = _shift.toSnapshot(
      id: now.microsecondsSinceEpoch,
      createdAt: now,
    );
    await _runMutation(
      () async {
        await _repo.saveClosing(snapshot);
        // El turno arranca de cero para lo siguiente: sin fondo, sin
        // movimientos y sin conteo. Lo cerrado queda en el historial.
        await _repo.resetCurrentShift();
      },
      successMessage: _l10n.cierreGuardado,
    );
  }

  Future<void> _startFresh(ShiftSnapshot snapshot) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(_l10n.iniciarTurnoTitulo),
        content: Text(_l10n.iniciarTurnoCuerpo),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_l10n.cancelar),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_l10n.iniciar),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await _runMutation(
      () async {
        await _repo.resetCurrentShift(
          newOpeningFloat: snapshot.counted,
        );
      },
      successMessage: _l10n.turnoNuevoIniciado,
    );
    if (mounted) {
      setState(() => _tab = 0);
    }
  }

  // --- Diálogos ---------------------------------------------------------- //

  Future<void> _showAmountDialog({
    required String title,
    required int initialValue,
    required bool allowZero,
    required void Function(int value) onValue,
  }) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => _AmountDialog(
        title: title,
        initialValue: initialValue,
        min: allowZero ? 0 : 1,
        currency: _config,
        onSubmit: onValue,
      ),
    );
  }

  Future<void> _showNewEntryDialog(
    EntryKind kind, {
    int? presetAmount,
  }) async {
    if (presetAmount != null) {
      await _addEntry(
        kind,
        presetAmount,
        kind == EntryKind.sale ? _l10n.ventaRapida : _l10n.compraRapida,
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => _NewEntryDialog(
        kind: kind,
        currency: _config,
        onSubmit: (int amount, String note) {
          _addEntry(
            kind,
            amount,
            note.isEmpty
                ? (kind == EntryKind.sale
                    ? _l10n.ventaRapida
                    : _l10n.compraRapida)
                : note,
          );
        },
      ),
    );
  }

  Future<bool> _confirmDelete() async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(_l10n.eliminarMovimientoTitulo),
        content: Text(_l10n.eliminarMovimientoCuerpo),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_l10n.cancelar),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: dangerColor),
            child: Text(_l10n.eliminar),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // --- Build ------------------------------------------------------------- //

  @override
  Widget build(BuildContext context) {
    final List<String> tabTitles = <String>[
      _l10n.tabTurno,
      _l10n.tabMovimientos,
      _l10n.tabCalculadora,
      _l10n.tabCierres,
    ];
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: spaceLg,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              tabTitles[_tab],
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 2),
            Text(
              _l10n.appSubtitle,
              style: const TextStyle(fontSize: 12, color: mutedColor),
            ),
          ],
        ),
        backgroundColor: appBackground,
        actions: <Widget>[
          ValueListenableBuilder<VersionPublicada?>(
            valueListenable: Actualizaciones.pendiente,
            builder: (BuildContext context, VersionPublicada? nueva, _) {
              return IconButton(
                constraints: const BoxConstraints(
                  minWidth: minTouch,
                  minHeight: minTouch,
                ),
                onPressed: _onUpdateButtonPressed,
                tooltip: _l10n.buscarActualizaciones,
                icon: Badge(
                  isLabelVisible: nueva != null,
                  backgroundColor: dangerColor,
                  smallSize: 10,
                  child: const Icon(Icons.system_update),
                ),
              );
            },
          ),
          IconButton(
            constraints: const BoxConstraints(
              minWidth: minTouch,
              minHeight: minTouch,
            ),
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_outlined),
            tooltip: _l10n.tabAjustes,
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : Column(
                  children: <Widget>[
                    if (_recovered && !_bannerDismissed)
                      _buildRecoveredBanner(),
                    if (_shiftIsOld && !_oldShiftBannerDismissed)
                      _buildOldShiftBanner(),
                    Expanded(
                      child: IndexedStack(
                        index: _tab,
                        children: <Widget>[
                          _buildTallyTab(),
                          _buildLedgerTab(),
                          _buildCalculatorTab(),
                          _buildHistoryTab(),
                        ],
                      ),
                    ),
                  ],
                ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: hairlineBorder)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          backgroundColor: appSurface,
          surfaceTintColor: Colors.transparent,
          indicatorColor: accentColor.withValues(alpha: 0.18),
          height: 68,
          onDestinationSelected: (int index) => setState(() => _tab = index),
          destinations: <NavigationDestination>[
            NavigationDestination(
              icon: const Icon(Icons.point_of_sale_outlined),
              selectedIcon: const Icon(Icons.point_of_sale, color: accentColor),
              label: _l10n.tabTurno,
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              selectedIcon: const Icon(Icons.receipt_long, color: accentColor),
              label: _l10n.tabMovimientos,
            ),
            NavigationDestination(
              icon: const Icon(Icons.calculate_outlined),
              selectedIcon: const Icon(Icons.calculate, color: accentColor),
              label: _l10n.tabCalculadora,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history),
              selectedIcon: const Icon(Icons.history, color: accentColor),
              label: _l10n.tabCierres,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: appSurface,
                shape: BoxShape.circle,
                border: Border.all(color: dangerColor),
              ),
              child: const Icon(
                Icons.error_outline,
                size: 32,
                color: dangerColor,
              ),
            ),
            const SizedBox(height: spaceLg),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(height: 1.4),
            ),
            const SizedBox(height: spaceLg),
            FilledButton(onPressed: _load, child: Text(_l10n.reintentar)),
          ],
        ),
      ),
    );
  }

  Widget _buildOldShiftBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(spaceLg, spaceMd, spaceLg, 0),
      padding: const EdgeInsets.fromLTRB(spaceMd, spaceMd, spaceMd, spaceXs),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(radiusMd),
        border: Border.all(color: hairlineBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.schedule, color: accentColor),
              const SizedBox(width: spaceMd),
              Expanded(
                child: Text(
                  _l10n.turnoViejoCuerpo,
                  style: const TextStyle(fontSize: 13, height: 1.35),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: spaceXs,
              children: <Widget>[
                TextButton(
                  onPressed: () => setState(() {
                    _oldShiftBannerDismissed = true;
                    _tab = 0;
                  }),
                  child: Text(_l10n.revisarTurno),
                ),
                TextButton(
                  onPressed: _closeAndRestart,
                  child: Text(_l10n.cerrarYAbrirNuevo),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecoveredBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(spaceLg, spaceMd, spaceLg, 0),
      padding: const EdgeInsets.fromLTRB(spaceMd, spaceMd, spaceMd, spaceXs),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(radiusMd),
        border: Border.all(color: dangerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.warning_amber_outlined, color: dangerColor),
              const SizedBox(width: spaceMd),
              Expanded(
                child: Text(
                  _l10n.bannerRecuperado,
                  style: const TextStyle(fontSize: 13, height: 1.35),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: spaceXs,
              children: <Widget>[
                TextButton(onPressed: _load, child: Text(_l10n.reintentar)),
                TextButton(
                  onPressed: () => setState(() => _bannerDismissed = true),
                  child: Text(_l10n.entendido),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Tab: Turno -------------------------------------------------------- //

  Widget _buildTallyTab() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(spaceLg),
        children: <Widget>[
          ShiftSummaryCard(
            currency: _config,
            expected: _expected,
            counted: _counted,
            variance: _variance,
          ),
          const SizedBox(height: spaceMd),
          _sectionHeader(
            _l10n.fondoInicial,
            trailing: TextButton(
              onPressed: () => _setOpening(0),
              child: Text(_l10n.reiniciarCero),
            ),
          ),
          Card(
            child: ListTile(
              title: Text(_l10n.apertura),
              subtitle: Padding(
                padding: EdgeInsets.only(top: spaceXs),
                child: Text(
                  _l10n.aperturaHint,
                  style: TextStyle(color: mutedColor, fontSize: 12),
                ),
              ),
              trailing: OutlinedButton(
                onPressed: () => _showAmountDialog(
                  title: _l10n.fondoInicial,
                  initialValue: _shift.openingFloat,
                  allowZero: true,
                  onValue: _setOpening,
                ),
                child: Text(formatMoney(_shift.openingFloat, _config)),
              ),
            ),
          ),
          _sectionHeader(_l10n.monedasSencillo),
          Card(
            child: _moneyRow(
              _l10n.montoSuelto,
              _shift.coins,
              () => _showAmountDialog(
                title: _l10n.montoSuelto,
                initialValue: _shift.coins,
                allowZero: true,
                onValue: _setCoins,
              ),
              subtitle: _l10n.conteoExcluyenteHint,
            ),
          ),
          _sectionHeader(_l10n.conteoBilletes),
          ..._config.denominations.map(_buildDenominationRow),
          const SizedBox(height: spaceXl),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _saveClosing,
            icon: const Icon(Icons.save_outlined),
            label: Text(_l10n.guardarCierre),
          ),
          const SizedBox(height: spaceXl),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(top: spaceMd, bottom: spaceSm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildDenominationRow(int denomination) {
    final int count = _shift.noteCounts[denomination] ?? 0;
    final Color noteColor = _noteColors[denomination] ?? accentColor;
    final bool hasNotes = count > 0;
    return Container(
      margin: const EdgeInsets.only(bottom: spaceSm),
      padding: const EdgeInsets.symmetric(
        horizontal: spaceMd,
        vertical: spaceXs,
      ),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(radiusMd),
        border: Border.all(
          color: hasNotes ? noteColor.withValues(alpha: 0.55) : hairlineBorder,
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 4,
            height: 28,
            decoration: BoxDecoration(
              color: noteColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: spaceSm),
          SizedBox(
            width: 64,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatMoney(denomination, _config),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
          IconButton(
            constraints:
                const BoxConstraints(minWidth: minTouch, minHeight: minTouch),
            onPressed: () {
              HapticFeedback.lightImpact();
              _setNoteCount(denomination, (count - 1).clamp(0, maxNoteCount));
            },
            icon: const Icon(Icons.remove_circle_outline),
            tooltip: _l10n.restarBillete,
          ),
          SizedBox(
            width: 60,
            height: minTouch,
            child: TextFormField(
              controller: _denomController(denomination),
              focusNode: _denomFocusNode(denomination),
              // Cero fantasma: el campo arranca vacío y solo muestra el 0.
              textAlign: TextAlign.center,
              textAlignVertical: TextAlignVertical.center,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                isDense: true,
                hintText: '0',
                hintStyle: TextStyle(
                  color: mutedColor.withValues(alpha: 0.45),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 4,
                ),
              ),
              onFieldSubmitted: (String value) {
                final int parsed = int.tryParse(value) ?? 0;
                if (parsed < 0 || parsed > maxNoteCount) {
                  _message(_l10n.maxBilletes);
                  return;
                }
                _setNoteCount(denomination, parsed);
                _focusNextDenomination(denomination);
              },
            ),
          ),
          IconButton(
            constraints:
                const BoxConstraints(minWidth: minTouch, minHeight: minTouch),
            onPressed: () {
              HapticFeedback.lightImpact();
              _setNoteCount(denomination, (count + 1).clamp(0, maxNoteCount));
            },
            icon: const Icon(Icons.add_circle_outline),
            tooltip: _l10n.sumarBillete,
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                formatMoney(denomination * count, _config),
                style: TextStyle(
                  color: hasNotes ? Colors.white : mutedColor,
                  fontSize: 13,
                  fontWeight: hasNotes ? FontWeight.w600 : FontWeight.w400,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _moneyRow(
    String label,
    int value,
    VoidCallback onTap, {
    String? subtitle,
  }) {
    return ListTile(
      title: Text(label),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle,
              style: const TextStyle(color: mutedColor, fontSize: 12),
            ),
      trailing: OutlinedButton(
        onPressed: onTap,
        child: Text(formatMoney(value, _config)),
      ),
    );
  }

  // --- Tab: Movimientos -------------------------------------------------- //

  Widget _buildLedgerTab() {
    final List<LedgerEntry> entries = _shift.entries.reversed.toList();
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            spaceLg,
            spaceLg,
            spaceLg,
            spaceMd,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                  ),
                  onPressed: () => _showNewEntryDialog(EntryKind.sale),
                  icon: const Icon(Icons.add),
                  label: Text(_l10n.venta),
                ),
              ),
              const SizedBox(width: spaceMd),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    foregroundColor: purchaseColor,
                    side: const BorderSide(color: purchaseColor),
                  ),
                  onPressed: () => _showNewEntryDialog(EntryKind.purchase),
                  icon: const Icon(Icons.remove),
                  label: Text(_l10n.compra),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: minTouch,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: spaceLg),
            children: <Widget>[
              for (final int value in const <int>[5000, 10000, 20000, 50000])
                Padding(
                  padding: const EdgeInsets.only(right: spaceSm),
                  child: ActionChip(
                    backgroundColor: appSurface,
                    side: const BorderSide(color: hairlineBorder),
                    labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                    label: Text('+ ${formatMoney(value, _config)}'),
                    onPressed: () => _showNewEntryDialog(
                      EntryKind.sale,
                      presetAmount: value,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(spaceLg),
          child: Row(
            children: <Widget>[
              Expanded(
                child: KpiCard(
                  title: _l10n.ventas,
                  valueText: formatMoney(_sales, _config),
                  color: accentColor,
                ),
              ),
              const SizedBox(width: spaceSm),
              Expanded(
                child: KpiCard(
                  title: _l10n.compras,
                  valueText: formatMoney(_purchases, _config),
                  color: purchaseColor,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? EmptyState(message: _l10n.sinMovimientos)
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: spaceLg),
                  itemCount: entries.length,
                  itemBuilder: (BuildContext context, int index) =>
                      _buildEntryTile(entries[index]),
                ),
        ),
      ],
    );
  }

  Widget _buildEntryTile(LedgerEntry entry) {
    final bool isSale = entry.kind == EntryKind.sale;
    final Color color = isSale ? accentColor : purchaseColor;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: spaceLg,
        vertical: spaceXs,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radiusMd),
        child: Dismissible(
          key: ValueKey<int>(entry.id),
          background: Container(
            color: Colors.red.shade900,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.only(left: 20),
            child: const Icon(Icons.delete_outline),
          ),
          secondaryBackground: Container(
            color: Colors.red.shade900,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: const Icon(Icons.delete_outline),
          ),
          confirmDismiss: (_) => _confirmDelete(),
          onDismissed: (_) => _deleteEntryWithUndo(entry),
          child: Material(
            color: appSurface,
            child: ListTile(
              minVerticalPadding: spaceMd,
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(
                  isSale ? Icons.arrow_downward : Icons.arrow_upward,
                  color: color,
                ),
              ),
              title: Text(
                entry.note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                DateFormat('dd/MM/yyyy · HH:mm',
                        Localizations.localeOf(context).toString())
                    .format(entry.createdAt),
                style: const TextStyle(color: mutedColor, fontSize: 12),
              ),
              trailing: Text(
                '${isSale ? '+' : '−'} ${formatMoney(entry.amount, _config)}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Tab: Calculadora -------------------------------------------------- //

  Widget _buildCalculatorTab() {
    return CalculatorPanel(
      currencyConfig: _config,
      onTransfer: (EntryKind kind, int amount) => _addEntry(
        kind,
        amount,
        kind == EntryKind.sale
            ? _l10n.calculadoraVenta
            : _l10n.calculadoraCompra,
      ),
      onOpening: _setOpening,
    );
  }

  // --- Tab: Cierres ------------------------------------------------------ //

  Widget _buildHistoryTab() {
    if (_history.isEmpty) {
      return EmptyState(
        message: _l10n.sinCierres,
        icon: Icons.history,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(spaceLg),
      itemCount: _history.length,
      itemBuilder: (BuildContext context, int index) =>
          _buildClosingCard(_history[index]),
    );
  }

  Widget _varianceChip(int variance) {
    final bool exact = variance == 0;
    final Color color = exact ? accentColor : dangerColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        exact
            ? _l10n.exacto
            : variance > 0
                ? _l10n.sobra
                : _l10n.falta,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildClosingCard(ShiftSnapshot snapshot) {
    final String summary = formatClosingSummary(snapshot, _l10n);
    final bool exact = snapshot.variance == 0;
    final Color varianceColor = exact ? accentColor : dangerColor;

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

    return Card(
      margin: const EdgeInsets.only(bottom: spaceMd),
      child: Padding(
        padding: const EdgeInsets.all(spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    DateFormat('EEEE d MMM · HH:mm',
                            Localizations.localeOf(context).toString())
                        .format(snapshot.createdAt),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: spaceSm),
                _varianceChip(snapshot.variance),
                const SizedBox(width: spaceXs),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: minTouch,
                    minHeight: minTouch,
                  ),
                  onPressed: () => _deleteClosing(snapshot),
                  icon: const Icon(Icons.delete_outline),
                  color: dangerColor,
                  tooltip: _l10n.eliminarCierreTooltip,
                ),
              ],
            ),
            const SizedBox(height: spaceSm),
            const Divider(),
            const SizedBox(height: spaceSm),
            row(_l10n.fondoInicial,
                formatMoney(snapshot.openingFloat, snapshot.currency)),
            row(_l10n.ventas, formatMoney(snapshot.sales, snapshot.currency)),
            row(_l10n.compras,
                formatMoney(snapshot.purchases, snapshot.currency)),
            row(_l10n.esperado,
                formatMoney(snapshot.expected, snapshot.currency)),
            row(_l10n.contado,
                formatMoney(snapshot.counted, snapshot.currency)),
            row(
              _l10n.diferencia,
              exact
                  ? _l10n.exacto
                  : formatMoney(snapshot.variance, snapshot.currency),
              color: varianceColor,
              bold: true,
            ),
            ClosingDetailTile(snapshot: snapshot),
            const SizedBox(height: spaceMd),
            Wrap(
              spacing: spaceSm,
              runSpacing: spaceSm,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () => _shareSummary(summary),
                  icon: const Icon(Icons.share),
                  label: Text(_l10n.compartir),
                ),
                OutlinedButton.icon(
                  onPressed: () => _shareClosingImage(snapshot),
                  icon: const Icon(Icons.image_outlined),
                  label: Text(_l10n.compartirImagen),
                ),
                TextButton.icon(
                  onPressed: () => _copySummary(summary),
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(_l10n.copiar),
                ),
                TextButton(
                  onPressed: () => _startFresh(snapshot),
                  child: Text(_l10n.nuevoTurno),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<XFile?> _captureClosingImage(GlobalKey boundaryKey) async {
    final RenderRepaintBoundary? boundary = boundaryKey.currentContext
        ?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      return null;
    }
    final ui.Image image = await boundary.toImage(pixelRatio: 3);
    final ByteData? bytes = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (bytes == null) {
      return null;
    }
    return XFile.fromData(
      bytes.buffer.asUint8List(),
      name: 'cierre.png',
      mimeType: 'image/png',
    );
  }

  Future<void> _shareClosingImage(ShiftSnapshot snapshot) async {
    final GlobalKey boundaryKey = GlobalKey();
    final AppLocalizations l10n = _l10n;
    final XFile? file = await showDialog<XFile>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.compartirImagen),
        content: SingleChildScrollView(
          child: RepaintBoundary(
            key: boundaryKey,
            child: ClosingShareCard(snapshot: snapshot),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancelar),
          ),
          FilledButton.icon(
            onPressed: () async {
              final XFile? captured = await _captureClosingImage(boundaryKey);
              if (!ctx.mounted) {
                return;
              }
              Navigator.pop(ctx, captured);
            },
            icon: const Icon(Icons.share),
            label: Text(l10n.compartirImagen),
          ),
        ],
      ),
    );
    if (file != null) {
      await Share.shareXFiles(<XFile>[file]);
    }
  }

  Future<void> _shareSummary(String summary) async {
    await Share.share(summary, subject: _l10n.shareSubject);
  }

  Future<void> _copySummary(String summary) async {
    await Clipboard.setData(ClipboardData(text: summary));
    _message(_l10n.cierreCopiado);
  }
}

/// Diálogo de monto cuyo controller vive en el [State].
///
/// Se dispone en [State.dispose], cuando la ruta ya salió del árbol por
/// completo. Disponerlo al completarse el futuro de `showDialog` rompe la
/// animación de salida: el diálogo se sigue reconstruyendo durante el pop
/// y escucha un controller ya dispuesto ("used after disposed").
class _AmountDialog extends StatefulWidget {
  const _AmountDialog({
    required this.title,
    required this.initialValue,
    required this.min,
    required this.currency,
    required this.onSubmit,
  });

  final String title;
  final int initialValue;
  final int min;
  final CurrencyConfig currency;
  final void Function(int value) onSubmit;

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    // Cero inicial como fantasma (hint), no como texto: escribir reemplaza.
    _controller = TextEditingController(
      text: widget.initialValue == 0
          ? ''
          : minorToMajorText(widget.initialValue, widget.currency),
    );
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
    widget.onSubmit(parseAmount(_controller.text, widget.currency) ?? 0);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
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
            labelText: _l10n.montoLabel,
            prefixText: '${widget.currency.symbol} ',
            hintText: minorToMajorText(0, widget.currency),
            hintStyle: TextStyle(color: mutedColor.withValues(alpha: 0.45)),
          ),
          validator: (String? value) {
            final String text = value ?? '';
            final int? parsed =
                text.isEmpty ? 0 : parseAmount(text, widget.currency);
            if (parsed == null || parsed < widget.min || parsed > maxAmount) {
              return _l10n.montoInvalidoRango(
                formatMoney(widget.min, widget.currency),
                formatMoney(maxAmount, widget.currency),
              );
            }
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(_l10n.cancelar),
        ),
        FilledButton(onPressed: _submit, child: Text(_l10n.guardar)),
      ],
    );
  }
}

/// Diálogo de venta/compra con controllers propios del [State] (mismo
/// motivo que [_AmountDialog]: nada se dispone hasta el desmontaje final).
class _NewEntryDialog extends StatefulWidget {
  const _NewEntryDialog({
    required this.kind,
    required this.currency,
    required this.onSubmit,
  });

  final EntryKind kind;
  final CurrencyConfig currency;
  final void Function(int amount, String note) onSubmit;

  @override
  State<_NewEntryDialog> createState() => _NewEntryDialogState();
}

class _NewEntryDialogState extends State<_NewEntryDialog> {
  AppLocalizations get _l10n => AppLocalizations.of(context)!;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final int amount = parseAmount(_amountController.text, widget.currency)!;
    final String note = _noteController.text.trim();
    Navigator.pop(context);
    widget.onSubmit(amount, note);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.kind == EntryKind.sale
            ? _l10n.agregarVenta
            : _l10n.agregarCompra,
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: _amountController,
              autofocus: true,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              inputFormatters: <TextInputFormatter>[
                ThousandsSeparatorFormatter.forConfig(widget.currency),
              ],
              decoration: InputDecoration(
                labelText: _l10n.montoLabel,
                prefixText: '${widget.currency.symbol} ',
                hintText: minorToMajorText(0, widget.currency),
                hintStyle: TextStyle(color: mutedColor.withValues(alpha: 0.45)),
              ),
              validator: (String? value) {
                final int? parsed = parseAmount(value ?? '', widget.currency);
                if (parsed == null || parsed < 1 || parsed > maxAmount) {
                  return _l10n.montoRequerido(formatMoney(1, widget.currency),
                      formatMoney(maxAmount, widget.currency));
                }
                return null;
              },
            ),
            const SizedBox(height: spaceMd),
            TextField(
              controller: _noteController,
              maxLength: 60,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: _l10n.notaOpcional,
                hintText: widget.kind == EntryKind.sale
                    ? _l10n.ventaRapida
                    : _l10n.compraRapida,
                hintStyle: TextStyle(color: mutedColor.withValues(alpha: 0.45)),
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(_l10n.cancelar),
        ),
        FilledButton(onPressed: _submit, child: Text(_l10n.agregar)),
      ],
    );
  }
}
