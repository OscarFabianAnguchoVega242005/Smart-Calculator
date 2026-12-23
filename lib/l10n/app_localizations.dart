import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('es'),
    Locale('en')
  ];

  /// No description provided for @tabTurno.
  ///
  /// In es, this message translates to:
  /// **'Turno'**
  String get tabTurno;

  /// No description provided for @tabMovimientos.
  ///
  /// In es, this message translates to:
  /// **'Movimientos'**
  String get tabMovimientos;

  /// No description provided for @tabCalculadora.
  ///
  /// In es, this message translates to:
  /// **'Calculadora'**
  String get tabCalculadora;

  /// No description provided for @tabCierres.
  ///
  /// In es, this message translates to:
  /// **'Cierres'**
  String get tabCierres;

  /// No description provided for @tabAjustes.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get tabAjustes;

  /// No description provided for @appSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Fondo, ventas, compras y conteo de efectivo'**
  String get appSubtitle;

  /// No description provided for @esperado.
  ///
  /// In es, this message translates to:
  /// **'Esperado'**
  String get esperado;

  /// No description provided for @contado.
  ///
  /// In es, this message translates to:
  /// **'Contado'**
  String get contado;

  /// No description provided for @diferencia.
  ///
  /// In es, this message translates to:
  /// **'Diferencia'**
  String get diferencia;

  /// No description provided for @diferenciaExacto.
  ///
  /// In es, this message translates to:
  /// **'Diferencia · Exacto'**
  String get diferenciaExacto;

  /// No description provided for @diferenciaSobra.
  ///
  /// In es, this message translates to:
  /// **'Diferencia · Sobra'**
  String get diferenciaSobra;

  /// No description provided for @diferenciaFalta.
  ///
  /// In es, this message translates to:
  /// **'Diferencia · Falta'**
  String get diferenciaFalta;

  /// No description provided for @exacto.
  ///
  /// In es, this message translates to:
  /// **'Exacto'**
  String get exacto;

  /// No description provided for @sobra.
  ///
  /// In es, this message translates to:
  /// **'Sobra'**
  String get sobra;

  /// No description provided for @falta.
  ///
  /// In es, this message translates to:
  /// **'Falta'**
  String get falta;

  /// No description provided for @ventas.
  ///
  /// In es, this message translates to:
  /// **'Ventas'**
  String get ventas;

  /// No description provided for @compras.
  ///
  /// In es, this message translates to:
  /// **'Compras'**
  String get compras;

  /// No description provided for @fondoInicial.
  ///
  /// In es, this message translates to:
  /// **'Base inicial'**
  String get fondoInicial;

  /// No description provided for @reiniciarCero.
  ///
  /// In es, this message translates to:
  /// **'Reiniciar a 0'**
  String get reiniciarCero;

  /// No description provided for @apertura.
  ///
  /// In es, this message translates to:
  /// **'Apertura'**
  String get apertura;

  /// No description provided for @aperturaHint.
  ///
  /// In es, this message translates to:
  /// **'Efectivo inicial del turno (opcional, por defecto 0)'**
  String get aperturaHint;

  /// No description provided for @conteoBilletes.
  ///
  /// In es, this message translates to:
  /// **'Conteo de billetes'**
  String get conteoBilletes;

  /// No description provided for @monedasSencillo.
  ///
  /// In es, this message translates to:
  /// **'Efectivo suelto'**
  String get monedasSencillo;

  /// No description provided for @guardarCierre.
  ///
  /// In es, this message translates to:
  /// **'Guardar cierre de turno'**
  String get guardarCierre;

  /// No description provided for @agregarVenta.
  ///
  /// In es, this message translates to:
  /// **'Agregar venta'**
  String get agregarVenta;

  /// No description provided for @agregarCompra.
  ///
  /// In es, this message translates to:
  /// **'Agregar compra'**
  String get agregarCompra;

  /// No description provided for @venta.
  ///
  /// In es, this message translates to:
  /// **'Venta'**
  String get venta;

  /// No description provided for @compra.
  ///
  /// In es, this message translates to:
  /// **'Compra'**
  String get compra;

  /// No description provided for @ventaRapida.
  ///
  /// In es, this message translates to:
  /// **'Venta rápida'**
  String get ventaRapida;

  /// No description provided for @verDetalleCierre.
  ///
  /// In es, this message translates to:
  /// **'Ver detalle ({count})'**
  String verDetalleCierre(int count);

  /// No description provided for @compraRapida.
  ///
  /// In es, this message translates to:
  /// **'Compra rápida'**
  String get compraRapida;

  /// No description provided for @montoLabel.
  ///
  /// In es, this message translates to:
  /// **'Monto'**
  String get montoLabel;

  /// No description provided for @notaOpcional.
  ///
  /// In es, this message translates to:
  /// **'Nota (opcional)'**
  String get notaOpcional;

  /// No description provided for @guardar.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get guardar;

  /// No description provided for @cancelar.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancelar;

  /// No description provided for @agregar.
  ///
  /// In es, this message translates to:
  /// **'Agregar'**
  String get agregar;

  /// No description provided for @eliminar.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get eliminar;

  /// No description provided for @reintentar.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get reintentar;

  /// No description provided for @montoInvalidoRango.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un monto válido ({min} a {max}).'**
  String montoInvalidoRango(String min, String max);

  /// No description provided for @montoRequerido.
  ///
  /// In es, this message translates to:
  /// **'Monto requerido (desde {min} hasta {max}).'**
  String montoRequerido(String min, String max);

  /// No description provided for @valorInvalido.
  ///
  /// In es, this message translates to:
  /// **'Ingresa un valor válido.'**
  String get valorInvalido;

  /// No description provided for @denominacionDuplicada.
  ///
  /// In es, this message translates to:
  /// **'Esa denominación ya está en la lista.'**
  String get denominacionDuplicada;

  /// No description provided for @maxBilletes.
  ///
  /// In es, this message translates to:
  /// **'Máximo 100.000 billetes por denominación.'**
  String get maxBilletes;

  /// No description provided for @ventaAgregada.
  ///
  /// In es, this message translates to:
  /// **'Venta agregada'**
  String get ventaAgregada;

  /// No description provided for @compraAgregada.
  ///
  /// In es, this message translates to:
  /// **'Compra agregada'**
  String get compraAgregada;

  /// No description provided for @movimientoEliminado.
  ///
  /// In es, this message translates to:
  /// **'Movimiento eliminado'**
  String get movimientoEliminado;

  /// No description provided for @cierreGuardado.
  ///
  /// In es, this message translates to:
  /// **'Cierre guardado.'**
  String get cierreGuardado;

  /// No description provided for @cierreEliminado.
  ///
  /// In es, this message translates to:
  /// **'Cierre eliminado.'**
  String get cierreEliminado;

  /// No description provided for @datosEliminados.
  ///
  /// In es, this message translates to:
  /// **'Datos eliminados.'**
  String get datosEliminados;

  /// No description provided for @monedaActualizada.
  ///
  /// In es, this message translates to:
  /// **'Moneda actualizada.'**
  String get monedaActualizada;

  /// No description provided for @turnoNuevoIniciado.
  ///
  /// In es, this message translates to:
  /// **'Turno nuevo iniciado.'**
  String get turnoNuevoIniciado;

  /// No description provided for @cierreCopiado.
  ///
  /// In es, this message translates to:
  /// **'Cierre copiado. Pégalo en WhatsApp.'**
  String get cierreCopiado;

  /// No description provided for @errorGuardarValor.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar ese valor. Revisa el monto.'**
  String get errorGuardarValor;

  /// No description provided for @eliminarMovimientoTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar movimiento?'**
  String get eliminarMovimientoTitulo;

  /// No description provided for @eliminarMovimientoCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Se eliminará este movimiento. Podrás deshacerlo desde el aviso.'**
  String get eliminarMovimientoCuerpo;

  /// No description provided for @eliminarCierreTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar este cierre?'**
  String get eliminarCierreTitulo;

  /// No description provided for @eliminarCierreCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Se eliminará el cierre del {fecha} del historial. Podrás deshacerlo desde el aviso.'**
  String eliminarCierreCuerpo(String fecha);

  /// No description provided for @iniciarTurnoTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Iniciar un turno nuevo?'**
  String get iniciarTurnoTitulo;

  /// No description provided for @iniciarTurnoCuerpo.
  ///
  /// In es, this message translates to:
  /// **'El turno actual se reiniciará con el efectivo contado del cierre como fondo inicial. El cierre guardado permanece en el historial.'**
  String get iniciarTurnoCuerpo;

  /// No description provided for @iniciar.
  ///
  /// In es, this message translates to:
  /// **'Iniciar'**
  String get iniciar;

  /// No description provided for @nuevoTurno.
  ///
  /// In es, this message translates to:
  /// **'Nuevo turno'**
  String get nuevoTurno;

  /// No description provided for @compartir.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get compartir;

  /// No description provided for @copiar.
  ///
  /// In es, this message translates to:
  /// **'Copiar'**
  String get copiar;

  /// No description provided for @errorCarga.
  ///
  /// In es, this message translates to:
  /// **'No pudimos cargar el turno. Comprueba el almacenamiento e inténtalo otra vez.'**
  String get errorCarga;

  /// No description provided for @bannerRecuperado.
  ///
  /// In es, this message translates to:
  /// **'Los datos locales del turno estaban dañados o ilegibles. Se inició un turno vacío para no bloquearte; los cierres legibles del historial se conservaron.'**
  String get bannerRecuperado;

  /// No description provided for @entendido.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get entendido;

  /// No description provided for @sinMovimientos.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay movimientos. Agrega la primera venta o compra.'**
  String get sinMovimientos;

  /// No description provided for @sinCierres.
  ///
  /// In es, this message translates to:
  /// **'Aquí aparecerán tus cierres guardados.'**
  String get sinCierres;

  /// No description provided for @tocaNumeros.
  ///
  /// In es, this message translates to:
  /// **'Toca los números para calcular'**
  String get tocaNumeros;

  /// No description provided for @agregarComoVenta.
  ///
  /// In es, this message translates to:
  /// **'Agregar como venta'**
  String get agregarComoVenta;

  /// No description provided for @agregarComoCompra.
  ///
  /// In es, this message translates to:
  /// **'Agregar como compra'**
  String get agregarComoCompra;

  /// No description provided for @usarComoFondo.
  ///
  /// In es, this message translates to:
  /// **'Usar como fondo inicial'**
  String get usarComoFondo;

  /// No description provided for @divCero.
  ///
  /// In es, this message translates to:
  /// **'No se puede dividir por cero'**
  String get divCero;

  /// No description provided for @resultadoFueraRango.
  ///
  /// In es, this message translates to:
  /// **'Resultado fuera de rango'**
  String get resultadoFueraRango;

  /// No description provided for @datosDispositivo.
  ///
  /// In es, this message translates to:
  /// **'DATOS EN ESTE DISPOSITIVO'**
  String get datosDispositivo;

  /// No description provided for @movimientosTurnoActual.
  ///
  /// In es, this message translates to:
  /// **'Movimientos del turno actual'**
  String get movimientosTurnoActual;

  /// No description provided for @cierresGuardados.
  ///
  /// In es, this message translates to:
  /// **'Cierres guardados'**
  String get cierresGuardados;

  /// No description provided for @monedaSeccion.
  ///
  /// In es, this message translates to:
  /// **'MONEDA'**
  String get monedaSeccion;

  /// No description provided for @moneda.
  ///
  /// In es, this message translates to:
  /// **'Moneda'**
  String get moneda;

  /// No description provided for @cambiar.
  ///
  /// In es, this message translates to:
  /// **'Cambiar'**
  String get cambiar;

  /// No description provided for @billetesYMonedas.
  ///
  /// In es, this message translates to:
  /// **'Billetes y monedas que cuentas'**
  String get billetesYMonedas;

  /// No description provided for @agregarDenominacion.
  ///
  /// In es, this message translates to:
  /// **'Agregar denominación'**
  String get agregarDenominacion;

  /// No description provided for @quitarDenominacion.
  ///
  /// In es, this message translates to:
  /// **'Quitar denominación'**
  String get quitarDenominacion;

  /// No description provided for @valorDenominacion.
  ///
  /// In es, this message translates to:
  /// **'Valor del billete o moneda'**
  String get valorDenominacion;

  /// No description provided for @seleccionarMoneda.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar moneda'**
  String get seleccionarMoneda;

  /// No description provided for @decimalesCuenta.
  ///
  /// In es, this message translates to:
  /// **'{count} decimales'**
  String decimalesCuenta(int count);

  /// No description provided for @cambiarMonedaTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Cambiar de moneda?'**
  String get cambiarMonedaTitulo;

  /// No description provided for @cambiarMonedaCuerpo.
  ///
  /// In es, this message translates to:
  /// **'El turno actual se reinicia en la nueva moneda: se borran el fondo inicial, los movimientos y el conteo. Los cierres guardados se conservan en su moneda original.'**
  String get cambiarMonedaCuerpo;

  /// No description provided for @cambiarMonedaBoton.
  ///
  /// In es, this message translates to:
  /// **'Cambiar moneda'**
  String get cambiarMonedaBoton;

  /// No description provided for @actualizacionesSeccion.
  ///
  /// In es, this message translates to:
  /// **'ACTUALIZACIONES'**
  String get actualizacionesSeccion;

  /// No description provided for @versionActual.
  ///
  /// In es, this message translates to:
  /// **'Versión actual'**
  String get versionActual;

  /// No description provided for @buscarActualizaciones.
  ///
  /// In es, this message translates to:
  /// **'Buscar actualizaciones'**
  String get buscarActualizaciones;

  /// No description provided for @hayVersionNueva.
  ///
  /// In es, this message translates to:
  /// **'Hay una versión nueva disponible: {version}'**
  String hayVersionNueva(String version);

  /// No description provided for @estasAlDia.
  ///
  /// In es, this message translates to:
  /// **'Estás al día. Versión {version}'**
  String estasAlDia(String version);

  /// No description provided for @noComprobar.
  ///
  /// In es, this message translates to:
  /// **'No se pudo comprobar. Revisa tu conexión a internet.'**
  String get noComprobar;

  /// No description provided for @eliminarDatosSeccion.
  ///
  /// In es, this message translates to:
  /// **'ELIMINAR DATOS'**
  String get eliminarDatosSeccion;

  /// No description provided for @eliminarTodosTitulo.
  ///
  /// In es, this message translates to:
  /// **'Eliminar todos los datos'**
  String get eliminarTodosTitulo;

  /// No description provided for @eliminarTodosCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Borra el turno abierto y todos los cierres guardados de este dispositivo. Sin cuenta ni copia en la nube: no se puede deshacer.'**
  String get eliminarTodosCuerpo;

  /// No description provided for @eliminarTodo.
  ///
  /// In es, this message translates to:
  /// **'Eliminar todo'**
  String get eliminarTodo;

  /// No description provided for @eliminarTodosConfirmTitulo.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar todos los datos?'**
  String get eliminarTodosConfirmTitulo;

  /// No description provided for @eliminarTodosConfirmCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Se borrarán el fondo inicial, los {entries} movimientos del turno, el conteo de billetes y monedas, y los {closings} cierres guardados. Esta acción no se puede deshacer.'**
  String eliminarTodosConfirmCuerpo(int entries, int closings);

  /// No description provided for @versionDisponibleTitulo.
  ///
  /// In es, this message translates to:
  /// **'{name} {version} disponible'**
  String versionDisponibleTitulo(String name, String version);

  /// No description provided for @tienesVersion.
  ///
  /// In es, this message translates to:
  /// **'Tienes la versión {actual}.'**
  String tienesVersion(String actual);

  /// No description provided for @instalaAquiTexto.
  ///
  /// In es, this message translates to:
  /// **'Se descargará aquí mismo y luego solo tienes que tocar \"Instalar\". Tus datos se conservan.'**
  String get instalaAquiTexto;

  /// No description provided for @abrePaginaTexto.
  ///
  /// In es, this message translates to:
  /// **'Se abrirá la página de descarga: baja el APK e instálalo encima de la app actual. Tus datos se conservan.'**
  String get abrePaginaTexto;

  /// No description provided for @masTarde.
  ///
  /// In es, this message translates to:
  /// **'Más tarde'**
  String get masTarde;

  /// No description provided for @descargar.
  ///
  /// In es, this message translates to:
  /// **'Descargar'**
  String get descargar;

  /// No description provided for @permisoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Un permiso, solo esta vez'**
  String get permisoTitulo;

  /// No description provided for @permisoCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Android te pedirá permitir que Smart Calculator instale actualizaciones. Activa \"Permitir desde esta fuente\" y vuelve con el botón atrás.'**
  String get permisoCuerpo;

  /// No description provided for @continuar.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get continuar;

  /// No description provided for @sinPermisoAviso.
  ///
  /// In es, this message translates to:
  /// **'Sin ese permiso no se puede instalar. Vuelve a tocar Descargar cuando quieras.'**
  String get sinPermisoAviso;

  /// No description provided for @noPudoInstalarTitulo.
  ///
  /// In es, this message translates to:
  /// **'No se pudo instalar desde aquí'**
  String get noPudoInstalarTitulo;

  /// No description provided for @noPudoInstalarCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Puedes descargarla desde la página de Smart Calculator.'**
  String get noPudoInstalarCuerpo;

  /// No description provided for @abrirPagina.
  ///
  /// In es, this message translates to:
  /// **'Abrir página'**
  String get abrirPagina;

  /// No description provided for @cerrar.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get cerrar;

  /// No description provided for @noAbrirPagina.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir {url}'**
  String noAbrirPagina(String url);

  /// No description provided for @descargandoTitulo.
  ///
  /// In es, this message translates to:
  /// **'Descargando {name} {version}'**
  String descargandoTitulo(String name, String version);

  /// No description provided for @noPudoDescargar.
  ///
  /// In es, this message translates to:
  /// **'No se pudo descargar'**
  String get noPudoDescargar;

  /// No description provided for @descargaCortada.
  ///
  /// In es, this message translates to:
  /// **'Se cortó la descarga. Revisa tu conexión a internet.'**
  String get descargaCortada;

  /// No description provided for @archivoInvalido.
  ///
  /// In es, this message translates to:
  /// **'El archivo descargado no es válido.'**
  String get archivoInvalido;

  /// No description provided for @verificandoArchivo.
  ///
  /// In es, this message translates to:
  /// **'Verificando el archivo…'**
  String get verificandoArchivo;

  /// No description provided for @progresoDescarga.
  ///
  /// In es, this message translates to:
  /// **'{got} de {total} MB'**
  String progresoDescarga(String got, String total);

  /// No description provided for @progresoSoloRecibido.
  ///
  /// In es, this message translates to:
  /// **'{got} MB'**
  String progresoSoloRecibido(String got);

  /// No description provided for @firmaDistintaCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Esta versión debe instalarse de nuevo desde cero. Antes de desinstalar, comparte tus cierres (Cierres → Compartir). Al desinstalar se borran los datos del turno.'**
  String get firmaDistintaCuerpo;

  /// No description provided for @resumenTitulo.
  ///
  /// In es, this message translates to:
  /// **'*CIERRE DE TURNO · Smart Calculator*'**
  String get resumenTitulo;

  /// No description provided for @resumenFondo.
  ///
  /// In es, this message translates to:
  /// **'Base inicial: {amount}'**
  String resumenFondo(String amount);

  /// No description provided for @resumenVentas.
  ///
  /// In es, this message translates to:
  /// **'Ventas: {amount}'**
  String resumenVentas(String amount);

  /// No description provided for @resumenCompras.
  ///
  /// In es, this message translates to:
  /// **'Compras: {amount}'**
  String resumenCompras(String amount);

  /// No description provided for @resumenEsperado.
  ///
  /// In es, this message translates to:
  /// **'Efectivo esperado: {amount}'**
  String resumenEsperado(String amount);

  /// No description provided for @resumenContado.
  ///
  /// In es, this message translates to:
  /// **'Efectivo contado: {amount}'**
  String resumenContado(String amount);

  /// No description provided for @resumenDiferencia.
  ///
  /// In es, this message translates to:
  /// **'Diferencia: {value}'**
  String resumenDiferencia(String value);

  /// No description provided for @resumenBilletes.
  ///
  /// In es, this message translates to:
  /// **'Billetes:'**
  String get resumenBilletes;

  /// No description provided for @resumenSinBilletes.
  ///
  /// In es, this message translates to:
  /// **'• Sin billetes contados'**
  String get resumenSinBilletes;

  /// No description provided for @resumenMonedas.
  ///
  /// In es, this message translates to:
  /// **'Monedas/sencillo: {amount}'**
  String resumenMonedas(String amount);

  /// No description provided for @restarBillete.
  ///
  /// In es, this message translates to:
  /// **'Restar billete'**
  String get restarBillete;

  /// No description provided for @sumarBillete.
  ///
  /// In es, this message translates to:
  /// **'Sumar billete'**
  String get sumarBillete;

  /// No description provided for @eliminarCierreTooltip.
  ///
  /// In es, this message translates to:
  /// **'Eliminar cierre'**
  String get eliminarCierreTooltip;

  /// No description provided for @calculadoraVenta.
  ///
  /// In es, this message translates to:
  /// **'Calculadora · venta'**
  String get calculadoraVenta;

  /// No description provided for @calculadoraCompra.
  ///
  /// In es, this message translates to:
  /// **'Calculadora · compra'**
  String get calculadoraCompra;

  /// No description provided for @shareSubject.
  ///
  /// In es, this message translates to:
  /// **'Cierre de turno · Smart Calculator'**
  String get shareSubject;

  /// No description provided for @montoSuelto.
  ///
  /// In es, this message translates to:
  /// **'Monto suelto'**
  String get montoSuelto;

  /// No description provided for @conteoExcluyenteHint.
  ///
  /// In es, this message translates to:
  /// **'Si escribes un monto aquí, el conteo de billetes se borra (y al revés: contar billetes pone este monto en cero).'**
  String get conteoExcluyenteHint;

  /// No description provided for @firmaDisenadoPor.
  ///
  /// In es, this message translates to:
  /// **'Diseñado por '**
  String get firmaDisenadoPor;

  /// No description provided for @firmaNombre.
  ///
  /// In es, this message translates to:
  /// **'DevPro Solutions'**
  String get firmaNombre;

  /// No description provided for @firmaCompleta.
  ///
  /// In es, this message translates to:
  /// **'Diseñado por DevPro Solutions'**
  String get firmaCompleta;

  /// No description provided for @deshacer.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get deshacer;

  /// No description provided for @copiaSeguridadSeccion.
  ///
  /// In es, this message translates to:
  /// **'COPIA DE SEGURIDAD'**
  String get copiaSeguridadSeccion;

  /// No description provided for @exportarCopia.
  ///
  /// In es, this message translates to:
  /// **'Exportar copia'**
  String get exportarCopia;

  /// No description provided for @importarCopia.
  ///
  /// In es, this message translates to:
  /// **'Importar copia'**
  String get importarCopia;

  /// No description provided for @importar.
  ///
  /// In es, this message translates to:
  /// **'Importar'**
  String get importar;

  /// No description provided for @importarCopiaTitulo.
  ///
  /// In es, this message translates to:
  /// **'Importar copia de seguridad'**
  String get importarCopiaTitulo;

  /// No description provided for @importarCopiaHint.
  ///
  /// In es, this message translates to:
  /// **'Pega aquí el contenido de una copia exportada. Reemplaza el turno e historial actuales.'**
  String get importarCopiaHint;

  /// No description provided for @copiaImportada.
  ///
  /// In es, this message translates to:
  /// **'Copia importada.'**
  String get copiaImportada;

  /// No description provided for @copiaInvalida.
  ///
  /// In es, this message translates to:
  /// **'La copia pegada no es válida.'**
  String get copiaInvalida;

  /// No description provided for @copiaAsunto.
  ///
  /// In es, this message translates to:
  /// **'Copia de seguridad Smart Calculator'**
  String get copiaAsunto;

  /// No description provided for @compartirImagen.
  ///
  /// In es, this message translates to:
  /// **'Compartir imagen'**
  String get compartirImagen;

  /// No description provided for @turnoViejoCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Este turno lleva abierto desde días anteriores.'**
  String get turnoViejoCuerpo;

  /// No description provided for @cerrarYAbrirNuevo.
  ///
  /// In es, this message translates to:
  /// **'Cerrar y abrir nuevo'**
  String get cerrarYAbrirNuevo;

  /// No description provided for @revisarTurno.
  ///
  /// In es, this message translates to:
  /// **'Revisar turno'**
  String get revisarTurno;

  /// No description provided for @copiaSeguridadCuerpo.
  ///
  /// In es, this message translates to:
  /// **'Guarda el turno, el conteo y todos los cierres en un archivo JSON para conservarlos fuera de la app o moverlos a otro teléfono.'**
  String get copiaSeguridadCuerpo;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
