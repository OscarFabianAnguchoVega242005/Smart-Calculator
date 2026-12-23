# Smart Calculator

App Flutter offline-first para el turno de caja de un comercio colombiano. Registra fondo de apertura, ventas y compras, cuenta billetes/monedas en COP, calcula diferencia, realiza operaciones manuales y guarda cierres para compartir en español.

**Identidad Android:** `com.devpro.smartcalculator` (se instala junto a otras apps sin colisionar). Moneda representada con enteros COP; no se usa `double` para dinero. Persistencia local sin base de datos: JSON versionado en shared_preferences del dispositivo (`smart_calc_current_shift_v1` y `smart_calc_history_v1`), igual que Gestor-Dinero-app; no se requiere cuenta ni conexión de red para operar.

## Requisitos y ejecución

- Flutter estable con Dart 3.3 o superior, Android SDK y Java 17.
- `flutter pub get`
- `flutter analyze`
- `flutter test`
- `flutter run`

El APK release se genera con `flutter build apk --release`. Sin `android/key.properties` ese build **falla a propósito** con un mensaje claro (la clave es la misma de SmartTank); el debug (`flutter run`) sigue funcionando sin ella.

## Firma release (misma clave que SmartTank)

1. Smart Calculator se firma con **exactamente la misma clave que SmartTank**, para poder instalar actualizaciones encima sin perder datos. La configuración local ya está hecha: `android/key.properties` (copia del de SmartTank, fuera de git) apunta a un `.jks` que vive **fuera de este repositorio**, con respaldo en la carpeta `firma` de SmartTank. Un keystore perdido no puede reconstruirse: mantenlo con backup cifrado y acceso restringido.
2. Formato esperado de `android/key.properties` (no se versiona; nunca pegues sus valores reales en issues, logs ni commits):

```properties
storePassword=REEMPLAZAR_LOCALMENTE
keyPassword=REEMPLAZAR_LOCALMENTE
keyAlias=REEMPLAZAR_LOCALMENTE
storeFile=RUTA_ABSOLUTA_FUERA_DEL_REPO
```

3. Comprueba que el archivo existe y que `git status` no lo lista (está en `.gitignore`, junto con `*.jks`/`*.keystore`), y ejecuta `flutter clean; flutter pub get; flutter build apk --release`.
4. APK firmado: `build/app/outputs/flutter-apk/app-release.apk`. Huella SHA-256 del certificado (pública): `7b295a74daa0e4b0261784914e74daf43a3c2e9ab6d905580a37304fdd1fdf9d` — idéntica a la del APK de SmartTank. Verifica con `apksigner verify --verbose --print-certs build/app/outputs/flutter-apk/app-release.apk`.
5. No publiques el keystore ni contraseñas en el repositorio, issues, logs, artefactos o releases. En GitHub Actions usa Secrets/vars, minimiza permisos y no imprimas propiedades.

Gradle lee `android/key.properties` si existe; la configuración está en `android/app/build.gradle`. Sin esa clave, cualquier tarea de release aborta antes de compilar.

## Actualizaciones dentro de la app

La app consulta las **releases públicas del repo central `mis-aplicaciones-apk`** — `GET /repos/OscarFabianAnguchoVega242005/mis-aplicaciones-apk/releases?per_page=50` con ETag — al abrir, al volver a primer plano y cada hora (mínimo 10 min entre consultas, timeout 10 s), y se queda con la versión más alta de *esta* app (etiquetas `smart-calculator-vX.Y.Z`, ignorando borradores, pre-releases y las releases de otras apps). Si hay versión nueva: punto rojo en el botón de actualizar del AppBar y diálogo *“Smart Calculator X.Y.Z disponible”* como máximo una vez al día por versión. La descarga va con barra de progreso a la caché interna, se verifica contra el SHA-256 publicado en la release (campo `digest` del asset), el paquete y la firma, y recién ahí se abre el instalador de Android instalando **encima** de la app actual (datos conservados). Sin red o ante cualquier fallo: silencio total al abrir (la app es offline-first) y, si la descarga falla, ofrece abrir la página de releases. Constantes centralizadas en `lib/services/actualizaciones.dart` (repo central, asset `SmartCalculator.apk`, prefijo de etiqueta `smart-calculator-v`, canal `smartcalculator/instalador`). La revisión manual está en el botón de actualización del AppBar y en **Ajustes → Buscar actualizaciones** (ahí también se ve la versión actual instalada).

**Publicar una versión nueva:**

