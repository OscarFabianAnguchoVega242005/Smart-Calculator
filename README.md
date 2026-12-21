# Smart Calculator

App Flutter offline-first para el turno de caja de un comercio colombiano. Registra fondo de apertura, ventas y compras, cuenta billetes/monedas en COP, calcula diferencia, realiza operaciones manuales y guarda cierres para compartir en español.

**Identidad Android:** `com.devpro.smartcalculator` (se instala junto a otras apps sin colisionar). Moneda representada con enteros COP; no se usa `double` para dinero. Persistencia local sin base de datos: JSON versionado en shared_preferences del dispositivo (`smart_calc_current_shift_v1` y `smart_calc_history_v1`), igual que Gestor-Dinero-app; no se requiere cuenta ni conexión de red para operar.

## Requisitos y ejecución

- Flutter estable con Dart 3.3 o superior, Android SDK y Java 17.
- `flutter pub get`
- `flutter analyze`
- `flutter test`
- `flutter run`

El APK release se genera con `flutter build apk --release`. Sin `key.properties`, el Gradle usa firma debug **solo para compilación local**, no es apta para distribución. Para publicar, configura la firma release de abajo primero.

## Firma release y GitHub Releases

1. Genera o recibe el keystore de distribución alineado con SmartTank. Si ya existe, **reutiliza exactamente ese keystore y alias** para preservar continuidad de firma. Guárdalo fuera del repo, con backup cifrado y acceso restringido. Un keystore perdido no puede reconstruirse.
2. Crea `android/key.properties` local (no se versiona):

```properties
storePassword=REEMPLAZAR_LOCALMENTE
keyPassword=REEMPLAZAR_LOCALMENTE
keyAlias=REEMPLAZAR_LOCALMENTE
storeFile=C:/ruta/segura/externa/al/repo/smarttank-release.jks
```

3. Comprueba que el archivo existe, revisa que `key.properties` y el `.jks` NO se incluyan en el commit, y ejecuta `flutter clean; flutter pub get; flutter build apk --release`.
4. APK firmado: `build/app/outputs/flutter-apk/app-release.apk`. Verifica antes de distribuir con `apksigner verify --verbose --print-certs build/app/outputs/flutter-apk/app-release.apk` y compara el certificado SHA-256 con el de SmartTank.
5. Crea un tag/versionado y adjunta el APK a GitHub Releases. No publiques el keystore ni contraseñas en el repositorio, issues, logs, artefactos o release. En GitHub Actions usa Secrets, minimiza permisos y no imprimas propiedades.

Gradle carga propiedades opcionales de `android/key.properties`; la configuración release está en `android/app/build.gradle`. El keystore y las credenciales no se incluyen en el proyecto.

## Privacidad y seguridad

- Sin telemetría, analytics, login, permisos de red ni sincronización en nube. Los datos del turno y cierres se guardan como JSON versionado en las preferencias compartidas del dispositivo, sin base de datos ni cifrado a nivel de aplicación.
- Mantén actualizado el dispositivo y protégelo con bloqueo de pantalla; borra datos de la app si lo entregas a otra persona. El compartir cierre usa el selector nativo del sistema y solo transmite cuando el usuario elige una app/contacto.
- Entradas validadas: montos entre 0 y 1.000.000.000 COP; conteos entre 0 y 100.000 por denominación; solo denominaciones COP configuradas.
- No ingresar información personal de clientes en notas. El APK firmado es código ejecutable: compártelo solo en un canal confiable y verifica el certificado.
- Guardar las preferencias sin cifrado es un compromiso sencillo para facilitar operación sin cuenta; un atacante con acceso desbloqueado al dispositivo puede leer datos de la app. Para datos sensibles, requeriría cifrado y gestión de claves segura.

## Estructura

- `lib/domain/entities/shift.dart`: entidades JSON (turno, movimientos, cierres), límites y conciliación pura en enteros COP.
- `lib/domain/repositories/shift_storage_repository.dart`: abstracción `ShiftStorageRepository`; la UI nunca toca claves crudas.
- `lib/data/shared_preferences_shift_repository.dart`: implementación device-only con JSON versionado en `shared_preferences` (`smart_calc_current_shift_v1`, `smart_calc_history_v1`); JSON corrupto cae a turno vacío con marca de recuperación.
- `lib/presentation/`: tema oscuro, pantalla de cuatro tabs (Turno, Movimientos, Calculadora, Cierres) y widgets (calculadora con envío en 1 toque, estados Loading/Empty/Error/Success).
- `lib/main.dart`: punto de entrada mínimo.
- `test/reconciliation_test.dart` y `test/shift_storage_test.dart`: conciliación, persistencia inmediata, respaldo ante corrupción y formato de cierre WhatsApp.

## Limitaciones conocidas

No hay sincronización entre dispositivos ni múltiples turnos abiertos simultáneamente; el flujo de nuevo turno borra los movimientos activos, conservando los cierres. Antes de publicar en Play Store, revisar firma final, accesibilidad en dispositivo objetivo, política de privacidad de distribución y pruebas de instalación en Android real.
