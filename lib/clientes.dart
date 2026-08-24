import 'package:flutter/material.dart';

import 'database.dart';
import 'models/cliente.dart';
import 'cliente_form.dart';

import 'utils/cache_local.dart';
import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/titulo_pagina.dart';

class ClientesPage extends StatefulWidget {
  const ClientesPage({super.key});

  @override
  State<ClientesPage> createState() => _ClientesPageState();
}

class _ClientesPageState extends State<ClientesPage> {
  final buscarController = TextEditingController();

  List<Cliente> clientes = [];

  List<Cliente> clientesFiltrados = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarClientes();
  }

  Future<void> cargarClientes() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerClientes();
      await CacheLocal.guardar('clientes', datos);

      clientes = datos.map((e) => Cliente.fromMap(e)).toList();

      clientesFiltrados = List.from(clientes);
    } catch (e) {
      debugPrint(e.toString());

      final cache = await CacheLocal.leer('clientes');

      if (cache != null) {
        clientes = cache.map((e) => Cliente.fromMap(e)).toList();
        clientesFiltrados = List.from(clientes);
      } else if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  void buscarCliente(String texto) {
    if (texto.trim().isEmpty) {
      setState(() {
        clientesFiltrados = List.from(clientes);
      });

      return;
    }

    final busqueda = texto.toLowerCase();

    setState(() {
      clientesFiltrados = clientes.where((cliente) {
        return cliente.nombre.toLowerCase().contains(busqueda) ||
            cliente.telefono.toLowerCase().contains(busqueda) ||
            cliente.empresa.toLowerCase().contains(busqueda) ||
            cliente.nit.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  Future<void> nuevoCliente() async {
    final resultado = await Navigator.push(
      context,

      MaterialPageRoute(builder: (_) => const ClienteFormPage()),
    );

    if (resultado == true) {
      cargarClientes();
    }
  }

  Future<void> editarCliente(Cliente cliente) async {
    final resultado = await Navigator.push(
      context,

      MaterialPageRoute(builder: (_) => ClienteFormPage(cliente: cliente)),
    );

    if (resultado == true) {
      cargarClientes();
    }
  }

  Future<void> eliminarCliente(Cliente cliente) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Cliente"),
        content: Text("¿Desea eliminar a ${cliente.nombre}?"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },
            child: const Text("Cancelar"),
          ),

          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text("Eliminar"),
          ),
        ],
      ),
    );

    if (eliminar != true) return;

    try {
      await DatabaseService.eliminarCliente(cliente.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Cliente eliminado correctamente")),
        );

      cargarClientes();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Clientes"),

        backgroundColor: const Color(0xff163A5F),

        foregroundColor: Colors.white,
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevoCliente,

        backgroundColor: const Color(0xff163A5F),

        icon: const Icon(Icons.add),

        label: const Text("Nuevo Cliente"),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const TituloPagina(
              titulo: "Clientes",

              subtitulo: "Administración de clientes",
            ),

            const SizedBox(height: 20),

            Buscador(
              controller: buscarController,

              hint: "Buscar cliente...",

              onChanged: buscarCliente,
            ),

            const SizedBox(height: 20),

            if (cargando)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else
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
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              "Empresa",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              "Teléfono",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              "NIT",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              "Acciones",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],

                        rows: clientesFiltrados.map((cliente) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(cliente.nombre),

                                onTap: () => editarCliente(cliente),
                              ),

                              DataCell(Text(cliente.empresa)),

                              DataCell(Text(cliente.telefono)),

                              DataCell(Text(cliente.nit)),

                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: "Editar",

                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blue,
                                      ),

                                      onPressed: () {
                                        editarCliente(cliente);
                                      },
                                    ),

                                    if (SesionActual.esAdmin)
                                      IconButton(
                                        tooltip: "Eliminar",

                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),

                                        onPressed: () {
                                          eliminarCliente(cliente);
                                        },
                                      ),
                                  ],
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

  @override
  void dispose() {
    buscarController.dispose();

    super.dispose();
  }
}
