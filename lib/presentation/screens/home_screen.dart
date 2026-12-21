// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/shift.dart';
import '../../domain/repositories/shift_storage_repository.dart';
import '../../services/actualizaciones.dart';
import '../app_theme.dart';
import '../formatting.dart';
import '../widgets/calculator_panel.dart';
import '../widgets/empty_state.dart';
import '../widgets/kpi_card.dart';
import 'settings_screen.dart';
import '../widgets/shift_summary_card.dart';

const List<String> _tabTitles = <String>[
  'Turno',
  'Movimientos',
  'Calculadora',
  'Cierres',
];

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
  Timer? _timerActualizaciones;

  ShiftStorageRepository get _repo => widget.repository;

  int get _sales => _shift.salesCop;
  int get _purchases => _shift.purchasesCop;
  int get _expected => _shift.expectedCop;
  int get _counted => _shift.countedCop;
  int get _variance => _shift.varianceCop;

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
    super.dispose();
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
        _recovered = result.recoveredFromCorruption;
        if (result.recoveredFromCorruption) {
          _bannerDismissed = false;
        }
        _error = null;
      });
    } on ShiftStorageException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'No pudimos cargar el turno. Comprueba el almacenamiento '
                  'e inténtalo otra vez.',
        );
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
      if (successMessage != null) {
        _message(successMessage);
      }
    } on ArgumentError catch (e) {
      _message('${e.message}');
    } on ShiftStorageException catch (e) {
      _message(e.message);
    } catch (_) {
      _message('No se pudo guardar ese valor. Revisa el monto.');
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
          await _repo.addEntry(kind: kind, amountCop: amount, note: note);
        },
        successMessage:
            kind == EntryKind.sale ? 'Venta agregada' : 'Compra agregada',
      );

  Future<void> _deleteEntry(int id) => _runMutation(
        () => _repo.deleteEntry(id),
        successMessage: 'Movimiento eliminado',
      );

  Future<void> _deleteClosing(ShiftSnapshot snapshot) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('¿Eliminar este cierre?'),
        content: Text(
          'Se eliminará el cierre del '
          '${DateFormat('dd/MM/yyyy · HH:mm', 'es_CO').format(snapshot.createdAt)} '
          'del historial. Esta acción no se puede deshacer.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: dangerColor),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await _runMutation(
      () => _repo.deleteClosing(snapshot.id),
      successMessage: 'Cierre eliminado.',
    );
  }

  Future<void> _clearAllData() => _runMutation(
        () => _repo.clearAllData(),
        successMessage: 'Datos eliminados.',
      );

  /// Botón de actualizaciones del AppBar: con versión pendiente abre el
  /// diálogo; sin ella hace revisión manual y avisa el resultado.
  Future<void> _onUpdateButtonPressed() async {
    final VersionPublicada? pendiente = Actualizaciones.pendiente.value;
    if (pendiente != null) {
      await Actualizaciones.mostrarDialogo(context, pendiente);
      return;
    }
    final VersionPublicada? ultima = await Actualizaciones.ultimaPublicada();
    if (!mounted) {
      return;
    }
    if (ultima == null) {
      _message('No se pudo comprobar. Revisa tu conexión a internet.');
      return;
    }
    final String actual = await Actualizaciones.versionActual();
    if (!mounted) {
      return;
    }
    if (Actualizaciones.comparar(ultima.version, actual) > 0) {
      Actualizaciones.pendiente.value = ultima;
      await Actualizaciones.mostrarDialogo(context, ultima);
    } else {
      _message('Estás al día. Versión $actual');
    }
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => SettingsScreen(
          currentEntriesCount: _shift.entries.length,
          closingsCount: _history.length,
          onClearAllData: _clearAllData,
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
      () => _repo.saveClosing(snapshot),
      successMessage: 'Cierre guardado.',
    );
  }

  Future<void> _startFresh(ShiftSnapshot snapshot) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('¿Iniciar un turno nuevo?'),
        content: const Text(
          'El turno actual se reiniciará con el efectivo contado del '
          'cierre como fondo inicial. El cierre guardado permanece en '
          'el historial.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Iniciar'),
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
          newOpeningFloatCop: snapshot.countedCop,
        );
      },
      successMessage: 'Turno nuevo iniciado.',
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
        onSubmit: onValue,
      ),
    );
  }

  Future<void> _showNewEntryDialog(
    EntryKind kind, {
    int? presetAmountCop,
  }) async {
    if (presetAmountCop != null) {
      await _addEntry(
        kind,
        presetAmountCop,
        kind == EntryKind.sale ? 'Venta rápida' : 'Compra rápida',
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => _NewEntryDialog(
        kind: kind,
        onSubmit: (int amount, String note) {
          _addEntry(
            kind,
            amount,
            note.isEmpty
                ? (kind == EntryKind.sale ? 'Venta rápida' : 'Compra rápida')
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
        title: const Text('¿Eliminar movimiento?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: dangerColor),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // --- Build ------------------------------------------------------------- //

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: spaceLg,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _tabTitles[_tab],
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 2),
            const Text(
              'Fondo, ventas, compras y conteo COP',
              style: TextStyle(fontSize: 12, color: mutedColor),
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
                tooltip: 'Buscar actualizaciones',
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
            tooltip: 'Ajustes',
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
          destinations: const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.point_of_sale_outlined),
              selectedIcon: Icon(Icons.point_of_sale, color: accentColor),
              label: 'Turno',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long, color: accentColor),
              label: 'Movimientos',
            ),
            NavigationDestination(
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(Icons.calculate, color: accentColor),
              label: 'Calculadora',
            ),
            NavigationDestination(
              icon: Icon(Icons.history),
              selectedIcon: Icon(Icons.history, color: accentColor),
              label: 'Cierres',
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
            FilledButton(onPressed: _load, child: const Text('Reintentar')),
          ],
        ),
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
              const Expanded(
                child: Text(
                  'Los datos locales del turno estaban dañados o ilegibles. '
                  'Se inició un turno vacío para no bloquearte; los cierres '
                  'legibles del historial se conservaron.',
                  style: TextStyle(fontSize: 13, height: 1.35),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: spaceXs,
              children: <Widget>[
                TextButton(onPressed: _load, child: const Text('Reintentar')),
                TextButton(
                  onPressed: () => setState(() => _bannerDismissed = true),
                  child: const Text('Entendido'),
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
            expectedCop: _expected,
            countedCop: _counted,
            varianceCop: _variance,
          ),
          const SizedBox(height: spaceMd),
          _sectionHeader(
            'Fondo inicial',
            trailing: TextButton(
              onPressed: () => _setOpening(0),
              child: const Text('Reiniciar a 0'),
            ),
          ),
          Card(
            child: ListTile(
              title: const Text('Apertura'),
              subtitle: const Padding(
                padding: EdgeInsets.only(top: spaceXs),
                child: Text(
                  'Efectivo inicial del turno (opcional, por defecto 0)',
                  style: TextStyle(color: mutedColor, fontSize: 12),
                ),
              ),
              trailing: OutlinedButton(
                onPressed: () => _showAmountDialog(
                  title: 'Fondo inicial',
                  initialValue: _shift.openingFloatCop,
                  allowZero: true,
                  onValue: _setOpening,
                ),
                child: Text(copFormat.format(_shift.openingFloatCop)),
              ),
            ),
          ),
          _sectionHeader('Conteo de billetes'),
          ...denominations.map(_buildDenominationRow),
          const SizedBox(height: spaceXs),
          Card(
            child: _moneyRow(
              'Monedas / sencillo',
              _shift.coinsCop,
              () => _showAmountDialog(
                title: 'Monedas y sencillo',
                initialValue: _shift.coinsCop,
                allowZero: true,
                onValue: _setCoins,
              ),
            ),
          ),
          const SizedBox(height: spaceXl),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
            ),
            onPressed: _saveClosing,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Guardar cierre de turno'),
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
                copFormat.format(denomination),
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
            onPressed: () => _setNoteCount(
              denomination,
              (count - 1).clamp(0, maxNoteCount),
            ),
            icon: const Icon(Icons.remove_circle_outline),
            tooltip: 'Restar billete',
          ),
          SizedBox(
            width: 60,
            height: minTouch,
            child: TextFormField(
              key: ValueKey<String>('count_$denomination-$count'),
              initialValue: '$count',
              textAlign: TextAlign.center,
              textAlignVertical: TextAlignVertical.center,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: const InputDecoration(
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(vertical: 14, horizontal: 4),
              ),
              onFieldSubmitted: (String value) {
                final int parsed = int.tryParse(value) ?? 0;
                if (parsed < 0 || parsed > maxNoteCount) {
                  _message('Máximo 100.000 billetes por denominación.');
                  return;
                }
                _setNoteCount(denomination, parsed);
              },
            ),
          ),
          IconButton(
            constraints:
                const BoxConstraints(minWidth: minTouch, minHeight: minTouch),
            onPressed: () => _setNoteCount(
              denomination,
              (count + 1).clamp(0, maxNoteCount),
            ),
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Sumar billete',
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                copFormat.format(denomination * count),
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

  Widget _moneyRow(String label, int value, VoidCallback onTap) {
    return ListTile(
      title: Text(label),
      trailing: OutlinedButton(
        onPressed: onTap,
        child: Text(copFormat.format(value)),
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
                  label: const Text('Venta'),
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
                  label: const Text('Compra'),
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
                    label: Text('+ ${copFormat.format(value)}'),
                    onPressed: () => _showNewEntryDialog(
                      EntryKind.sale,
                      presetAmountCop: value,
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
                  title: 'Ventas',
                  valueText: copFormat.format(_sales),
                  color: accentColor,
                ),
              ),
              const SizedBox(width: spaceSm),
              Expanded(
                child: KpiCard(
                  title: 'Compras',
                  valueText: copFormat.format(_purchases),
                  color: purchaseColor,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: entries.isEmpty
              ? const EmptyState(
                  message: 'Aún no hay movimientos. Agrega la primera venta '
                      'o compra.',
                )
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
          onDismissed: (_) => _deleteEntry(entry.id),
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
                DateFormat('dd/MM/yyyy · HH:mm', 'es_CO')
                    .format(entry.createdAt),
                style: const TextStyle(color: mutedColor, fontSize: 12),
              ),
              trailing: Text(
                '${isSale ? '+' : '−'} ${copFormat.format(entry.amountCop)}',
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
      onTransfer: (EntryKind kind, int amountCop) => _addEntry(
        kind,
        amountCop,
        kind == EntryKind.sale ? 'Calculadora · venta' : 'Calculadora · compra',
      ),
      onOpening: _setOpening,
    );
  }

  // --- Tab: Cierres ------------------------------------------------------ //

  Widget _buildHistoryTab() {
    if (_history.isEmpty) {
      return const EmptyState(
        message: 'Aquí aparecerán tus cierres guardados.',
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
            ? 'Exacto'
            : variance > 0
                ? 'Sobra'
                : 'Falta',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildClosingCard(ShiftSnapshot snapshot) {
    final String summary = formatClosingSummary(snapshot);
    final bool exact = snapshot.varianceCop == 0;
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
                    DateFormat('EEEE d MMM · HH:mm', 'es_CO')
                        .format(snapshot.createdAt),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: spaceSm),
                _varianceChip(snapshot.varianceCop),
                const SizedBox(width: spaceXs),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: minTouch,
                    minHeight: minTouch,
                  ),
                  onPressed: () => _deleteClosing(snapshot),
                  icon: const Icon(Icons.delete_outline),
                  color: dangerColor,
                  tooltip: 'Eliminar cierre',
                ),
              ],
            ),
            const SizedBox(height: spaceSm),
            const Divider(),
            const SizedBox(height: spaceSm),
            row('Esperado', copFormat.format(snapshot.expectedCop)),
            row('Contado', copFormat.format(snapshot.countedCop)),
            row(
              'Diferencia',
              exact ? 'Exacto' : copFormat.format(snapshot.varianceCop),
              color: varianceColor,
              bold: true,
            ),
            const SizedBox(height: spaceMd),
            Wrap(
              spacing: spaceSm,
              runSpacing: spaceSm,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () => _shareSummary(summary),
                  icon: const Icon(Icons.share),
                  label: const Text('Compartir'),
                ),
                TextButton.icon(
                  onPressed: () => _copySummary(summary),
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copiar'),
                ),
                TextButton(
                  onPressed: () => _startFresh(snapshot),
                  child: const Text('Nuevo turno'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _shareSummary(String summary) async {
    await Share.share(summary, subject: 'Cierre de turno · Smart Calculator');
  }

  Future<void> _copySummary(String summary) async {
    await Clipboard.setData(ClipboardData(text: summary));
    _message('Cierre copiado. Pégalo en WhatsApp.');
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
    required this.onSubmit,
  });

  final String title;
  final int initialValue;
  final int min;
  final void Function(int value) onSubmit;

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: formatThousands(widget.initialValue),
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
    widget.onSubmit(parseThousands(_controller.text)!);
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
          inputFormatters: const <TextInputFormatter>[
            ThousandsSeparatorFormatter(),
          ],
          decoration: const InputDecoration(
            labelText: 'Monto en pesos',
            prefixText: r'$ ',
          ),
          validator: (String? value) {
            final int? parsed = parseThousands(value ?? '');
            if (parsed == null ||
                parsed < widget.min ||
                parsed > maxAmountCop) {
              return 'Ingresa un monto válido '
                  '(${widget.min} a 1.000 millones).';
            }
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }
}

/// Diálogo de venta/compra con controllers propios del [State] (mismo
/// motivo que [_AmountDialog]: nada se dispone hasta el desmontaje final).
class _NewEntryDialog extends StatefulWidget {
  const _NewEntryDialog({required this.kind, required this.onSubmit});

  final EntryKind kind;
  final void Function(int amountCop, String note) onSubmit;

  @override
  State<_NewEntryDialog> createState() => _NewEntryDialogState();
}

class _NewEntryDialogState extends State<_NewEntryDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _noteController = TextEditingController(
      text: widget.kind == EntryKind.sale ? 'Venta rápida' : 'Compra rápida',
    );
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
    final int amount = parseThousands(_amountController.text)!;
    final String note = _noteController.text.trim();
    Navigator.pop(context);
    widget.onSubmit(amount, note);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.kind == EntryKind.sale ? 'Agregar venta' : 'Agregar compra',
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
              inputFormatters: const <TextInputFormatter>[
                ThousandsSeparatorFormatter(),
              ],
              decoration: const InputDecoration(
                labelText: 'Monto en pesos',
                prefixText: r'$ ',
              ),
              validator: (String? value) {
                final int? parsed = parseThousands(value ?? '');
                if (parsed == null || parsed < 1 || parsed > maxAmountCop) {
                  return 'Monto requerido (1 a 1.000 millones).';
                }
                return null;
              },
            ),
            const SizedBox(height: spaceMd),
            TextField(
              controller: _noteController,
              maxLength: 60,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Nota (opcional)'),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Agregar')),
      ],
    );
  }
}
