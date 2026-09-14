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
    "categorias",
    "proveedores",
    "categorias_gasto",
    "proyectos",
    "gastos",
    "notas",
    "cotizaciones",
    "detalle_cotizacion",
    "facturas",
    "detalle_factura",
    "abonos_factura",
    "pagos",
    "deudas",
    "abonos_deuda",
    "alquileres",
    "pagos_alquiler",
    "por_cobrar",
    "abonos_por_cobrar",
  ];

  /// Descarga todas las tablas y arma el JSON del respaldo. Si una tabla
  /// falla (por ejemplo, todavía no existe o no hay permiso), no se
  /// detiene el respaldo completo: esa tabla queda vacía y se avisa.
  static Future<Map<String, dynamic>> generar() async {
    final resultado = <String, dynamic>{};
    final fallidas = <String>[];

    for (final tabla in tablas) {
      try {
        resultado[tabla] = await DatabaseService.obtenerTabla(tabla);
      } catch (e) {
        resultado[tabla] = [];
        fallidas.add(tabla);
      }
    }

    return {
      "app": "constructora_villeda_erp",
      "version": 1,
      "generado": DateTime.now().toIso8601String(),
      "tablas_fallidas": fallidas,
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