1. Sube `version` en `pubspec.yaml` (p. ej. `1.0.1+2`): el `versionName` es el que compara la app y el `versionCode` (tras el `+`) debe aumentar siempre.
2. `flutter build apk --release`, renombra el APK a `SmartCalculator.apk`.
3. Antes de subir, valida el APK a mano: `apksigner verify --print-certs` debe mostrar la huella de la sección de firma, y el paquete debe ser `com.devpro.smartcalculator` (`aapt dump badging SmartCalculator.apk | head -1`).
4. En el repo **mis-aplicaciones-apk** → *Releases → Draft a new release*: etiqueta `smart-calculator-vX.Y.Z` (sobre `main`), título `Smart Calculator X.Y.Z`, adjunta `SmartCalculator.apk` y notas de la versión; publica. GitHub calcula solo el `digest` SHA-256 del asset.
5. El repo central debe seguir **público** (la consulta es anónima). Ahí conviven, cada uno con su prefijo de etiqueta, Gestor Dinero, Lector QR Pro y Rápido Cobro.

## Moneda e idioma

La moneda es configurable en **Ajustes → Moneda**: presets COP (0 decimales), MXN/USD/CAD (2 decimales) o lista propia de denominaciones (agregar/quitar con la ✕ de cada chip). Los montos se guardan como **enteros en unidades menores** (centavos; en COP son los pesos de siempre, así que los datos existentes migran sin conversión). Cambiar de moneda reinicia el turno abierto; los cierres guardados conservan la moneda con la que se cerraron. *Efectivo suelto* y *Conteo de billetes* son excluyentes: escribir un monto suelto borra el conteo, y contar billetes pone el suelto en cero.

La interfaz está en **español e inglés** (archivos `.arb` en `lib/l10n/`, idioma según el sistema operativo; el resumen de WhatsApp sale en el idioma de la UI y con el formato de la moneda del cierre).

## Privacidad y seguridad

- Sin telemetría, analytics, login ni sincronización de datos en nube. Único permiso de red: `INTERNET`, usado **solo** para consultar las releases públicas de GitHub y descargar el APK de actualización (siempre por HTTPS, `usesCleartextTraffic="false"`); `REQUEST_INSTALL_PACKAGES` sirve únicamente para abrir el instalador de esa actualización ya verificada. Sin red, la app funciona igual. Los datos del turno y cierres se guardan como JSON versionado en las preferencias compartidas del dispositivo, sin base de datos ni cifrado a nivel de aplicación.
- Mantén actualizado el dispositivo y protégelo con bloqueo de pantalla; borra datos de la app si lo entregas a otra persona. El compartir cierre usa el selector nativo del sistema y solo transmite cuando el usuario elige una app/contacto.
- Entradas validadas: montos entre 0 y 1.000.000.000 COP; conteos entre 0 y 100.000 por denominación; solo denominaciones COP configuradas.
- No ingresar información personal de clientes en notas. El APK firmado es código ejecutable: compártelo solo en un canal confiable y verifica el certificado.
- Guardar las preferencias sin cifrado es un compromiso sencillo para facilitar operación sin cuenta; un atacante con acceso desbloqueado al dispositivo puede leer datos de la app. Para datos sensibles, requeriría cifrado y gestión de claves segura.

## Estructura

- `lib/domain/entities/shift.dart`: entidades JSON (turno, movimientos, cierres), límites y conciliación pura en enteros COP.
- `lib/domain/repositories/shift_storage_repository.dart`: abstracción `ShiftStorageRepository`; la UI nunca toca claves crudas.
- `lib/data/shared_preferences_shift_repository.dart`: implementación device-only con JSON versionado en `shared_preferences` (`smart_calc_current_shift_v1`, `smart_calc_history_v1`); JSON corrupto cae a turno vacío con marca de recuperación.
- `lib/services/actualizaciones.dart`: búsqueda de versión nueva en GitHub Releases, descarga con progreso, verificación SHA-256/paquete/firma y diálogo de instalación (canal nativo `smartcalculator/instalador`).
- `lib/presentation/`: tema oscuro, pantalla de cuatro tabs (Turno, Movimientos, Calculadora, Cierres), ajustes con borrado total, widgets (calculadora con envío en 1 toque y punto de miles, tarjeta resumen, estados Loading/Empty/Error/Success).
- `lib/main.dart`: punto de entrada mínimo.
- `test/reconciliation_test.dart`, `test/shift_storage_test.dart`, `test/formatting_test.dart`, `test/actualizaciones_test.dart` y `test/settings_screen_test.dart`: conciliación, persistencia inmediata, respaldo ante corrupción, formato de cierre WhatsApp, punto de miles, versiones/actualizaciones y ajustes.

## Limitaciones conocidas

No hay sincronización entre dispositivos ni múltiples turnos abiertos simultáneamente; el flujo de nuevo turno borra los movimientos activos, conservando los cierres. Las actualizaciones dentro de la app dependen de que el repo central `mis-aplicaciones-apk` siga público y de publicar cada release ahí con su `SmartCalculator.apk` (ver *Actualizaciones dentro de la app*); el flujo completo de descarga e instalación encima queda por probar contra la primera release publicada. Antes de publicar en Play Store, revisar firma final, accesibilidad en dispositivo objetivo, política de privacidad de distribución y pruebas de instalación en Android real.
