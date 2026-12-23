// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../domain/repositories/shift_storage_repository.dart';
import '../l10n/app_localizations.dart';
import 'app_theme.dart';
import 'screens/home_screen.dart';

class SmartCalculatorApp extends StatelessWidget {
  const SmartCalculatorApp({super.key, required this.repository});

  final ShiftStorageRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Calculator',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: HomeScreen(repository: repository),
    );
  }
}
