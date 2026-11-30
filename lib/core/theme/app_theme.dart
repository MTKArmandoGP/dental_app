import 'package:flutter/material.dart';

/// Colores de los mockups.
class AppColores {
  static const primario = Color(0xFF0E7C86);
  static const oscuro = Color(0xFF0B3B45);
  static const primarioClaro = Color(0xFFE3F2F3);
  static const acento = Color(0xFFF26B5B);
  static const exito = Color(0xFF2E9E6A);
  static const exitoClaro = Color(0xFFE3F4EC);
  static const aviso = Color(0xFFD98E04);
  static const avisoClaro = Color(0xFFFDF2DC);
  static const peligro = Color(0xFFD64545);
  static const peligroClaro = Color(0xFFFCE8E8);
  static const azul = Color(0xFF3B6FD8);
  static const azulClaro = Color(0xFFE6EEFC);
  static const morado = Color(0xFF8B5CF6);
  static const fondo = Color(0xFFF4F7F9);
  static const borde = Color(0xFFE2E8ED);
  static const texto = Color(0xFF1B2A33);
  static const tenue = Color(0xFF6B7C87);
  static const gris = Color(0xFFEEF1F3);
  static const whatsapp = Color(0xFF25D366);
}

ThemeData temaClaro() {
  final esquema = ColorScheme.fromSeed(
    seedColor: AppColores.primario,
    primary: AppColores.primario,
    secondary: AppColores.oscuro,
    error: AppColores.peligro,
    surface: Colors.white,
  );
  final redondeo = BorderRadius.circular(12);
  const bordeCampo = BorderSide(color: AppColores.borde);

  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: AppColores.fondo,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColores.fondo,
      foregroundColor: AppColores.texto,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColores.texto),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: redondeo, borderSide: bordeCampo),
      enabledBorder: OutlineInputBorder(borderRadius: redondeo, borderSide: bordeCampo),
      focusedBorder: OutlineInputBorder(borderRadius: redondeo, borderSide: const BorderSide(color: AppColores.primario, width: 1.6)),
      labelStyle: const TextStyle(color: AppColores.tenue),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: RoundedRectangleBorder(borderRadius: redondeo),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 46),
        foregroundColor: AppColores.primario,
        side: const BorderSide(color: AppColores.primario, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: redondeo),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      side: const BorderSide(color: AppColores.borde),
      backgroundColor: Colors.white,
      selectedColor: AppColores.primario,
      // El color es obligatorio: si falta, Flutter no usa el de por defecto y el texto sale blanco.
      labelStyle: const TextStyle(fontSize: 13, color: AppColores.texto),
      secondaryLabelStyle: const TextStyle(fontSize: 13, color: Colors.white),
      iconTheme: const IconThemeData(color: AppColores.primario, size: 18),
      checkmarkColor: Colors.white,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColores.primarioClaro,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 11.5,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
          color: s.contains(WidgetState.selected) ? AppColores.primario : AppColores.tenue,
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColores.borde, space: 1),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
