import 'package:flutter/material.dart';

/// Colores de la marca Cerámicas El Brazil.
class Marca {
  static const navy = Color(0xFF0B1B33);
  static const azul = Color(0xFF0A47A8);
  static const azulClaro = Color(0xFFE8EFFB);
  static const amarillo = Color(0xFFF5C400);
  static const fondo = Color(0xFFF4F6FA);
  static const linea = Color(0xFFE3E8F0);
  static const gris = Color(0xFF6B7280);
  static const verde = Color(0xFF15803D);
  static const verdeClaro = Color(0xFFDCFCE7);
  static const rojo = Color(0xFFB91C1C);
  static const rojoClaro = Color(0xFFFEE2E2);
  static const ambar = Color(0xFF92400E);
  static const ambarClaro = Color(0xFFFEF3C7);
  static const whatsapp = Color(0xFF16A34A);
  static const menuTexto = Color(0xFFC9D3E3);
  static const menuSeccion = Color(0xFF6E7F9C);
}

ThemeData temaApp() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Marca.azul,
      primary: Marca.azul,
      secondary: Marca.amarillo,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: Marca.fondo,
    fontFamily: 'Segoe UI',
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: Marca.navy, displayColor: Marca.navy),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Marca.linea)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Marca.linea)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Marca.azul, width: 1.5)),
      labelStyle: const TextStyle(color: Marca.gris),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: Marca.azul,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Marca.azul,
        side: const BorderSide(color: Marca.azul),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    dividerColor: Marca.linea,
  );
}
