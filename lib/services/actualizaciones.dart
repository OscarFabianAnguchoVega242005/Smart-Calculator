// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Versión publicada más reciente (release de GitHub).
class VersionPublicada {
  final String version;
  final String notas;

  /// Descarga directa del APK de esta versión y su SHA-256 (de GitHub).
  final String? urlApk;
  final String? sha256;
  final int? tamano;

  const VersionPublicada(
    this.version,
    this.notas, {
    this.urlApk,
    this.sha256,
    this.tamano,
  });
}

/// Busca versiones nuevas del APK en las releases de GitHub y las instala
/// dentro de la app (misma mecánica que SmartTank).
///
/// Es la única llamada de red de Smart Calculator: sin red todo se ignora
/// en silencio y la app sigue funcionando igual (offline-first).
class Actualizaciones {
  /// Repo público central de APKs de varias apps (consulta anónima).
  /// Las releases de esta app se etiquetan `smart-calculator-v1.0.1`.
  static const String duenoRepo =
      'OscarFabianAnguchoVega242005/mis-aplicaciones-apk';
  static const String _api =
      'https://api.github.com/repos/$duenoRepo/releases?per_page=50';
  static const String urlDescarga = 'https://github.com/$duenoRepo/releases';

  /// Prefijo del título de cada release: `Smart Calculator X.Y.Z`.
  static const String prefijoTitulo = 'Smart Calculator';

  /// Prefijo de etiqueta de esta app (se compara en minúsculas).
  static const String prefijoEtiqueta = 'smart-calculator-v';

  /// Nombre exacto del asset APK adjunto a cada release.
  static const String nombreAsset = 'SmartCalculator.apk';

  /// Canal nativo del instalador (ver MainActivity.kt).
  static const String canalInstalador = 'smartcalculator/instalador';

  static const String _claveUltimoAviso = 'smart_calc_update_ultimo_aviso';

  /// Solo se aceptan descargas directas desde las releases de este repo.
  static const String _prefijoDescarga =
      'https://github.com/$duenoRepo/releases/download/';

  static String? _versionActual;

  /// Versión nueva pendiente de instalar (null si la app está al día).
  /// Muestra el punto rojo en el botón de actualizaciones.
  static final pendiente = ValueNotifier<VersionPublicada?>(null);

  /// Versión instalada, leída del propio APK (p. ej. "1.0.6").
  static Future<String> versionActual() async {
    return _versionActual ??= (await PackageInfo.fromPlatform()).version;
  }

  /// Compara "1.0.10" con "1.0.9" por números: >0 si [a] es más nueva.
  static int comparar(String a, String b) {
    List<int> partes(String v) => v
        .replaceFirst(RegExp(r'^[vV]'), '')
        .split('.')
        .map((p) => int.tryParse(p.trim()) ?? 0)
        .toList();
    final x = partes(a), y = partes(b);
    for (var i = 0; i < 4; i++) {
      final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
      if (d != 0) return d;
    }
    return 0;
  }

  /// Extrae la versión de una release: el título
  /// "Smart Calculator 1.0.6" o, si no, el número final de la etiqueta
  /// "smart-calculator-v1.0.6".
  static VersionPublicada? desdeRelease(Map<String, dynamic> r) {
    final titulo = RegExp(
      r'(?:^|\s)v?(\d+(?:\.\d+){1,3})\s*$',
    ).firstMatch('${r['name'] ?? ''}');
    final version = titulo?.group(1) ??
        RegExp(r'v?(\d+(?:\.\d+){1,3})$')
            .firstMatch('${r['tag_name'] ?? ''}'.trim())
            ?.group(1) ??
        '';
    if (!RegExp(r'^\d+(\.\d+){1,3}$').hasMatch(version)) return null;

    Map<String, dynamic>? apk;
    for (final a in (r['assets'] as List?) ?? const []) {
      if (a is Map<String, dynamic> && a['name'] == nombreAsset) apk = a;
    }
    final digest = '${apk?['digest'] ?? ''}';
    final urlDescarga = apk?['browser_download_url'] as String?;
    return VersionPublicada(
      version,
      '${r['body'] ?? ''}'.trim(),
      // Solo se confía en el APK servido desde las releases de este repo.
      urlApk: (urlDescarga != null && urlDescarga.startsWith(_prefijoDescarga))
          ? urlDescarga
          : null,
      sha256: digest.startsWith('sha256:') ? digest.substring(7) : null,
      tamano: apk?['size'] as int?,
    );
  }

