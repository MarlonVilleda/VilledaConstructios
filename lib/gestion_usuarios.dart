import 'package:flutter/material.dart';

import 'crear_usuario.dart';
import 'database.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';
import 'widgets/titulo_pagina.dart';

/// Gestión de usuarios (solo admin): ver quién tiene acceso, cambiar
/// su rol, y resetear su contraseña sin necesidad de correo. Crear un
/// usuario nuevo sigue haciéndose en CrearUsuarioPage.
class GestionUsuariosPage extends StatefulWidget {
  const GestionUsuariosPage({super.key});

  @override
  State<GestionUsuariosPage> createState() => _GestionUsuariosPageState();
}

class _GestionUsuariosPageState extends State<GestionUsuariosPage> {
  List<Map<String, dynamic>> usuarios = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarUsuarios();
  }

  Future<void> cargarUsuarios() async {
    setState(() {
      cargando = true;
    });

    try {
      usuarios = await DatabaseService.obtenerUsuarios();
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

  Future<void> nuevoUsuario() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CrearUsuarioPage()),
    );

    if (resultado == true) {
      cargarUsuarios();
    }
  }

  /// Cambiar el rol de alguien (por ejemplo, ascender a administrador)
  /// exige confirmar la contraseña de quien está haciendo el cambio,
  /// igual que un login: así, ni siquiera con la clave pública de la
  /// app se puede ascender a nadie sin conocer esa contraseña.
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

  Future<void> cambiarRol(String usuario, String rolNuevo) async {
    final nombreRol = rolNuevo == "admin" ? "Administrador" : "Empleado";

    final passwordAdmin = await pedirPasswordAdmin(
      "Vas a cambiar el rol de \"$usuario\" a \"$nombreRol\". "
      "Confirma tu contraseña para continuar.",
    );

    if (passwordAdmin == null || !mounted) return;

    try {
      await DatabaseService.actualizarRolUsuario(
        SesionActual.usuario,
        passwordAdmin,
        usuario,
        rolNuevo,
      );
      cargarUsuarios();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> resetearPassword(String usuario) async {
    final passwordController = TextEditingController();
    final confirmarController = TextEditingController();

    final nuevaPassword = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        String? error;

        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text("Resetear contraseña de $usuario"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "Esta será una contraseña temporal: en cuanto la "
                    "persona inicie sesión con ella, se le pedirá crear "
                    "su propia contraseña antes de continuar.",
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: passwordController,
                    obscureText: true,
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: "Nueva contraseña",
                      helperText: "Entre 4 y 8 caracteres",
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: confirmarController,
                    obscureText: true,
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: "Confirmar contraseña",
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
                    if (passwordController.text.length < 4 ||
                        passwordController.text.length > 8) {
                      setDialogState(() {
                        error = "Debe tener entre 4 y 8 caracteres";
                      });
                      return;
                    }

                    if (passwordController.text != confirmarController.text) {
                      setDialogState(() {
                        error = "Las contraseñas no coinciden";
                      });
                      return;
                    }

                    Navigator.pop(dialogContext, passwordController.text);
                  },
                  child: const Text("Resetear"),
                ),
              ],
            );
          },
        );
      },
    );

    passwordController.dispose();
    confirmarController.dispose();

    if (nuevaPassword == null || !mounted) return;

    try {
      await DatabaseService.resetearPassword(usuario, nuevaPassword);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text("Contraseña de $usuario actualizada")),
        );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              "No se pudo resetear la contraseña. ¿Ya corriste "
              "supabase_migracion_login_seguro.sql? ($e)",
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Gestión de Usuarios"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevoUsuario,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.person_add),
        label: const Text("Nuevo Usuario"),
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TituloPagina(
                    titulo: "Gestión de Usuarios",
                    subtitulo:
                        "Cambia el rol de un usuario o resetea su "
                        "contraseña sin necesidad de correo",
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                        side: const BorderSide(color: Color(0xffE2E8F0)),
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SingleChildScrollView(
                          child: DataTable(
                            headingRowColor: WidgetStateProperty.all(
                              context.colorFondoSuave,
                            ),
                            columns: const [
                              DataColumn(
                                label: Text(
                                  "Nombre",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  "Usuario",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  "Rol",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              DataColumn(
                                label: Text(
                                  "Acciones",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                            rows: usuarios.map((fila) {
                              final usuario = fila["usuario"]?.toString() ?? "";
                              final rol = fila["rol"]?.toString() ?? "empleado";

                              return DataRow(
                                cells: [
                                  DataCell(Text(fila["nombre"]?.toString() ?? "")),
                                  DataCell(Text(usuario)),
                                  DataCell(
                                    DropdownButton<String>(
                                      value: rol,
                                      items: const [
                                        DropdownMenuItem(
                                          value: "empleado",
                                          child: Text("Empleado"),
                                        ),
                                        DropdownMenuItem(
                                          value: "admin",
                                          child: Text("Administrador"),
                                        ),
                                      ],
                                      onChanged: (valor) {
                                        if (valor != null) {
                                          cambiarRol(usuario, valor);
                                        }
                                      },
                                    ),
                                  ),
                                  DataCell(
                                    TextButton.icon(
                                      onPressed: () =>
                                          resetearPassword(usuario),
                                      icon: const Icon(Icons.lock_reset),
                                      label: const Text("Resetear password"),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
