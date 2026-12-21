// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/shift.dart';
import '../../domain/repositories/shift_storage_repository.dart';
import '../app_theme.dart';
import '../formatting.dart';
import '../widgets/calculator_panel.dart';
import '../widgets/empty_state.dart';
import '../widgets/kpi_card.dart';

const List<String> _tabTitles = <String>[
  'Turno',
  'Movimientos',
  'Calculadora',
  'Cierres',
];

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

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  bool _recovered = false;
  bool _bannerDismissed = false;
  CurrentShift _shift = CurrentShift.empty();
  List<ShiftSnapshot> _history = <ShiftSnapshot>[];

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

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: appSurface,
      ),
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
        backgroundColor: appSurface,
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
  }) async {
    final TextEditingController controller =
        TextEditingController(text: '$initialValue');
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    final int min = allowZero ? 0 : 1;
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: appSurface,
        title: Text(title),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            inputFormatters: <TextInputFormatter>[
              FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: const InputDecoration(
              labelText: 'Monto en pesos',
              prefixText: r'$ ',
            ),
            validator: (String? value) {
              final int? parsed = int.tryParse(value ?? '');
              if (parsed == null || parsed < min || parsed > maxAmountCop) {
                return 'Ingresa un monto válido '
                    '($min a 1.000 millones).';
              }
              return null;
            },
            onFieldSubmitted: (_) {
              if (formKey.currentState!.validate()) {
                onValue(int.parse(controller.text));
                Navigator.pop(ctx);
              }
            },
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                onValue(int.parse(controller.text));
                Navigator.pop(ctx);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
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
    final TextEditingController amountController = TextEditingController();
    final TextEditingController noteController = TextEditingController(
      text: kind == EntryKind.sale ? 'Venta rápida' : 'Compra rápida',
    );
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: appSurface,
        title: Text(
          kind == EntryKind.sale ? 'Agregar venta' : 'Agregar compra',
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                controller: amountController,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                decoration: const InputDecoration(
                  labelText: 'Monto en pesos',
                  prefixText: r'$ ',
                ),
                validator: (String? value) {
                  final int? parsed = int.tryParse(value ?? '');
                  if (parsed == null || parsed < 1 || parsed > maxAmountCop) {
                    return 'Monto requerido (1 a 1.000 millones).';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                maxLength: 60,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Nota (opcional)',
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) {
                return;
              }
              final int amount = int.parse(amountController.text);
              final String note = noteController.text.trim();
              Navigator.pop(ctx);
              _addEntry(
                kind,
                amount,
                note.isEmpty
                    ? (kind == EntryKind.sale
                        ? 'Venta rápida'
                        : 'Compra rápida')
                    : note,
              );
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );
    amountController.dispose();
    noteController.dispose();
  }

  Future<bool> _confirmDelete() async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: appSurface,
        title: const Text('¿Eliminar movimiento?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(_tabTitles[_tab]),
            const Text(
              'Fondo, ventas, compras y conteo COP',
              style: TextStyle(fontSize: 10, color: mutedColor),
            ),
          ],
        ),
        backgroundColor: appBackground,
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (int index) => setState(() => _tab = index),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale),
            label: 'Turno',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Movimientos',
          ),
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'Calculadora',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Cierres',
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, size: 40, color: dangerColor),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: _load, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }

  Widget _buildRecoveredBanner() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: dangerColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.warning_amber_outlined, color: dangerColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Los datos locales del turno estaban dañados o ilegibles. '
              'Se inició un turno vacío para no bloquearte; los cierres '
              'legibles del historial se conservaron.',
              style: const TextStyle(fontSize: 13),
            ),
          ),
          TextButton(onPressed: _load, child: const Text('Reintentar')),
          TextButton(
            onPressed: () => setState(() => _bannerDismissed = true),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  // --- Tab: Turno -------------------------------------------------------- //

  Widget _buildTallyTab() {
    final String varianceTitle = _variance == 0
        ? 'Diferencia · Exacto'
        : _variance > 0
            ? 'Diferencia · Sobra'
            : 'Diferencia · Falta';
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: KpiCard(
                  title: 'Esperado',
                  valueText: copFormat.format(_expected),
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KpiCard(
                  title: 'Contado',
                  valueText: copFormat.format(_counted),
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KpiCard(
                  title: varianceTitle,
                  valueText: copFormat.format(_variance.abs()),
                  color: _variance == 0 ? accentColor : dangerColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _sectionHeader(
            'Fondo inicial',
            trailing: TextButton(
              onPressed: () => _setOpening(0),
              child: const Text('Reiniciar a 0'),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Apertura'),
            subtitle: const Text(
              'Efectivo inicial del turno (opcional, por defecto 0)',
              style: TextStyle(color: mutedColor),
            ),
            trailing: TextButton(
              onPressed: () => _showAmountDialog(
                title: 'Fondo inicial',
                initialValue: _shift.openingFloatCop,
                allowZero: true,
                onValue: _setOpening,
              ),
              child: Text(copFormat.format(_shift.openingFloatCop)),
            ),
          ),
          _sectionHeader('Conteo de billetes'),
          ...denominations.map(_buildDenominationRow),
          const SizedBox(height: 8),
          _moneyRow(
            'Monedas / sencillo',
            _shift.coinsCop,
            () => _showAmountDialog(
              title: 'Monedas y sencillo',
              initialValue: _shift.coinsCop,
              allowZero: true,
              onValue: _setCoins,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _saveClosing,
            icon: const Icon(Icons.save_outlined),
            label: const Text('Guardar cierre de turno'),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: appSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: hairlineBorder),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 70,
            child: Text(
              copFormat.format(denomination),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => _setNoteCount(
              denomination,
              (count - 1).clamp(0, maxNoteCount),
            ),
            icon: const Icon(Icons.remove_circle_outline),
            tooltip: 'Restar billete',
          ),
          SizedBox(
            width: 58,
            child: TextFormField(
              key: ValueKey<String>('count_$denomination-$count'),
              initialValue: '$count',
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: const InputDecoration(
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(vertical: 10, horizontal: 4),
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
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => _setNoteCount(
              denomination,
              (count + 1).clamp(0, maxNoteCount),
            ),
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Sumar billete',
          ),
          const Spacer(),
          Text(
            copFormat.format(denomination * count),
            style: const TextStyle(color: mutedColor, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _moneyRow(String label, int value, VoidCallback onTap) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: TextButton(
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
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _showNewEntryDialog(EntryKind.sale),
                  icon: const Icon(Icons.add),
                  label: const Text('Venta'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showNewEntryDialog(EntryKind.purchase),
                  icon: const Icon(Icons.remove),
                  label: const Text('Compra'),
                ),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          children: <Widget>[
            for (final int value in const <int>[5000, 10000, 20000, 50000])
              ActionChip(
                label: Text('+ ${copFormat.format(value)}'),
                onPressed: () =>
                    _showNewEntryDialog(EntryKind.sale, presetAmountCop: value),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Expanded(
                child: KpiCard(
                  title: 'Ventas',
                  valueText: copFormat.format(_sales),
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 8),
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
    return Dismissible(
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
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(
            isSale ? Icons.arrow_downward : Icons.arrow_upward,
            color: color,
          ),
        ),
        title: Text(entry.note),
        subtitle: Text(
          DateFormat('dd/MM/yyyy · HH:mm', 'es_CO').format(entry.createdAt),
          style: const TextStyle(color: mutedColor),
        ),
        trailing: Text(
          '${isSale ? '+' : '−'} ${copFormat.format(entry.amountCop)}',
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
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
      padding: const EdgeInsets.all(16),
      itemCount: _history.length,
      itemBuilder: (BuildContext context, int index) =>
          _buildClosingCard(_history[index]),
    );
  }

  Widget _buildClosingCard(ShiftSnapshot snapshot) {
    final String summary = formatClosingSummary(snapshot);
    final bool exact = snapshot.varianceCop == 0;
    return Card(
      color: appSurface,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              DateFormat('EEEE d MMM · HH:mm', 'es_CO')
                  .format(snapshot.createdAt),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text('Esperado  ${copFormat.format(snapshot.expectedCop)}'),
            Text('Contado    ${copFormat.format(snapshot.countedCop)}'),
            Text(
              'Diferencia '
              '${exact ? 'Exacto' : copFormat.format(snapshot.varianceCop)}',
              style: TextStyle(color: exact ? accentColor : dangerColor),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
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
