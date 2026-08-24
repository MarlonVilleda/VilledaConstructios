import 'package:flutter/material.dart';

import 'cliente_form.dart';
import 'cotizacion_form.dart';
import 'database.dart';
import 'factura_form.dart';
import 'models/cliente.dart';
import 'models/cotizacion.dart';
import 'models/factura.dart';
import 'models/proyecto.dart';
import 'proyecto_form.dart';

import 'widgets/buscador.dart';
import 'widgets/titulo_pagina.dart';

/// Búsqueda global: una sola caja que busca a la vez en clientes,
/// facturas, cotizaciones y proyectos, en vez de tener que entrar a
/// cada pantalla por separado.
class BusquedaGlobalPage extends StatefulWidget {
  const BusquedaGlobalPage({super.key});

  @override
  State<BusquedaGlobalPage> createState() => _BusquedaGlobalPageState();
}

class _BusquedaGlobalPageState extends State<BusquedaGlobalPage> {
  final buscarController = TextEditingController();

  bool cargando = true;
  bool buscando = false;

  List<Cliente> clientes = [];
  List<Factura> facturas = [];
  List<Cotizacion> cotizaciones = [];
  List<Proyecto> proyectos = [];

  List<Cliente> clientesEncontrados = [];
  List<Factura> facturasEncontradas = [];
  List<Cotizacion> cotizacionesEncontradas = [];
  List<Proyecto> proyectosEncontrados = [];

  Map<int, String> nombreClientePorId = {};

  @override
  void initState() {
    super.initState();
    cargarTodo();
  }

  Future<void> cargarTodo() async {
    setState(() {
      cargando = true;
    });

    try {
      final clientesDatos = await DatabaseService.obtenerClientes();
      final facturasDatos = await DatabaseService.obtenerFacturas();
      final cotizacionesDatos = await DatabaseService.obtenerCotizaciones();
      final proyectosDatos = await DatabaseService.obtenerProyectos();

      clientes = clientesDatos.map((e) => Cliente.fromMap(e)).toList();
      facturas = facturasDatos.map((e) => Factura.fromMap(e)).toList();
      cotizaciones = cotizacionesDatos
          .map((e) => Cotizacion.fromMap(e))
          .toList();
      proyectos = proyectosDatos.map((e) => Proyecto.fromMap(e)).toList();

      nombreClientePorId = {
        for (final cliente in clientes)
          if (cliente.id != null) cliente.id!: cliente.nombre,
      };
    } catch (e) {
      debugPrint(e.toString());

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

  void buscar(String texto) {
    final busqueda = texto.trim().toLowerCase();

    if (busqueda.isEmpty) {
      setState(() {
        buscando = false;
        clientesEncontrados = [];
        facturasEncontradas = [];
        cotizacionesEncontradas = [];
        proyectosEncontrados = [];
      });
      return;
    }

    setState(() {
      buscando = true;

      clientesEncontrados = clientes
          .where((c) => c.nombre.toLowerCase().contains(busqueda))
          .toList();

      facturasEncontradas = facturas
          .where((f) => f.numero.toLowerCase().contains(busqueda))
          .toList();

      cotizacionesEncontradas = cotizaciones
          .where((c) => c.numero.toLowerCase().contains(busqueda))
          .toList();

      proyectosEncontrados = proyectos
          .where((p) => p.nombre.toLowerCase().contains(busqueda))
          .toList();
    });
  }

  bool get sinResultados =>
      clientesEncontrados.isEmpty &&
      facturasEncontradas.isEmpty &&
      cotizacionesEncontradas.isEmpty &&
      proyectosEncontrados.isEmpty;

  String nombreCliente(int? clienteId) {
    if (clienteId == null) return "Sin cliente";
    return nombreClientePorId[clienteId] ?? "Cliente #$clienteId";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Búsqueda Global"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TituloPagina(
                    titulo: "Búsqueda Global",
                    subtitulo:
                        "Busca a la vez en clientes, facturas, "
                        "cotizaciones y proyectos",
                  ),
                  const SizedBox(height: 20),
                  Buscador(
                    controller: buscarController,
                    hint: "Buscar por nombre o número...",
                    onChanged: buscar,
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: !buscando
                        ? const Center(
                            child: Text(
                              "Escribe para buscar en todo el sistema",
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : sinResultados
                        ? const Center(
                            child: Text(
                              "No se encontraron resultados",
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : ListView(
                            children: [
                              if (clientesEncontrados.isNotEmpty)
                                _seccion(
                                  "Clientes",
                                  Icons.people,
                                  Colors.blue,
                                  clientesEncontrados.map((cliente) {
                                    return ListTile(
                                      leading: const Icon(Icons.person),
                                      title: Text(cliente.nombre),
                                      subtitle: Text(cliente.empresa),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                ClienteFormPage(
                                                  cliente: cliente,
                                                ),
                                          ),
                                        );
                                      },
                                    );
                                  }).toList(),
                                ),
                              if (facturasEncontradas.isNotEmpty)
                                _seccion(
                                  "Facturas",
                                  Icons.receipt_long,
                                  Colors.red,
                                  facturasEncontradas.map((factura) {
                                    return ListTile(
                                      leading: const Icon(Icons.receipt_long),
                                      title: Text(
                                        factura.numero.isEmpty
                                            ? "Factura #${factura.id}"
                                            : factura.numero,
                                      ),
                                      subtitle: Text(
                                        "${nombreCliente(factura.clienteId)} · "
                                        "\$${factura.total.toStringAsFixed(2)}",
                                      ),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => FacturaFormPage(
                                              factura: factura,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  }).toList(),
                                ),
                              if (cotizacionesEncontradas.isNotEmpty)
                                _seccion(
                                  "Cotizaciones",
                                  Icons.description,
                                  Colors.green,
                                  cotizacionesEncontradas.map((cotizacion) {
                                    return ListTile(
                                      leading: const Icon(Icons.description),
                                      title: Text(
                                        cotizacion.numero.isEmpty
                                            ? "Cotización #${cotizacion.id}"
                                            : cotizacion.numero,
                                      ),
                                      subtitle: Text(
                                        "${nombreCliente(cotizacion.clienteId)} · "
                                        "\$${cotizacion.total.toStringAsFixed(2)}",
                                      ),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                CotizacionFormPage(
                                                  cotizacion: cotizacion,
                                                ),
                                          ),
                                        );
                                      },
                                    );
                                  }).toList(),
                                ),
                              if (proyectosEncontrados.isNotEmpty)
                                _seccion(
                                  "Proyectos",
                                  Icons.home_work,
                                  Colors.purple,
                                  proyectosEncontrados.map((proyecto) {
                                    return ListTile(
                                      leading: const Icon(Icons.home_work),
                                      title: Text(proyecto.nombre),
                                      subtitle: Text(proyecto.estado),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => ProyectoFormPage(
                                              proyecto: proyecto,
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  }).toList(),
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _seccion(
    String titulo,
    IconData icono,
    Color color,
    List<Widget> items,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xffE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 12, 15, 0),
            child: Row(
              children: [
                Icon(icono, color: color, size: 18),
                const SizedBox(width: 8),
                Text(
                  "$titulo (${items.length})",
                  style: TextStyle(fontWeight: FontWeight.bold, color: color),
                ),
              ],
            ),
          ),
          ...items,
        ],
      ),
    );
  }

  @override
  void dispose() {
    buscarController.dispose();
    super.dispose();
  }
}
