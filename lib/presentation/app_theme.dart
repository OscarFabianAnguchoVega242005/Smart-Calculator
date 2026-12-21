// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

/// Paleta oscura de Smart Calculator (ámbar zinc + verde acento).
const Color appBackground = Color(0xFF09090B);
const Color appSurface = Color(0xFF111113);
const Color hairlineBorder = Color(0xFF303036);
const Color accentColor = Color(0xFF65D6A2);
const Color mutedColor = Color(0xFFA1A1AA);
const Color dangerColor = Color(0xFFFF7777);
const Color purchaseColor = Color(0xFFFFA56B);

ThemeData buildAppTheme() {
  final OutlineInputBorder enabled = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: hairlineBorder),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: appBackground,
    colorScheme: const ColorScheme.dark(
      primary: accentColor,
      surface: appSurface,
      error: dangerColor,
    ),
    textTheme: const TextTheme(
      titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      bodyMedium: TextStyle(fontSize: 14),
      labelSmall: TextStyle(fontSize: 12, color: mutedColor),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: appSurface,
      border: enabled,
      enabledBorder: enabled,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: accentColor, width: 1.5),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: appSurface,
      selectedItemColor: accentColor,
      unselectedItemColor: mutedColor,
      type: BottomNavigationBarType.fixed,
    ),
  );
}
