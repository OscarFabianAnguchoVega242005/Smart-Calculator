// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get tabTurno => 'Turno';

  @override
  String get tabMovimientos => 'Movimientos';

  @override
  String get tabCalculadora => 'Calculadora';

  @override
  String get tabCierres => 'Cierres';

  @override
  String get tabAjustes => 'Ajustes';

  @override
  String get appSubtitle => 'Fondo, ventas, compras y conteo de efectivo';

  @override
  String get esperado => 'Esperado';

  @override
  String get contado => 'Contado';

  @override
  String get diferencia => 'Diferencia';

  @override
  String get diferenciaExacto => 'Diferencia · Exacto';

  @override
  String get diferenciaSobra => 'Diferencia · Sobra';

  @override
  String get diferenciaFalta => 'Diferencia · Falta';

  @override
  String get exacto => 'Exacto';

  @override
  String get sobra => 'Sobra';

  @override
  String get falta => 'Falta';

  @override
  String get ventas => 'Ventas';

  @override
  String get compras => 'Compras';

  @override
  String get fondoInicial => 'Base inicial';

  @override
  String get reiniciarCero => 'Reiniciar a 0';

  @override
  String get apertura => 'Apertura';

  @override
  String get aperturaHint =>
      'Efectivo inicial del turno (opcional, por defecto 0)';

  @override
  String get conteoBilletes => 'Conteo de billetes';

  @override
  String get monedasSencillo => 'Efectivo suelto';

  @override
  String get guardarCierre => 'Guardar cierre de turno';

  @override
  String get agregarVenta => 'Agregar venta';

  @override
  String get agregarCompra => 'Agregar compra';

  @override
  String get venta => 'Venta';

  @override
  String get compra => 'Compra';

  @override
  String get ventaRapida => 'Venta rápida';

  @override
  String verDetalleCierre(int count) {
    return 'Ver detalle ($count)';
  }

  @override
  String get compraRapida => 'Compra rápida';

  @override
  String get montoLabel => 'Monto';

  @override
  String get notaOpcional => 'Nota (opcional)';

  @override
  String get guardar => 'Guardar';

  @override
  String get cancelar => 'Cancelar';

  @override
  String get agregar => 'Agregar';

  @override
  String get eliminar => 'Eliminar';

  @override
  String get reintentar => 'Reintentar';

  @override
  String montoInvalidoRango(String min, String max) {
    return 'Ingresa un monto válido ($min a $max).';
  }

  @override
  String montoRequerido(String min, String max) {
    return 'Monto requerido (desde $min hasta $max).';
  }

  @override
  String get valorInvalido => 'Ingresa un valor válido.';

  @override
  String get denominacionDuplicada => 'Esa denominación ya está en la lista.';

  @override
  String get maxBilletes => 'Máximo 100.000 billetes por denominación.';

  @override
  String get ventaAgregada => 'Venta agregada';

  @override
  String get compraAgregada => 'Compra agregada';

  @override
  String get movimientoEliminado => 'Movimiento eliminado';

  @override
  String get cierreGuardado => 'Cierre guardado.';

  @override
  String get cierreEliminado => 'Cierre eliminado.';

  @override
  String get datosEliminados => 'Datos eliminados.';

  @override
  String get monedaActualizada => 'Moneda actualizada.';

  @override
  String get turnoNuevoIniciado => 'Turno nuevo iniciado.';

  @override
  String get cierreCopiado => 'Cierre copiado. Pégalo en WhatsApp.';

  @override
  String get errorGuardarValor =>
      'No se pudo guardar ese valor. Revisa el monto.';

  @override
  String get eliminarMovimientoTitulo => '¿Eliminar movimiento?';

  @override
  String get eliminarMovimientoCuerpo =>
      'Se eliminará este movimiento. Podrás deshacerlo desde el aviso.';

  @override
  String get eliminarCierreTitulo => '¿Eliminar este cierre?';

  @override
  String eliminarCierreCuerpo(String fecha) {
    return 'Se eliminará el cierre del $fecha del historial. Podrás deshacerlo desde el aviso.';
  }

  @override
  String get iniciarTurnoTitulo => '¿Iniciar un turno nuevo?';

  @override
  String get iniciarTurnoCuerpo =>
      'El turno actual se reiniciará con el efectivo contado del cierre como fondo inicial. El cierre guardado permanece en el historial.';

  @override
  String get iniciar => 'Iniciar';

  @override
  String get nuevoTurno => 'Nuevo turno';

  @override
  String get compartir => 'Compartir';

  @override
  String get copiar => 'Copiar';

  @override
  String get errorCarga =>
      'No pudimos cargar el turno. Comprueba el almacenamiento e inténtalo otra vez.';

  @override
  String get bannerRecuperado =>
      'Los datos locales del turno estaban dañados o ilegibles. Se inició un turno vacío para no bloquearte; los cierres legibles del historial se conservaron.';

  @override
  String get entendido => 'Entendido';

  @override
  String get sinMovimientos =>
      'Aún no hay movimientos. Agrega la primera venta o compra.';

  @override
  String get sinCierres => 'Aquí aparecerán tus cierres guardados.';

  @override
  String get tocaNumeros => 'Toca los números para calcular';

  @override
  String get agregarComoVenta => 'Agregar como venta';

  @override
  String get agregarComoCompra => 'Agregar como compra';

  @override
  String get usarComoFondo => 'Usar como fondo inicial';

  @override
  String get divCero => 'No se puede dividir por cero';

  @override
  String get resultadoFueraRango => 'Resultado fuera de rango';

  @override
  String get datosDispositivo => 'DATOS EN ESTE DISPOSITIVO';

  @override
  String get movimientosTurnoActual => 'Movimientos del turno actual';

  @override
  String get cierresGuardados => 'Cierres guardados';

  @override
  String get monedaSeccion => 'MONEDA';

  @override
  String get moneda => 'Moneda';

  @override
  String get cambiar => 'Cambiar';

  @override
  String get billetesYMonedas => 'Billetes y monedas que cuentas';

  @override
  String get agregarDenominacion => 'Agregar denominación';

  @override
  String get quitarDenominacion => 'Quitar denominación';

  @override
  String get valorDenominacion => 'Valor del billete o moneda';

  @override
  String get seleccionarMoneda => 'Seleccionar moneda';

  @override
  String decimalesCuenta(int count) {
    return '$count decimales';
  }

  @override
  String get cambiarMonedaTitulo => '¿Cambiar de moneda?';

  @override
  String get cambiarMonedaCuerpo =>
      'El turno actual se reinicia en la nueva moneda: se borran el fondo inicial, los movimientos y el conteo. Los cierres guardados se conservan en su moneda original.';

  @override
  String get cambiarMonedaBoton => 'Cambiar moneda';

  @override
  String get actualizacionesSeccion => 'ACTUALIZACIONES';

  @override
  String get versionActual => 'Versión actual';

  @override
  String get buscarActualizaciones => 'Buscar actualizaciones';

  @override
  String hayVersionNueva(String version) {
    return 'Hay una versión nueva disponible: $version';
  }

  @override
  String estasAlDia(String version) {
    return 'Estás al día. Versión $version';
  }

  @override
  String get noComprobar =>
      'No se pudo comprobar. Revisa tu conexión a internet.';

  @override
  String get eliminarDatosSeccion => 'ELIMINAR DATOS';

  @override
  String get eliminarTodosTitulo => 'Eliminar todos los datos';

  @override
  String get eliminarTodosCuerpo =>
      'Borra el turno abierto y todos los cierres guardados de este dispositivo. Sin cuenta ni copia en la nube: no se puede deshacer.';

  @override
  String get eliminarTodo => 'Eliminar todo';

  @override
  String get eliminarTodosConfirmTitulo => '¿Eliminar todos los datos?';

  @override
  String eliminarTodosConfirmCuerpo(int entries, int closings) {
    return 'Se borrarán el fondo inicial, los $entries movimientos del turno, el conteo de billetes y monedas, y los $closings cierres guardados. Esta acción no se puede deshacer.';
  }

  @override
  String versionDisponibleTitulo(String name, String version) {
    return '$name $version disponible';
  }

  @override
  String tienesVersion(String actual) {
    return 'Tienes la versión $actual.';
  }

  @override
  String get instalaAquiTexto =>
      'Se descargará aquí mismo y luego solo tienes que tocar \"Instalar\". Tus datos se conservan.';

  @override
  String get abrePaginaTexto =>
      'Se abrirá la página de descarga: baja el APK e instálalo encima de la app actual. Tus datos se conservan.';

  @override
  String get masTarde => 'Más tarde';

  @override
  String get descargar => 'Descargar';

  @override
  String get permisoTitulo => 'Un permiso, solo esta vez';

  @override
  String get permisoCuerpo =>
      'Android te pedirá permitir que Smart Calculator instale actualizaciones. Activa \"Permitir desde esta fuente\" y vuelve con el botón atrás.';

  @override
  String get continuar => 'Continuar';

  @override
  String get sinPermisoAviso =>
      'Sin ese permiso no se puede instalar. Vuelve a tocar Descargar cuando quieras.';

  @override
  String get noPudoInstalarTitulo => 'No se pudo instalar desde aquí';

  @override
  String get noPudoInstalarCuerpo =>
      'Puedes descargarla desde la página de Smart Calculator.';

  @override
  String get abrirPagina => 'Abrir página';

  @override
  String get cerrar => 'Cerrar';

  @override
  String noAbrirPagina(String url) {
    return 'No se pudo abrir $url';
  }

  @override
  String descargandoTitulo(String name, String version) {
    return 'Descargando $name $version';
  }

  @override
  String get noPudoDescargar => 'No se pudo descargar';

  @override
  String get descargaCortada =>
      'Se cortó la descarga. Revisa tu conexión a internet.';

  @override
  String get archivoInvalido => 'El archivo descargado no es válido.';

  @override
  String get verificandoArchivo => 'Verificando el archivo…';

  @override
  String progresoDescarga(String got, String total) {
    return '$got de $total MB';
  }

  @override
  String progresoSoloRecibido(String got) {
    return '$got MB';
  }

  @override
  String get firmaDistintaCuerpo =>
      'Esta versión debe instalarse de nuevo desde cero. Antes de desinstalar, comparte tus cierres (Cierres → Compartir). Al desinstalar se borran los datos del turno.';

  @override
  String get resumenTitulo => '*CIERRE DE TURNO · Smart Calculator*';

  @override
  String resumenFondo(String amount) {
    return 'Base inicial: $amount';
  }

  @override
  String resumenVentas(String amount) {
    return 'Ventas: $amount';
  }

  @override
  String resumenCompras(String amount) {
    return 'Compras: $amount';
  }

  @override
  String resumenEsperado(String amount) {
    return 'Efectivo esperado: $amount';
  }

  @override
  String resumenContado(String amount) {
    return 'Efectivo contado: $amount';
  }

  @override
  String resumenDiferencia(String value) {
    return 'Diferencia: $value';
  }

  @override
  String get resumenBilletes => 'Billetes:';

  @override
  String get resumenSinBilletes => '• Sin billetes contados';

  @override
  String resumenMonedas(String amount) {
    return 'Monedas/sencillo: $amount';
  }

  @override
  String get restarBillete => 'Restar billete';

  @override
  String get sumarBillete => 'Sumar billete';

  @override
  String get eliminarCierreTooltip => 'Eliminar cierre';

  @override
  String get calculadoraVenta => 'Calculadora · venta';

  @override
  String get calculadoraCompra => 'Calculadora · compra';

  @override
  String get shareSubject => 'Cierre de turno · Smart Calculator';

  @override
  String get montoSuelto => 'Monto suelto';

  @override
  String get conteoExcluyenteHint =>
      'Si escribes un monto aquí, el conteo de billetes se borra (y al revés: contar billetes pone este monto en cero).';

  @override
  String get firmaDisenadoPor => 'Diseñado por ';

  @override
  String get firmaNombre => 'DevPro Solutions';

  @override
  String get firmaCompleta => 'Diseñado por DevPro Solutions';

  @override
  String get deshacer => 'Deshacer';

  @override
  String get copiaSeguridadSeccion => 'COPIA DE SEGURIDAD';

  @override
  String get exportarCopia => 'Exportar copia';

  @override
  String get importarCopia => 'Importar copia';

  @override
  String get importar => 'Importar';

  @override
  String get importarCopiaTitulo => 'Importar copia de seguridad';

  @override
  String get importarCopiaHint =>
      'Pega aquí el contenido de una copia exportada. Reemplaza el turno e historial actuales.';

  @override
  String get copiaImportada => 'Copia importada.';

  @override
  String get copiaInvalida => 'La copia pegada no es válida.';

  @override
  String get copiaAsunto => 'Copia de seguridad Smart Calculator';

  @override
  String get compartirImagen => 'Compartir imagen';

  @override
  String get turnoViejoCuerpo =>
      'Este turno lleva abierto desde días anteriores.';

  @override
  String get cerrarYAbrirNuevo => 'Cerrar y abrir nuevo';

  @override
  String get revisarTurno => 'Revisar turno';

  @override
  String get copiaSeguridadCuerpo =>
      'Guarda el turno, el conteo y todos los cierres en un archivo JSON para conservarlos fuera de la app o moverlos a otro teléfono.';
}