  /// ¿Trae la versión todo lo necesario para descargar e instalar aquí
  /// mismo? Sin SHA-256 publicado no hay instalación dentro de la app.
  static bool descargaDirectaDisponible(VersionPublicada v) =>
      v.urlApk != null && (v.sha256?.isNotEmpty ?? false);

  static bool _instalaEnLaApp(VersionPublicada v) =>
      !kIsWeb && Platform.isAndroid && descargaDirectaDisponible(v);

  /// De todas las releases del repo central, la versión más alta de esta
  /// app (ignora borradores, pre-releases y las releases de otras apps).
  static VersionPublicada? masReciente(List<dynamic> releases) {
    VersionPublicada? mejor;
    for (final r in releases) {
      if (r is! Map<String, dynamic>) continue;
      if (r['draft'] == true || r['prerelease'] == true) continue;
      final tag = '${r['tag_name'] ?? ''}'.toLowerCase();
      if (!tag.startsWith(prefijoEtiqueta)) continue;
      final v = desdeRelease(r);
      if (v != null &&
          (mejor == null || comparar(v.version, mejor.version) > 0)) {
        mejor = v;
      }
    }
    return mejor;
  }

  // Última respuesta de GitHub: con la "ETag" se pregunta "¿cambió algo?" y,
  // si no cambió, GitHub responde 304 sin contenido.
  static String? _etag;
  static VersionPublicada? _ultimaConocida;

