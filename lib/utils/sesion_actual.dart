/// Guarda el usuario y el rol de quien inició sesión (se asignan una
/// sola vez en login.dart) para que cualquier pantalla pueda
/// consultarlos sin tener que pasarlos por constructores, igual que
/// TemaControlador hace con el tema. Se reinicia a "empleado" (menor
/// privilegio) en cada arranque de la app hasta que login.dart lo
/// actualice tras un inicio de sesión exitoso.
class SesionActual {
  static String usuario = "";
  static String rol = "empleado";

  /// true cuando se entró sin conexión (login validado contra el
  /// hash local en vez del servidor). Se usa para avisar en la UI y
  /// para que el resto de la app sepa que probablemente esté
  /// trabajando con datos en cache y una cola de sincronización.
  static bool modoOffline = false;

  static bool get esAdmin => rol == "admin";
}
