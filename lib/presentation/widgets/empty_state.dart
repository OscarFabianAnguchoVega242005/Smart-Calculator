// El SDK 3.50 pre-release de esta maquina marca flutter/material
// como deprecado hacia un paquete inexistente en Flutter estable;
// se mantiene la importacion estandar.
// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../app_theme.dart';

/// Estado vacío reutilizable (sin movimientos / sin cierres).
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.icon});

  final String message;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: appSurface,
                shape: BoxShape.circle,
                border: Border.all(color: hairlineBorder),
              ),
              child: Icon(
                icon ?? Icons.inbox_outlined,
                size: 32,
                color: mutedColor,
              ),
            ),
            const SizedBox(height: spaceLg),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: mutedColor, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