  /// Consulta la última versión publicada de esta app en el repo central.
  /// Null si no hay red, GitHub falla o aún no hay releases de la app.
  static Future<VersionPublicada?> ultimaPublicada() async {
    try {
      final r = await Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {
            'Accept': 'application/vnd.github+json',
            if (_etag != null && _ultimaConocida != null)
              'If-None-Match': _etag!,
          },
          validateStatus: (c) => c != null && (c == 304 || c < 300),
        ),
      ).get<List<dynamic>>(_api);
      if (r.statusCode == 304) return _ultimaConocida;
      if (r.data == null) return null;
      final ultima = masReciente(r.data!);
      _etag = r.headers.value('etag');
      _ultimaConocida = ultima;
      return ultima;
    } catch (_) {
      return null;
    }
  }

  /// Devuelve la versión nueva si la publicada es mayor que la instalada.
  static Future<VersionPublicada?> buscarNueva() async {
    final ultima = await ultimaPublicada();
    // Sin red se conserva lo último que se supo.
    if (ultima == null) return pendiente.value;
    final nueva =
        comparar(ultima.version, await versionActual()) > 0 ? ultima : null;
    pendiente.value = nueva;
    return nueva;
  }

  /// Revisión manual (botón del AppBar o Ajustes): si hay versión pendiente
  /// abre su diálogo; si no, consulta GitHub una vez y avisa el resultado.
  static Future<void> revisionManual(BuildContext context) async {
    final VersionPublicada? estado = pendiente.value;
    if (estado != null) {
      await mostrarDialogo(context, estado);
      return;
    }
    final VersionPublicada? ultima = await ultimaPublicada();
    if (!context.mounted) return;
    if (ultima == null) {
      _avisar(context, 'No se pudo comprobar. Revisa tu conexión a internet.');
      return;
    }
    final String actual = await versionActual();
    if (!context.mounted) return;
    if (comparar(ultima.version, actual) > 0) {
      pendiente.value = ultima;
      await mostrarDialogo(context, ultima);
    } else {
      _avisar(context, 'Estás al día. Versión $actual');
    }
  }

  static Future<void> abrirDescarga(BuildContext context) async {
    final ok = await launchUrl(
      Uri.parse(urlDescarga),
      mode: LaunchMode.externalApplication,
    );
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('No se pudo abrir $urlDescarga')));
    }
  }

  /// Diálogo "Nueva versión disponible" con el botón Descargar.
  static Future<void> mostrarDialogo(
    BuildContext context,
    VersionPublicada nueva,
  ) async {
    final actual = await versionActual();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.system_update_rounded),
        title: Text('$prefijoTitulo ${nueva.version} disponible'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tienes la versión $actual.'),
            if (nueva.notas.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(nueva.notas),
            ],
            const SizedBox(height: 12),
            Text(
              _instalaEnLaApp(nueva)
                  ? 'Se descargará aquí mismo y luego solo tienes que tocar '
                      '"Instalar". Tus datos se conservan.'
                  : 'Se abrirá la página de descarga: baja el APK e '
                      'instálalo encima de la app actual. Tus datos se '
                      'conservan.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Más tarde'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              actualizar(context, nueva);
            },
            icon: const Icon(Icons.download_rounded),
            label: const Text('Descargar'),
          ),
        ],
      ),
    );
  }

  // ── Descarga e instalación dentro de la app (Android) ──────────────────

  static const _instalador = MethodChannel(canalInstalador);

  /// Descarga el APK con barra de progreso, lo verifica y abre el
  /// instalador de Android. Si algo falla, ofrece la página de descarga.
  static Future<void> actualizar(
    BuildContext context,
    VersionPublicada nueva,
  ) async {
    if (!_instalaEnLaApp(nueva)) return abrirDescarga(context);

    final ruta = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoDescarga(nueva),
    );
    if (ruta == null || !context.mounted) return;

    try {
      // La primera vez Android pide permitir que la app instale.
      if (await _instalador.invokeMethod<bool>('puedeInstalar') != true) {
        if (!context.mounted) return;
        final seguir = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            icon: const Icon(Icons.security_update_good_rounded),
            title: const Text('Un permiso, solo esta vez'),
            content: const Text(
              'Android te pedirá permitir que Smart Calculator instale '
              'actualizaciones. Activa "Permitir desde esta fuente" y '
              'vuelve con el botón atrás.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Continuar'),
              ),
            ],
          ),
        );
        if (seguir != true) return;
        final ok = await _instalador.invokeMethod<bool>('pedirPermiso');
        if (ok != true) {
          if (context.mounted) {
            _avisar(
              context,
              'Sin ese permiso no se puede instalar. Vuelve a tocar '
              'Descargar cuando quieras.',
            );
          }
          return;
        }
      }
      await _instalador.invokeMethod('instalar', {'ruta': ruta});
    } catch (_) {
      if (context.mounted) await _ofrecerPagina(context);
    }
  }

  static void _avisar(BuildContext context, String texto) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  static Future<void> _ofrecerPagina(BuildContext context) async {
    final abrir = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.error_outline_rounded),
        title: const Text('No se pudo instalar desde aquí'),
        content: const Text(
          'Puedes descargarla desde la página de Smart Calculator.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cerrar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Abrir página'),
          ),
        ],
      ),
    );
    if (abrir == true && context.mounted) await abrirDescarga(context);
  }

  static DateTime? _ultimaRevision;

  /// Al abrir la app, al volver a ella y cada hora: busca versión nueva
  /// (actualiza el punto rojo) y avisa con el diálogo máximo una vez al día.
  /// [minimo] evita consultar GitHub en cada cambio de app.
  static Future<void> verificarAlIniciar(
    BuildContext context, {
    Duration minimo = const Duration(minutes: 10),
  }) async {
    final ahora = DateTime.now();
    if (_ultimaRevision != null &&
        ahora.difference(_ultimaRevision!) < minimo) {
      return;
    }
    _ultimaRevision = ahora;
    final nueva = await buscarNueva();
    if (nueva == null || !context.mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final hoy = DateTime.now().toIso8601String().substring(0, 10);
    final clave = '${nueva.version}|$hoy';
    if (prefs.getString(_claveUltimoAviso) == clave) return;
    await prefs.setString(_claveUltimoAviso, clave);
    if (context.mounted) await mostrarDialogo(context, nueva);
  }
}

/// Diálogo con la barra de progreso. Devuelve la ruta del APK verificado,
/// o null si el usuario canceló o falló (tras ofrecer la página).
class _DialogoDescarga extends StatefulWidget {
  final VersionPublicada version;
  const _DialogoDescarga(this.version);

