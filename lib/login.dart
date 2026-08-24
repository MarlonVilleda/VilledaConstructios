import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'cambiar_password_obligatorio.dart';
import 'dashboard.dart';
import 'database.dart';

import 'utils/colores.dart';
import 'utils/credenciales_offline.dart';
import 'utils/inactividad_controlador.dart';
import 'utils/responsive.dart';
import 'utils/sesion_actual.dart';

class LoginPage extends StatefulWidget {
  /// true cuando se llega aquí porque InactividadControlador cerró la
  /// sesión sola, para avisarle al usuario por qué volvió al login.
  final bool cerradaPorInactividad;

  const LoginPage({super.key, this.cerradaPorInactividad = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final usuarioController = TextEditingController();
  final passwordController = TextEditingController();

  bool cargando = false;
  bool ocultarPassword = true;

  String logoUrl = "";

  @override
  void initState() {
    super.initState();
    cargarLogo();

    if (widget.cerradaPorInactividad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                "Sesión cerrada automáticamente por inactividad",
              ),
            ),
          );
      });
    }
  }

  Future<void> cargarLogo() async {
    try {
      final configuracion = await DatabaseService.obtenerConfiguracion();
      final url = (configuracion?["logo"] ?? "").toString();

      if (mounted && url.isNotEmpty) {
        setState(() {
          logoUrl = url;
        });
      }
    } catch (_) {
      // Sin conexión o sin configuración todavía: se queda con el
      // logo empacado en la app.
    }
  }

  Future<void> iniciarSesion() async {
    if (usuarioController.text.trim().isEmpty ||
        passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese usuario y contraseña")),
        );
      return;
    }

    setState(() {
      cargando = true;
    });

    final usuarioTexto = usuarioController.text.trim();

    try {
      if (await DatabaseService.usuarioBloqueado(usuarioTexto)) {
        if (!mounted) return;

        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                "Demasiados intentos fallidos. Intente de nuevo en "
                "unos minutos.",
              ),
            ),
          );

        setState(() {
          cargando = false;
        });

        return;
      }

      final passwordTexto = passwordController.text.trim();

      Map<String, dynamic>? usuario;
      bool sinConexion = false;

      try {
        usuario = await DatabaseService.login(usuarioTexto, passwordTexto);
      } on PostgrestException {
        // Error real del servidor (no de conexión): se maneja abajo
        // con el catch general, mostrando el mensaje tal cual.
        rethrow;
      } catch (_) {
        sinConexion = true;
      }

      if (!mounted) return;

      if (sinConexion) {
        // No se pudo ni siquiera contactar a Supabase: se intenta
        // entrar en modo offline con el hash guardado del último
        // login exitoso de este usuario en este dispositivo.
        final rolOffline = await CredencialesOffline.verificar(
          usuarioTexto,
          passwordTexto,
        );

        if (!mounted) return;

        if (rolOffline == null) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  "Sin conexión y no hay una sesión guardada en este "
                  "dispositivo para ese usuario",
                ),
              ),
            );
        } else {
          SesionActual.usuario = usuarioTexto;
          SesionActual.rol = rolOffline;
          SesionActual.modoOffline = true;

          InactividadControlador.registrarActividad();

          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              const SnackBar(
                content: Text(
                  "Sin conexión: entraste en modo offline con los datos "
                  "guardados en este dispositivo",
                ),
              ),
            );

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const DashboardPage()),
          );
        }
      } else if (usuario != null) {
        SesionActual.usuario = usuarioTexto;
        SesionActual.modoOffline = false;

        await DatabaseService.resetearIntentosLogin(usuarioTexto);

        try {
          SesionActual.rol = await DatabaseService.obtenerRolUsuario(
            usuarioTexto,
          );
        } catch (_) {
          // Falta correr la migración de "rol" en Supabase (u otro
          // error al consultarlo): se asume "empleado" (menor
          // privilegio) en vez de abrir acceso de administrador por
          // error.
          SesionActual.rol = "empleado";
        }

        if (!mounted) return;

        // Si un admin le reseteó la contraseña, primero debe crear
        // la suya propia antes de entrar al resto del sistema.
        final debeCambiarPassword = await DatabaseService
            .debeCambiarPassword(usuarioTexto);

        if (!mounted) return;

        if (debeCambiarPassword) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  CambiarPasswordObligatorioPage(usuario: usuarioTexto),
            ),
          );

          if (mounted) {
            setState(() {
              cargando = false;
            });
          }

          return;
        }

        // Guarda el hash local para poder entrar sin conexión la
        // próxima vez con este mismo usuario/contraseña.
        await CredencialesOffline.guardar(
          usuarioTexto,
          passwordTexto,
          SesionActual.rol,
        );

        if (!mounted) return;

        InactividadControlador.registrarActividad();

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardPage()),
        );
      } else {
        await DatabaseService.registrarIntentoFallido(usuarioTexto);

        if (!mounted) return;

        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(content: Text("Usuario o contraseña incorrectos")),
          );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  @override
  void dispose() {
    usuarioController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colores.primario, Colores.primarioOscuro],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Card(
              elevation: 10,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                width: anchoTarjeta(context, 420),
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: logoUrl.isEmpty
                          ? Image.asset(
                              "assets/images/logo.png",
                              height: 120,
                              fit: BoxFit.contain,
                            )
                          : Image.network(
                              logoUrl,
                              height: 120,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Image.asset(
                                "assets/images/logo.png",
                                height: 120,
                                fit: BoxFit.contain,
                              ),
                            ),
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      "VilledaConstructions",
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colores.primario,
                      ),
                    ),

                    const SizedBox(height: 5),

                    const Text(
                      "Sistema ERP",
                      style: TextStyle(color: Colors.grey),
                    ),

                    const SizedBox(height: 35),

                    TextField(
                      controller: usuarioController,
                      decoration: InputDecoration(
                        labelText: "Usuario",
                        prefixIcon: const Icon(Icons.person),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    TextField(
                      controller: passwordController,
                      obscureText: ocultarPassword,
                      decoration: InputDecoration(
                        labelText: "Contraseña",
                        prefixIcon: const Icon(Icons.lock),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        suffixIcon: IconButton(
                          icon: Icon(
                            ocultarPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              ocultarPassword = !ocultarPassword;
                            });
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: cargando ? null : iniciarSesion,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colores.acento,
                          foregroundColor: Colores.primarioOscuro,
                          disabledBackgroundColor: Colores.acento.withValues(
                            alpha: 0.6,
                          ),
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: cargando
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colores.primarioOscuro,
                                  strokeWidth: 3,
                                ),
                              )
                            : const Text(
                                "Iniciar Sesión",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      "© VilledaConstructions ERP",
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
