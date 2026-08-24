import 'dart:async';

import 'package:flutter/material.dart';

import '../login.dart';
import 'sesion_actual.dart';

/// Cierra la sesión automáticamente tras un período sin actividad
/// (toques, clics, scroll) para no dejar el sistema abierto con una
/// sesión iniciada si alguien deja el equipo desatendido.
///
/// Se activa/reinicia con [registrarActividad], llamado desde un
/// [Listener] en la raíz de la app (ver main.dart). Solo cuenta el
/// tiempo mientras hay una sesión iniciada (`SesionActual.usuario`
/// no vacío).
class InactividadControlador {
  static const Duration limite = Duration(minutes: 10);

  static Timer? _temporizador;
  static GlobalKey<NavigatorState>? _navigatorKey;

  static void iniciar(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
  }

  static void registrarActividad() {
    if (_navigatorKey == null || SesionActual.usuario.isEmpty) return;

    _temporizador?.cancel();
    _temporizador = Timer(limite, _cerrarSesionPorInactividad);
  }

  /// Se llama al cerrar sesión manualmente, para no dejar un
  /// temporizador corriendo de una sesión que ya terminó.
  static void detener() {
    _temporizador?.cancel();
    _temporizador = null;
  }

  static void _cerrarSesionPorInactividad() {
    final estado = _navigatorKey?.currentState;
    if (estado == null || SesionActual.usuario.isEmpty) return;

    SesionActual.usuario = "";
    SesionActual.rol = "empleado";
    SesionActual.modoOffline = false;

    estado.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const LoginPage(cerradaPorInactividad: true),
      ),
      (route) => false,
    );
  }
}
