// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

/// Paleta oscura de Smart Calculator (zinc + verde acento).
const Color appBackground = Color(0xFF09090B);
const Color appSurface = Color(0xFF111113);
const Color appSurfaceHigh = Color(0xFF18181B);
const Color hairlineBorder = Color(0xFF303036);
const Color accentColor = Color(0xFF65D6A2);
const Color mutedColor = Color(0xFFA1A1AA);
const Color dangerColor = Color(0xFFFF7777);
const Color purchaseColor = Color(0xFFFFA56B);

/// Tokens de espaciado y forma.
const double spaceXs = 4;
const double spaceSm = 8;
const double spaceMd = 12;
const double spaceLg = 16;
const double spaceXl = 24;
const double radiusMd = 14;
const double radiusLg = 18;

/// Tamaño mínimo táctil para el pulgar (dp).
const double minTouch = 48;

ThemeData buildAppTheme() {
  final OutlineInputBorder enabled = OutlineInputBorder(
    borderRadius: BorderRadius.circular(radiusMd),
    borderSide: const BorderSide(color: hairlineBorder),
  );
  final RoundedRectangleBorder buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(radiusMd),
  );
  const Size touch = Size(minTouch, minTouch);

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: appBackground,
    colorScheme: const ColorScheme.dark(
      primary: accentColor,
      onPrimary: Color(0xFF04140D),
      surface: appSurface,
      error: dangerColor,
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 38,
        fontWeight: FontWeight.w300,
        fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
      ),
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      bodyMedium: TextStyle(fontSize: 14, height: 1.35),
      labelSmall: TextStyle(fontSize: 12, color: mutedColor),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: appBackground,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: appSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusLg),
        side: const BorderSide(color: hairlineBorder),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      minVerticalPadding: spaceSm,
      contentPadding: EdgeInsets.symmetric(horizontal: spaceLg),
    ),
    dividerTheme: const DividerThemeData(
      color: hairlineBorder,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: appSurface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: spaceLg,
        vertical: spaceMd,
      ),
      border: enabled,
      enabledBorder: enabled,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMd),
        borderSide: const BorderSide(color: accentColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMd),
        borderSide: const BorderSide(color: dangerColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radiusMd),
        borderSide: const BorderSide(color: dangerColor, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: touch,
        shape: buttonShape,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: touch,
        shape: buttonShape,
        elevation: 0,
        backgroundColor: appSurfaceHigh,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: touch,
        shape: buttonShape,
        side: const BorderSide(color: hairlineBorder),
        foregroundColor: Colors.white,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: touch,
        shape: buttonShape,
        foregroundColor: accentColor,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: touch),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: appSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: hairlineBorder),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: appSurfaceHigh,
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusMd),
        side: const BorderSide(color: hairlineBorder),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: appSurface,
      selectedItemColor: accentColor,
      unselectedItemColor: mutedColor,
      type: BottomNavigationBarType.fixed,
      showUnselectedLabels: true,
      selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      unselectedLabelStyle: TextStyle(fontSize: 12),
    ),
  );
}
