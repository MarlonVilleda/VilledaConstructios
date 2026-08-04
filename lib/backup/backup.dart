import 'dart:convert';
import 'dart:typed_data';

import '../database.dart';

/// Genera un respaldo completo (JSON) de las tablas del ERP.
/// No incluye la tabla `usuarios` por seguridad (contiene contraseñas).
class Backup {
  static const List<String> tablas = [
    "clientes",
    "configuracion",
    "empleados",
    "productos",
    "proyectos",
    "gastos",
    "notas",
    "cotizaciones",
    "detalle_cotizacion",
    "facturas",
    "detalle_factura",
    "pagos",
  ];

  /// Descarga todas las tablas y arma el JSON del respaldo.
  static Future<Map<String, dynamic>> generar() async {
    final resultado = <String, dynamic>{};

    for (final tabla in tablas) {
      resultado[tabla] = await DatabaseService.obtenerTabla(tabla);
    }

    return {
      "app": "constructora_villeda_erp",
      "version": 1,
      "generado": DateTime.now().toIso8601String(),
      "tablas": resultado,
    };
  }

  /// Convierte el respaldo a bytes UTF-8, listos para guardar en disco.
  static Future<Uint8List> generarBytes() async {
    final respaldo = await generar();
    final texto = const JsonEncoder.withIndent("  ").convert(respaldo);
    return Uint8List.fromList(utf8.encode(texto));
  }
}
