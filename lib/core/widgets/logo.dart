import 'package:flutter/material.dart';

/// Logo de la app (diente con brillo) usado en el acceso y en el menú lateral.
class LogoApp extends StatelessWidget {
  const LogoApp({super.key, this.tamano = 72});
  final double tamano;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/icon/logo.png',
        width: tamano,
        height: tamano,
        filterQuality: FilterQuality.medium,
        semanticLabel: 'Gestión Dental',
      );
}
