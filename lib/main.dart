// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'data/shared_preferences_shift_repository.dart';
import 'domain/entities/shift.dart';
import 'presentation/smart_calculator_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Datos de fecha para la moneda por defecto, los presets configurables
  // y los idiomas de la UI (la app debe poder formatear cualquier cierre).
  final Set<String> locales = <String>{
    'es',
    'en',
    for (final CurrencyConfig p in CurrencyConfig.presets) p.locale,
  };
  for (final String locale in locales) {
    await initializeDateFormatting(locale);
  }
  runApp(
    SmartCalculatorApp(
      repository: SharedPreferencesShiftRepository.sharedPreferences(),
    ),
  );
}
