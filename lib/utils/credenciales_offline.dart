import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Permite entrar al sistema sin conexión, guardando un hash local
/// (no la contraseña en texto plano) del último inicio de sesión
/// exitoso de cada usuario en este dispositivo.
///
/// Aviso de seguridad: esto significa que, si alguien roba o accede
/// físicamente al dispositivo, el hash guardado queda ahí para
/// intentar adivinarlo sin límite de intentos (a diferencia del login
/// en línea, que si tiene ese límite). Es un costo aceptado a cambio
/// de poder trabajar sin señal; no se recomienda para dispositivos
/// compartidos o poco seguros.
class CredencialesOffline {
  static String _claveHash(String usuario) => "offline_hash_$usuario";
  static String _claveRol(String usuario) => "offline_rol_$usuario";

  static String _hashear(String usuario, String password) {
    return sha256.convert(utf8.encode("$usuario:$password")).toString();
  }

  /// Se llama tras un login exitoso en línea, para poder entrar sin
  /// conexión la próxima vez con el mismo usuario/contraseña.
  static Future<void> guardar(
    String usuario,
    String password,
    String rol,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_claveHash(usuario), _hashear(usuario, password));
    await prefs.setString(_claveRol(usuario), rol);
  }

  /// Devuelve el rol guardado si [usuario]/[password] coinciden con
  /// el último login exitoso de ese usuario en este dispositivo, o
  /// null si no hay nada guardado o no coincide.
  static Future<String?> verificar(String usuario, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final hashGuardado = prefs.getString(_claveHash(usuario));

    if (hashGuardado == null) return null;
    if (hashGuardado != _hashear(usuario, password)) return null;

    return prefs.getString(_claveRol(usuario)) ?? "empleado";
  }
}
