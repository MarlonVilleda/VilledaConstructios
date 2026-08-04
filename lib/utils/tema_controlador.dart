import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Controla el modo claro/oscuro de toda la app. Cualquier widget puede
/// alternar el tema llamando a [TemaControlador.alternar]; el
/// [MaterialApp] en main.dart escucha [modo] para redibujarse.
class TemaControlador {
  static const _clavePreferencia = "modo_oscuro";

  static final ValueNotifier<ThemeMode> modo = ValueNotifier(ThemeMode.light);

  static bool get esOscuro => modo.value == ThemeMode.dark;

  /// Lee la preferencia guardada (si existe) antes de mostrar la app.
  static Future<void> cargar() async {
    final prefs = await SharedPreferences.getInstance();
    final oscuro = prefs.getBool(_clavePreferencia) ?? false;
    modo.value = oscuro ? ThemeMode.dark : ThemeMode.light;
  }

  static Future<void> alternar() async {
    modo.value = esOscuro ? ThemeMode.light : ThemeMode.dark;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_clavePreferencia, esOscuro);
  }
}
