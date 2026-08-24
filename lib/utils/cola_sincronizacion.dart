import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database.dart';

class _OperacionPendiente {
  final String tabla;
  final String tipo; // 'crear' | 'editar'
  final int? id; // solo para 'editar'
  final Map<String, dynamic> datos;

  _OperacionPendiente({
    required this.tabla,
    required this.tipo,
    required this.datos,
    this.id,
  });

  Map<String, dynamic> toJson() => {
    'tabla': tabla,
    'tipo': tipo,
    'id': id,
    'datos': datos,
  };

  factory _OperacionPendiente.fromJson(Map<String, dynamic> json) {
    return _OperacionPendiente(
      tabla: json['tabla'] as String,
      tipo: json['tipo'] as String,
      id: json['id'] as int?,
      datos: Map<String, dynamic>.from(json['datos'] as Map),
    );
  }
}

/// Cola de escrituras pendientes por falta de conexión: en vez de
/// perder un registro que no se pudo subir en el momento (porque no
/// hay señal), se guarda aquí en el dispositivo hasta poder
/// sincronizarlo. Se sincroniza sola al abrir/reanudar la app, con
/// un reintento periódico mientras está abierta, o al presionar
/// "Sincronizar ahora"/el contador de pendientes.
///
/// Alcance: clientes, productos, empleados, proyectos, gastos, pagos
/// y notas (crear/editar). Cotizaciones, facturas y abonos siguen
/// requiriendo conexión: tienen líneas de detalle que dependen del
/// id que genera el servidor al crear el registro padre, y crearlas
/// sin conexión necesitaría reconciliar esos ids después — mucho más
/// riesgo de dejar datos inconsistentes.
class ColaSincronizacion {
  static const _clave = "cola_sincronizacion";

  static final ValueNotifier<int> pendientes = ValueNotifier(0);
  static bool _sincronizando = false;

  static Future<List<_OperacionPendiente>> _leerCola() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final texto = prefs.getString(_clave);
      if (texto == null) return [];

      final lista = jsonDecode(texto) as List;
      return lista
          .map(
            (e) => _OperacionPendiente.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _guardarCola(List<_OperacionPendiente> cola) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _clave,
      jsonEncode(cola.map((e) => e.toJson()).toList()),
    );
    pendientes.value = cola.length;
  }

  static Future<void> _encolar(
    String tabla,
    String tipo,
    Map<String, dynamic> datos, {
    int? id,
  }) async {
    final cola = await _leerCola();
    cola.add(_OperacionPendiente(tabla: tabla, tipo: tipo, datos: datos, id: id));
    await _guardarCola(cola);
  }

  static Future<void> actualizarContador() async {
    pendientes.value = (await _leerCola()).length;
  }

  /// Intenta guardar llamando a [operacion]. Si falla por un error
  /// real del servidor (PostgrestException: dato inválido, permisos,
  /// etc.) lo relanza tal cual, para que la pantalla lo muestre. Si
  /// falla por cualquier otra razón (se asume falta de conexión), en
  /// vez de perder el registro lo encola para subirlo después.
  ///
  /// Devuelve true si quedó pendiente de sincronizar (no se guardó
  /// todavía en el servidor), false si se guardó de una vez.
  static Future<bool> intentarOEncolar({
    required Future<void> Function() operacion,
    required String tabla,
    required String tipo,
    required Map<String, dynamic> datos,
    int? id,
  }) async {
    try {
      await operacion();
      return false;
    } on PostgrestException {
      rethrow;
    } catch (_) {
      await _encolar(tabla, tipo, datos, id: id);
      return true;
    }
  }

  /// Igual que encolar una nota (no tiene una operación en línea
  /// separada que intentar primero desde el llamador, así que se
  /// resuelve todo aquí).
  static Future<bool> guardarNota(Map<String, dynamic> datos) async {
    return intentarOEncolar(
      operacion: () => DatabaseService.insertarNota(datos),
      tabla: 'notas',
      tipo: 'crear',
      datos: datos,
    );
  }

  /// Aplica una operación de la cola llamando directamente al método
  /// correspondiente de DatabaseService (sin volver a pasar por
  /// [intentarOEncolar], para no re-encolar en bucle si sigue sin
  /// haber conexión).
  static Future<void> _aplicar(_OperacionPendiente op) async {
    switch (op.tabla) {
      case 'clientes':
        if (op.tipo == 'crear') {
          await DatabaseService.insertarCliente(op.datos);
        } else {
          await DatabaseService.actualizarCliente(op.id!, op.datos);
        }
        break;
      case 'productos':
        if (op.tipo == 'crear') {
          await DatabaseService.insertarProducto(op.datos);
        } else {
          await DatabaseService.actualizarProducto(op.id!, op.datos);
        }
        break;
      case 'empleados':
        if (op.tipo == 'crear') {
          await DatabaseService.insertarEmpleado(op.datos);
        } else {
          await DatabaseService.actualizarEmpleado(op.id!, op.datos);
        }
        break;
      case 'proyectos':
        if (op.tipo == 'crear') {
          await DatabaseService.insertarProyecto(op.datos);
        } else {
          await DatabaseService.actualizarProyecto(op.id!, op.datos);
        }
        break;
      case 'gastos':
        if (op.tipo == 'crear') {
          await DatabaseService.insertarGasto(op.datos);
        } else {
          await DatabaseService.actualizarGasto(op.id!, op.datos);
        }
        break;
      case 'pagos':
        if (op.tipo == 'crear') {
          await DatabaseService.insertarPago(op.datos);
        } else {
          await DatabaseService.actualizarPago(op.id!, op.datos);
        }
        break;
      case 'notas':
        await DatabaseService.insertarNota(op.datos);
        break;
    }
  }

  /// Intenta subir todo lo pendiente, en el orden en que se creó. Se
  /// detiene en el primer error (se asume que sigue sin conexión) y
  /// deja el resto en la cola para el próximo intento.
  static Future<void> sincronizar() async {
    if (_sincronizando) return;
    _sincronizando = true;

    try {
      var cola = await _leerCola();

      while (cola.isNotEmpty) {
        try {
          await _aplicar(cola.first);
          cola = cola.sublist(1);
          await _guardarCola(cola);
        } catch (_) {
          break;
        }
      }
    } finally {
      _sincronizando = false;
    }
  }
}
