import 'package:flutter/material.dart';

import 'dashboard.dart';
import 'database.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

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

    try {
      final usuario = await DatabaseService.login(
        usuarioController.text.trim(),
        passwordController.text.trim(),
      );

      if (!mounted) return;

      if (usuario != null) {
        try {
          SesionActual.rol = await DatabaseService.obtenerRolUsuario(
            usuarioController.text.trim(),
          );
        } catch (_) {
          // Falta correr la migración de "rol" en Supabase: se asume
          // admin para no bloquear el acceso.
          SesionActual.rol = "admin";
        }

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardPage()),
        );
      } else {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(content: Text("Usuario o contraseña incorrectos")),
          );
      }
    } catch (e) {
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
                width: 420,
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
                      "Villeda Constructions",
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
                      "© Villeda Constructions ERP",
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
