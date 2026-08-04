/// Guarda el rol del usuario que inició sesión (se asigna una sola vez
/// en login.dart) para que cualquier pantalla pueda consultarlo sin
/// tener que pasarlo por constructores, igual que TemaControlador hace
/// con el tema. Se reinicia a "admin" en cada arranque de la app hasta
/// que login.dart lo actualice tras un inicio de sesión exitoso.
class SesionActual {
  static String rol = "admin";

  static bool get esAdmin => rol == "admin";
}
