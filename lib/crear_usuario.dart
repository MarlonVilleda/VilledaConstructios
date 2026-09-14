import 'package:flutter/material.dart';

import 'database.dart';
import 'utils/colores.dart';
import 'utils/responsive.dart';
import 'utils/sesion_actual.dart';

class CrearUsuarioPage extends StatefulWidget {
  const CrearUsuarioPage({super.key});

  @override
  State<CrearUsuarioPage> createState() => _CrearUsuarioPageState();
}

class _CrearUsuarioPageState extends State<CrearUsuarioPage> {
  final nombreController = TextEditingController();
  final usuarioController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmarController = TextEditingController();

  bool ocultar1 = true;
  bool ocultar2 = true;
  bool guardando = false;

  String rolSeleccionado = "empleado";

  Future<String?> pedirPasswordAdmin(String mensaje) {
    final passwordController = TextEditingController();

    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        String? error;

        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text("Confirmar identidad"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mensaje, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 15),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: "Tu contraseña",
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Text(error!, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text("Cancelar"),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (passwordController.text.isEmpty) {
                      setDialogState(() {
                        error = "Ingrese su contraseña";
                      });
                      return;
                    }

                    Navigator.pop(dialogContext, passwordController.text);
                  },
                  child: const Text("Confirmar"),
                ),
              ],
            );
          },
        );
      },
    ).whenComplete(passwordController.dispose);
  }

  Future<void> crearAdministrador() async {
    if (nombreController.text.isEmpty ||
        usuarioController.text.isEmpty ||
        passwordController.text.isEmpty ||
        confirmarController.text.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Complete todos los campos")),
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

    setState(() {
      guardando = true;
    });

    try {
      final usuario = usuarioController.text.trim();

      if (await DatabaseService.existeUsuario(usuario)) {
        if (!mounted) return;

        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(content: Text("Ese nombre de usuario ya existe")),
          );

        setState(() {
          guardando = false;
        });

        return;
      }

      await DatabaseService.crearUsuario(
        nombreController.text.trim(),
        usuario,
        passwordController.text,
      );

      // crear_usuario ya deja al usuario nuevo como "empleado" por
      // defecto, así que solo hace falta un paso extra si se eligió
      // "Administrador". Ese cambio de rol exige confirmar tu propia
      // contraseña (ver supabase_migracion_seguridad_usuarios.sql).
      if (rolSeleccionado == "admin") {
        final passwordAdmin = await pedirPasswordAdmin(
          "Vas a crear a \"$usuario\" como Administrador. Confirma tu "
          "contraseña para continuar.",
        );

        if (passwordAdmin != null && mounted) {
          try {
            await DatabaseService.actualizarRolUsuario(
              SesionActual.usuario,
              passwordAdmin,
              usuario,
              "admin",
            );
          } catch (e) {
            if (!mounted) return;

            ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    "El usuario se creó como Empleado: no se pudo "
                    "asignar el rol de Administrador ($e)",
                  ),
                ),
              );
          }
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Usuario creado correctamente")),
        );

      Navigator.pop(context, true);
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
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        title: const Text("Crear Usuario"),
      ),
      body: Center(
        child: Container(
          width: anchoTarjeta(context, 450),
          padding: const EdgeInsets.all(30),
          decoration: BoxDecoration(
            color: context.colorFondoTarjeta,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [BoxShadow(blurRadius: 20, color: Colors.black12)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.admin_panel_settings,
                size: 90,
                color: Color(0xff163A5F),
              ),

              const SizedBox(height: 15),

              const Text(
                "Crear Usuario",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 30),

              TextField(
                controller: nombreController,
                decoration: const InputDecoration(
                  labelText: "Nombre completo",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),

              const SizedBox(height: 15),

              TextField(
                controller: usuarioController,
                decoration: const InputDecoration(
                  labelText: "Usuario",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.account_circle),
                ),
              ),

              const SizedBox(height: 15),

              TextField(
                controller: passwordController,
                obscureText: ocultar1,
                maxLength: 8,
                decoration: InputDecoration(
                  labelText: "Contraseña",
                  helperText: "Entre 4 y 8 caracteres",
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      ocultar1 ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        ocultar1 = !ocultar1;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 15),

              TextField(
                controller: confirmarController,
                obscureText: ocultar2,
                maxLength: 8,
                decoration: InputDecoration(
                  labelText: "Confirmar contraseña",
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      ocultar2 ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        ocultar2 = !ocultar2;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(height: 15),

              DropdownButtonFormField<String>(
                initialValue: rolSeleccionado,
                decoration: const InputDecoration(
                  labelText: "Rol",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                ),
                items: const [
                  DropdownMenuItem(value: "empleado", child: Text("Empleado")),
                  DropdownMenuItem(value: "admin", child: Text("Administrador")),
                ],
                onChanged: (value) {
                  setState(() {
                    rolSeleccionado = value!;
                  });
                },
              ),

              const SizedBox(height: 25),

              if (guardando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: CircularProgressIndicator(),
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save),
                    label: const Text("Crear Usuario"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff163A5F),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: crearAdministrador,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
