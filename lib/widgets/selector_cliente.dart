import 'package:flutter/material.dart';

import '../cliente_form.dart';
import '../database.dart';
import '../models/cliente.dart';
import '../utils/colores.dart';
import '../utils/responsive.dart';

/// Abre un diálogo con buscador para elegir rápidamente un cliente
/// (filtra por nombre, empresa, DUI o NIT mientras se escribe).
/// Devuelve el cliente elegido, o null si se cancela.
Future<Cliente?> seleccionarCliente(
  BuildContext context,
  List<Cliente> clientes,
) {
  return showDialog<Cliente>(
    context: context,
    builder: (_) => _DialogoSeleccionarCliente(clientes: clientes),
  );
}

class _DialogoSeleccionarCliente extends StatefulWidget {
  final List<Cliente> clientes;

  const _DialogoSeleccionarCliente({required this.clientes});

  @override
  State<_DialogoSeleccionarCliente> createState() =>
      _DialogoSeleccionarClienteState();
}

class _DialogoSeleccionarClienteState
    extends State<_DialogoSeleccionarCliente> {
  final buscarController = TextEditingController();
  late List<Cliente> todos;
  late List<Cliente> filtrados;
  bool creando = false;

  @override
  void initState() {
    super.initState();
    todos = widget.clientes;
    filtrados = widget.clientes;
  }

  /// Manda a crear un cliente nuevo y, si se creó, lo selecciona de
  /// una vez (sin tener que volver a buscarlo).
  Future<void> crearCliente() async {
    setState(() {
      creando = true;
    });

    final creado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClienteFormPage()),
    );

    if (creado != true) {
      if (mounted) {
        setState(() {
          creando = false;
        });
      }
      return;
    }

    try {
      final datos = await DatabaseService.obtenerClientes();
      final actualizados = datos.map((e) => Cliente.fromMap(e)).toList();

      final idsPrevios = todos.map((c) => c.id).toSet();
      Cliente? nuevo;
      try {
        nuevo = actualizados.firstWhere(
          (c) => !idsPrevios.contains(c.id),
        );
      } catch (_) {}

      if (!mounted) return;

      if (nuevo != null) {
        Navigator.pop(context, nuevo);
        return;
      }

      setState(() {
        todos = actualizados;
        buscar(buscarController.text);
        creando = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          creando = false;
        });
      }
    }
  }

  void buscar(String texto) {
    final busqueda = texto.trim().toLowerCase();

    setState(() {
      if (busqueda.isEmpty) {
        filtrados = todos;
        return;
      }

      filtrados = todos.where((cliente) {
        return cliente.nombre.toLowerCase().contains(busqueda) ||
            cliente.empresa.toLowerCase().contains(busqueda) ||
            cliente.dui.toLowerCase().contains(busqueda) ||
            cliente.nit.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Buscar Cliente"),
      content: SizedBox(
        width: anchoTarjeta(context, 460),
        height: 460,
        child: Column(
          children: [
            TextField(
              controller: buscarController,
              autofocus: true,
              onChanged: buscar,
              decoration: InputDecoration(
                hintText: "Buscar por nombre, empresa, DUI o NIT...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtrados.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Sin resultados",
                            style: TextStyle(
                              color: context.colorTextoSecundario,
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: creando ? null : crearCliente,
                            icon: const Icon(Icons.person_add),
                            label: const Text("Crear cliente nuevo"),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtrados.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final cliente = filtrados[index];
                        final tieneNit = cliente.nit.isNotEmpty;

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colores.primario.withValues(
                              alpha: .12,
                            ),
                            child: Text(
                              cliente.nombre.isEmpty
                                  ? "?"
                                  : cliente.nombre[0].toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colores.primario,
                              ),
                            ),
                          ),
                          title: Text(cliente.nombre),
                          subtitle: Text(
                            cliente.empresa.isEmpty
                                ? (tieneNit ? "NIT: ${cliente.nit}" : "")
                                : cliente.empresa,
                          ),
                          trailing: tieneNit
                              ? null
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colores.alerta.withValues(
                                      alpha: .15,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    "Sin NIT",
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: Colores.alerta,
                                    ),
                                  ),
                                ),
                          onTap: () => Navigator.pop(context, cliente),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar"),
        ),
        TextButton.icon(
          onPressed: creando ? null : crearCliente,
          icon: creando
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.person_add, size: 18),
          label: const Text("Nuevo Cliente"),
        ),
      ],
    );
  }

  @override
  void dispose() {
    buscarController.dispose();
    super.dispose();
  }
}
