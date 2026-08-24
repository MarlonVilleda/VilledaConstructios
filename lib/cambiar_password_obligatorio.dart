import 'package:flutter/material.dart';

import 'dashboard.dart';
import 'database.dart';

import 'utils/colores.dart';
import 'utils/credenciales_offline.dart';
import 'utils/inactividad_controlador.dart';
import 'utils/responsive.dart';
import 'utils/sesion_actual.dart';

/// Se muestra justo después de iniciar sesión con una contraseña que
/// un admin reseteó: la persona debe elegir su propia contraseña
/// antes de poder usar el resto del sistema. No tiene forma de
/// saltarse esta pantalla (ni botón de regreso ni back del sistema).
class CambiarPasswordObligatorioPage extends StatefulWidget {
  final String usuario;

  const CambiarPasswordObligatorioPage({super.key, required this.usuario});

  @override
  State<CambiarPasswordObligatorioPage> createState() =>
      _CambiarPasswordObligatorioPageState();
}

class _CambiarPasswordObligatorioPageState
    extends State<CambiarPasswordObligatorioPage> {
  final passwordController = TextEditingController();
  final confirmarController = TextEditingController();

  bool ocultar1 = true;
  bool ocultar2 = true;
  bool guardando = false;

  Future<void> guardar() async {
    if (passwordController.text.length < 4 ||
        passwordController.text.length > 8) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text("La contraseña debe tener entre 4 y 8 caracteres"),
          ),
        );
      return;
    }

    if (passwordController.text != confirmarController.text) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Las contraseñas no coinciden")),
        );
      return;
    }

    setState(() {
      guardando = true;
    });

    try {
      await DatabaseService.cambiarPasswordPropia(
        widget.usuario,
        passwordController.text,
      );

      await CredencialesOffline.guardar(
        widget.usuario,
        passwordController.text,
        SesionActual.rol,
      );

      if (!mounted) return;

      InactividadControlador.registrarActividad();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardPage()),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        guardando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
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
                      const Icon(
                        Icons.lock_reset,
                        size: 60,
                        color: Colores.primario,
                      ),
                      const SizedBox(height: 15),
                      const Text(
                        "Crea tu nueva contraseña",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colores.primario,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "Por seguridad, crea una contraseña nueva antes "
                        "de continuar.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 30),
                      TextField(
                        controller: passwordController,
                        obscureText: ocultar1,
                        maxLength: 8,
                        decoration: InputDecoration(
                          labelText: "Nueva contraseña",
                          helperText: "Entre 4 y 8 caracteres",
                          prefixIcon: const Icon(Icons.lock),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              ocultar1
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () {
                              setState(() {
                                ocultar1 = !ocultar1;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: confirmarController,
                        obscureText: ocultar2,
                        maxLength: 8,
                        decoration: InputDecoration(
                          labelText: "Confirmar contraseña",
                          prefixIcon: const Icon(Icons.lock),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          suffixIcon: IconButton(
                            icon: Icon(
                              ocultar2
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () {
                              setState(() {
                                ocultar2 = !ocultar2;
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: guardando ? null : guardar,
                          child: guardando
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 3,
                                  ),
                                )
                              : const Text(
                                  "Guardar y continuar",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    passwordController.dispose();
    confirmarController.dispose();
    super.dispose();
  }
}
