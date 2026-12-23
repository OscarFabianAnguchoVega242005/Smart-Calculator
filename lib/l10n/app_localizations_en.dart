// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get tabTurno => 'Shift';

  @override
  String get tabMovimientos => 'Movements';

  @override
  String get tabCalculadora => 'Calculator';

  @override
  String get tabCierres => 'Closings';

  @override
  String get tabAjustes => 'Settings';

  @override
  String get appSubtitle => 'Float, sales, purchases and cash count';

  @override
  String get esperado => 'Expected';

  @override
  String get contado => 'Counted';

  @override
  String get diferencia => 'Difference';

  @override
  String get diferenciaExacto => 'Difference · Exact';

  @override
  String get diferenciaSobra => 'Difference · Over';

  @override
  String get diferenciaFalta => 'Difference · Short';

  @override
  String get exacto => 'Exact';

  @override
  String get sobra => 'Over';

  @override
  String get falta => 'Short';

  @override
  String get ventas => 'Sales';

  @override
  String get compras => 'Purchases';

  @override
  String get fondoInicial => 'Opening float';

  @override
  String get reiniciarCero => 'Reset to 0';

  @override
  String get apertura => 'Opening';

  @override
  String get aperturaHint => 'Opening float (optional, defaults to 0)';

  @override
  String get conteoBilletes => 'Bill count';

  @override
  String get monedasSencillo => 'Loose cash';

  @override
  String get guardarCierre => 'Save shift closing';

  @override
  String get agregarVenta => 'Add sale';

  @override
  String get agregarCompra => 'Add purchase';

  @override
  String get venta => 'Sale';

  @override
  String get compra => 'Purchase';

  @override
  String get ventaRapida => 'Quick sale';

  @override
  String verDetalleCierre(int count) {
    return 'View details ($count)';
  }

  @override
  String get compraRapida => 'Quick purchase';

  @override
  String get montoLabel => 'Amount';

  @override
  String get notaOpcional => 'Note (optional)';

  @override
  String get guardar => 'Save';

  @override
  String get cancelar => 'Cancel';

  @override
  String get agregar => 'Add';

  @override
  String get eliminar => 'Delete';

  @override
  String get reintentar => 'Retry';

  @override
  String montoInvalidoRango(String min, String max) {
    return 'Enter a valid amount ($min to $max).';
  }

  @override
  String montoRequerido(String min, String max) {
    return 'Amount required (from $min to $max).';
  }

  @override
  String get valorInvalido => 'Enter a valid value.';

  @override
  String get denominacionDuplicada =>
      'That denomination is already in the list.';

  @override
  String get maxBilletes => 'Maximum 100,000 notes per denomination.';

  @override
  String get ventaAgregada => 'Sale added';

  @override
  String get compraAgregada => 'Purchase added';

  @override
  String get movimientoEliminado => 'Entry deleted';

  @override
  String get cierreGuardado => 'Closing saved.';

  @override
  String get cierreEliminado => 'Closing deleted.';

  @override
  String get datosEliminados => 'Data deleted.';

  @override
  String get monedaActualizada => 'Currency updated.';

  @override
  String get turnoNuevoIniciado => 'New shift started.';

  @override
  String get cierreCopiado => 'Closing copied. Paste it in WhatsApp.';

  @override
  String get errorGuardarValor =>
      'That value could not be saved. Check the amount.';

  @override
  String get eliminarMovimientoTitulo => 'Delete entry?';

  @override
  String get eliminarMovimientoCuerpo =>
      'This entry will be deleted. You can undo it from the notice.';

  @override
  String get eliminarCierreTitulo => 'Delete this closing?';

  @override
  String eliminarCierreCuerpo(String fecha) {
    return 'The closing from $fecha will be removed from history. You can undo it from the notice.';
  }

  @override
  String get iniciarTurnoTitulo => 'Start a new shift?';

  @override
  String get iniciarTurnoCuerpo =>
      'The current shift will restart with the counted cash from the closing as opening float. The saved closing stays in history.';

  @override
  String get iniciar => 'Start';

  @override
  String get nuevoTurno => 'New shift';

  @override
  String get compartir => 'Share';

  @override
  String get copiar => 'Copy';

  @override
  String get errorCarga =>
      'We could not load the shift. Check the storage and try again.';

  @override
  String get bannerRecuperado =>
      'The local shift data was damaged or unreadable. An empty shift was started so you are not blocked; readable closings in history were kept.';

  @override
  String get entendido => 'Got it';

  @override
  String get sinMovimientos =>
      'No entries yet. Add the first sale or purchase.';

  @override
  String get sinCierres => 'Your saved closings will appear here.';

  @override
  String get tocaNumeros => 'Tap the numbers to calculate';

  @override
  String get agregarComoVenta => 'Add as sale';

  @override
  String get agregarComoCompra => 'Add as purchase';

  @override
  String get usarComoFondo => 'Use as opening float';

  @override
  String get divCero => 'Cannot divide by zero';

  @override
  String get resultadoFueraRango => 'Result out of range';

  @override
  String get datosDispositivo => 'DATA ON THIS DEVICE';

  @override
  String get movimientosTurnoActual => 'Entries in current shift';

  @override
  String get cierresGuardados => 'Saved closings';

  @override
  String get monedaSeccion => 'CURRENCY';

  @override
  String get moneda => 'Currency';

  @override
  String get cambiar => 'Change';

  @override
  String get billetesYMonedas => 'Notes and coins you count';

  @override
  String get agregarDenominacion => 'Add denomination';

  @override
  String get quitarDenominacion => 'Remove denomination';

  @override
  String get valorDenominacion => 'Note or coin value';

  @override
  String get seleccionarMoneda => 'Select currency';

  @override
  String decimalesCuenta(int count) {
    return '$count decimal places';
  }

  @override
  String get cambiarMonedaTitulo => 'Change currency?';

  @override
  String get cambiarMonedaCuerpo =>
      'The current shift restarts in the new currency: opening float, entries and count are cleared. Saved closings keep their original currency.';

  @override
  String get cambiarMonedaBoton => 'Change currency';

  @override
  String get actualizacionesSeccion => 'UPDATES';

  @override
  String get versionActual => 'Current version';

  @override
  String get buscarActualizaciones => 'Check for updates';

  @override
  String hayVersionNueva(String version) {
    return 'A new version is available: $version';
  }

  @override
  String estasAlDia(String version) {
    return 'You are up to date. Version $version';
  }

  @override
  String get noComprobar => 'Could not check. Check your internet connection.';

  @override
  String get eliminarDatosSeccion => 'DELETE DATA';

  @override
  String get eliminarTodosTitulo => 'Delete all data';

  @override
  String get eliminarTodosCuerpo =>
      'Deletes the open shift and all saved closings on this device. No account or cloud copy: it cannot be undone.';

  @override
  String get eliminarTodo => 'Delete everything';

  @override
  String get eliminarTodosConfirmTitulo => 'Delete all data?';

  @override
  String eliminarTodosConfirmCuerpo(int entries, int closings) {
    return 'The opening float, the $entries shift entries, the note and coin count, and the $closings saved closings will be deleted. This action cannot be undone.';
  }

  @override
  String versionDisponibleTitulo(String name, String version) {
    return '$name $version available';
  }

  @override
  String tienesVersion(String actual) {
    return 'You have version $actual.';
  }

  @override
  String get instalaAquiTexto =>
      'It will download right here and then you just tap \"Install\". Your data is kept.';

  @override
  String get abrePaginaTexto =>
      'The download page will open: download the APK and install it over the current app. Your data is kept.';

  @override
  String get masTarde => 'Later';

  @override
  String get descargar => 'Download';

  @override
  String get permisoTitulo => 'One permission, just this once';

  @override
  String get permisoCuerpo =>
      'Android will ask you to allow Smart Calculator to install updates. Turn on \"Allow from this source\" and come back with the back button.';

  @override
  String get continuar => 'Continue';

  @override
  String get sinPermisoAviso =>
      'Without that permission it cannot install. Tap Download again whenever you want.';

  @override
  String get noPudoInstalarTitulo => 'Could not install from here';

  @override
  String get noPudoInstalarCuerpo =>
      'You can download it from the Smart Calculator page.';

  @override
  String get abrirPagina => 'Open page';

  @override
  String get cerrar => 'Close';

  @override
  String noAbrirPagina(String url) {
    return 'Could not open $url';
  }

  @override
  String descargandoTitulo(String name, String version) {
    return 'Downloading $name $version';
  }

  @override
  String get noPudoDescargar => 'Download failed';

  @override
  String get descargaCortada =>
      'The download was cut off. Check your internet connection.';

  @override
  String get archivoInvalido => 'The downloaded file is not valid.';

  @override
  String get verificandoArchivo => 'Verifying the file…';

  @override
  String progresoDescarga(String got, String total) {
    return '$got of $total MB';
  }

  @override
  String progresoSoloRecibido(String got) {
    return '$got MB';
  }

  @override
  String get firmaDistintaCuerpo =>
      'This version must be installed from scratch. Before uninstalling, share your closings (Closings → Share). Uninstalling deletes the shift data.';

  @override
  String get resumenTitulo => '*SHIFT CLOSING · Smart Calculator*';

  @override
  String resumenFondo(String amount) {
    return 'Opening float: $amount';
  }

  @override
  String resumenVentas(String amount) {
    return 'Sales: $amount';
  }

  @override
  String resumenCompras(String amount) {
    return 'Purchases: $amount';
  }

  @override
  String resumenEsperado(String amount) {
    return 'Expected cash: $amount';
  }

  @override
  String resumenContado(String amount) {
    return 'Counted cash: $amount';
  }

  @override
  String resumenDiferencia(String value) {
    return 'Difference: $value';
  }

  @override
  String get resumenBilletes => 'Notes:';

  @override
  String get resumenSinBilletes => '• No notes counted';

  @override
  String resumenMonedas(String amount) {
    return 'Loose coins/change: $amount';
  }

  @override
  String get restarBillete => 'Remove note';

  @override
  String get sumarBillete => 'Add note';

  @override
  String get eliminarCierreTooltip => 'Delete closing';

  @override
  String get calculadoraVenta => 'Calculator · sale';

  @override
  String get calculadoraCompra => 'Calculator · purchase';

  @override
  String get shareSubject => 'Shift closing · Smart Calculator';

  @override
  String get montoSuelto => 'Loose amount';

  @override
  String get conteoExcluyenteHint =>
      'If you enter an amount here, the bill count is cleared (and counting bills zeroes this amount).';

  @override
  String get firmaDisenadoPor => 'Designed by ';

  @override
  String get firmaNombre => 'DevPro Solutions';

  @override
  String get firmaCompleta => 'Designed by DevPro Solutions';

  @override
  String get deshacer => 'Undo';

  @override
  String get copiaSeguridadSeccion => 'BACKUP';

  @override
  String get exportarCopia => 'Export backup';

  @override
  String get importarCopia => 'Import backup';

  @override
  String get importar => 'Import';

  @override
  String get importarCopiaTitulo => 'Import backup';

  @override
  String get importarCopiaHint =>
      'Paste an exported backup here. It replaces the current shift and history.';

  @override
  String get copiaImportada => 'Backup imported.';

  @override
  String get copiaInvalida => 'The pasted backup is not valid.';

  @override
  String get copiaAsunto => 'Smart Calculator backup';

  @override
  String get compartirImagen => 'Share image';

  @override
  String get turnoViejoCuerpo =>
      'This shift has been open since a previous day.';

  @override
  String get cerrarYAbrirNuevo => 'Close and start new';

  @override
  String get revisarTurno => 'Review shift';

  @override
  String get copiaSeguridadCuerpo =>
      'Saves your shift, count and all closings to a JSON file to keep outside the app or move to another phone.';
}
