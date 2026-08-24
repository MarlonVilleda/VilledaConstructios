import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Cache local simple (JSON en SharedPreferences) de la última lista
/// descargada de cada tabla, para poder seguir viéndola aunque no
/// haya conexión en ese momento.
class CacheLocal {
  static String _clave(String tabla) => "cache_$tabla";

  static Future<void> guardar(
    String tabla,
    List<Map<String, dynamic>> datos,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_clave(tabla), jsonEncode(datos));
    } catch (_) {
      // Guardar el cache es "mejor esfuerzo": si falla, no debe
      // interrumpir el uso normal de la pantalla.
    }
  }

  /// null si nunca se guardó cache para [tabla] o si está corrupto.
  static Future<List<Map<String, dynamic>>?> leer(String tabla) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final texto = prefs.getString(_clave(tabla));
      if (texto == null) return null;

      final lista = jsonDecode(texto) as List;
      return lista.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return null;
    }
  }
}