  @override
  State<_DialogoDescarga> createState() => _DialogoDescargaState();
}

class _DialogoDescargaState extends State<_DialogoDescarga> {
  static const _canal = MethodChannel(Actualizaciones.canalInstalador);
  final _cancelar = CancelToken();
  double? _progreso;
  int _recibido = 0;
  String? _error;
  bool _verificando = false;

  @override
  void initState() {
    super.initState();
    _descargar();
  }

  @override
  void dispose() {
    if (!_cancelar.isCancelled) _cancelar.cancel();
    super.dispose();
  }

  Future<void> _descargar() async {
    setState(() {
      _error = null;
      _progreso = null;
      _recibido = 0;
    });
    final v = widget.version;
    try {
      final carpeta = await _canal.invokeMethod<String>('carpeta');
      final ruta = '$carpeta/${Actualizaciones.nombreAsset}-${v.version}.apk';

      // Borra descargas de otras versiones.
      for (final f in Directory(carpeta!).listSync()) {
        if (f.path != ruta) f.deleteSync(recursive: true);
      }

      // Si ya se había bajado completa (p. ej. canceló el instalador), se reusa.
      final existente = File(ruta);
      final yaEsta = existente.existsSync() &&
          await _canal.invokeMethod<String>('verificar', {
                'ruta': ruta,
                'sha256': v.sha256,
              }) ==
              'ok';

      if (!yaEsta) {
        await Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 60),
          ),
        ).download(
          v.urlApk!,
          ruta,
          cancelToken: _cancelar,
          deleteOnError: true,
          onReceiveProgress: (r, total) {
            if (!mounted) return;
            final t = total > 0 ? total : (v.tamano ?? 0);
            setState(() {
              _recibido = r;
              _progreso = t > 0 ? r / t : null;
            });
          },
        );
        if (!mounted) return;
        setState(() => _verificando = true);
        final r = await _canal.invokeMethod<String>('verificar', {
          'ruta': ruta,
          'sha256': v.sha256,
        });
        if (r != 'ok') {
          File(ruta).deleteSync();
          if (r == 'firma') throw const _FirmaDistinta();
          throw Exception('verificación: $r');
        }
      }
      if (mounted) Navigator.pop(context, ruta);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) || !mounted) return;
      setState(() {
        _verificando = false;
        _error = 'Se cortó la descarga. Revisa tu conexión a internet.';
      });
    } on _FirmaDistinta {
      if (!mounted) return;
      setState(() {
        _verificando = false;
        _error = 'Esta versión debe instalarse de nuevo desde cero. Antes de '
            'desinstalar, comparte tus cierres (Cierres → Compartir). Al '
            'desinstalar se borran los datos del turno.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _verificando = false;
        _error = 'El archivo descargado no es válido.';
      });
    }
  }

  String _mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final total = widget.version.tamano;
    return PopScope(
      canPop: false,
      child: AlertDialog(
        icon: Icon(
          _error != null ? Icons.wifi_off_rounded : Icons.downloading_rounded,
        ),
        title: Text(
          _error != null
              ? 'No se pudo descargar'
              : 'Descargando ${Actualizaciones.prefijoTitulo} ${widget.version.version}',
        ),
        content: _error != null
            ? Text(_error!)
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(
                    value: _verificando ? null : _progreso,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _verificando
                        ? 'Verificando el archivo…'
                        : total != null
                            ? '${_mb(_recibido)} de ${_mb(total)} MB'
                            : '${_mb(_recibido)} MB',
                  ),
                ],
              ),
        actions: _error != null
            ? [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Actualizaciones.abrirDescarga(context);
                  },
                  child: const Text('Abrir página'),
                ),
                FilledButton(
                  onPressed: _descargar,
                  child: const Text('Reintentar'),
                ),
              ]
            : [
                TextButton(
                  onPressed: _verificando
                      ? null
                      : () {
                          _cancelar.cancel();
                          Navigator.pop(context);
                        },
                  child: const Text('Cancelar'),
                ),
              ],
      ),
    );
  }
}

/// El APK descargado está firmado con otra clave que la app instalada.
class _FirmaDistinta implements Exception {
  const _FirmaDistinta();
}
