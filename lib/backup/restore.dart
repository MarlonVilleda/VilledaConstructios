import 'dart:convert';
import 'dart:typed_data';

import '../database.dart';

import 'backup.dart';

/// Restaura un respaldo generado por [Backup]. Usa `upsert` por tabla:
/// agrega los registros que falten y sobrescribe (por `id`) los que ya
/// existan. Nunca borra registros que no estén en el respaldo.
class Restore {
  static Map<String, dynamic> parsear(Uint8List bytes) {
    final texto = utf8.decode(bytes);
    return jsonDecode(texto) as Map<String, dynamic>;
  }

  static Future<void> restaurar(Map<String, dynamic> respaldo) async {
    final tablas = respaldo["tablas"];

    if (tablas is! Map) {
      throw Exception("El archivo de respaldo no tiene el formato esperado");
    }

    // Se restaura en el mismo orden en que se generó el respaldo, para
    // que las tablas "padre" (clientes, proyectos, etc.) existan antes
    // que las que dependen de ellas (detalle_cotizacion, detalle_factura).
    for (final tabla in Backup.tablas) {
      final filas = tablas[tabla];

      if (filas is List) {
        await DatabaseService.restaurarTabla(
          tabla,
          List<Map<String, dynamic>>.from(filas),
        );
      }
    }
  }
}
