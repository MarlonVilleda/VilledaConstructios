import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'database.dart';
import 'models/gasto.dart';
import 'models/proyecto.dart';
import 'gasto_form.dart';

import 'utils/cache_local.dart';
import 'utils/cola_sincronizacion.dart';
import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/titulo_pagina.dart';

class GastosPage extends StatefulWidget {
  const GastosPage({super.key});

  @override
  State<GastosPage> createState() => _GastosPageState();
}

class _GastosPageState extends State<GastosPage> {
  final buscarController = TextEditingController();

  List<Gasto> gastos = [];
  List<Gasto> gastosFiltrados = [];
  List<Proyecto> proyectos = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarGastos();
    ColaSincronizacion.actualizarContador();
    ColaSincronizacion.sincronizar().then((_) {
      ColaSincronizacion.actualizarContador();
      cargarGastos();
    });
  }

  Future<void> cargarGastos() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerGastos();
      final proyectosDatos = await DatabaseService.obtenerProyectos();
      await CacheLocal.guardar('gastos', datos);
      await CacheLocal.guardar('proyectos', proyectosDatos);

      gastos = datos.map((e) => Gasto.fromMap(e)).toList();
      gastosFiltrados = List.from(gastos);
      proyectos = proyectosDatos.map((e) => Proyecto.fromMap(e)).toList();
    } catch (e) {
      debugPrint(e.toString());

      // Sin conexión: se muestra la última lista guardada en este
      // dispositivo en vez de un error.
      final cache = await CacheLocal.leer('gastos');
      final cacheProyectos = await CacheLocal.leer('proyectos');

      if (cache != null) {
        gastos = cache.map((e) => Gasto.fromMap(e)).toList();
        gastosFiltrados = List.from(gastos);
        proyectos = (cacheProyectos ?? [])
            .map((e) => Proyecto.fromMap(e))
            .toList();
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

  Future<void> sincronizarAhora() async {
    await ColaSincronizacion.sincronizar();
    await ColaSincronizacion.actualizarContador();
    cargarGastos();
  }

  void buscarGasto(String texto) {
    if (texto.trim().isEmpty) {
      setState(() {
        gastosFiltrados = List.from(gastos);
      });
      return;
    }

    final busqueda = texto.toLowerCase();

    setState(() {
      gastosFiltrados = gastos.where((gasto) {
        return gasto.descripcion.toLowerCase().contains(busqueda) ||
            gasto.categoria.toLowerCase().contains(busqueda) ||
            gasto.proveedor.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  Future<void> nuevoGasto() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GastoFormPage()),
    );

    if (resultado == true) {
      cargarGastos();
    }
  }

  Future<void> editarGasto(Gasto gasto) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GastoFormPage(gasto: gasto)),
    );

    if (resultado == true) {
      cargarGastos();
    }
  }

  Future<void> eliminarGasto(Gasto gasto) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Gasto"),
        content: Text("¿Desea eliminar \"${gasto.descripcion}\"?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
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
      await DatabaseService.eliminarGasto(gasto.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Gasto eliminado correctamente")),
        );

      cargarGastos();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  String nombreProyecto(int? proyectoId) {
    if (proyectoId == null) return "Sin proyecto";

    try {
      return proyectos.firstWhere((p) => p.id == proyectoId).nombre;
    } catch (_) {
      return "Sin proyecto";
    }
  }

  /// Agrupa el gasto total por proyecto (usa la lista completa, no la
  /// filtrada por búsqueda, para que el desglose siempre refleje el
  /// total real de cada proyecto).
  List<MapEntry<String, double>> get gastoPorProyecto {
    final mapa = <String, double>{};

    for (final gasto in gastos) {
      final nombre = nombreProyecto(gasto.proyectoId);
      mapa[nombre] = (mapa[nombre] ?? 0) + gasto.monto;
    }

    final entradas = mapa.entries.toList();
    entradas.sort((a, b) => b.value.compareTo(a.value));
    return entradas;
  }

  Future<void> verComprobante(Gasto gasto) async {
    if (gasto.imagen.isEmpty) return;

    final uri = Uri.tryParse(gasto.imagen);

    if (uri == null) return;

    final abierto = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!abierto && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("No se pudo abrir el comprobante")),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = gastosFiltrados.fold<double>(
      0,
      (suma, gasto) => suma + gasto.monto,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text("Gastos"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevoGasto,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Nuevo Gasto"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Gastos",
              subtitulo: "Control de gastos por proyecto",
            ),
            const SizedBox(height: 15),
            ValueListenableBuilder<int>(
              valueListenable: ColaSincronizacion.pendientes,
              builder: (context, pendientes, _) {
                if (pendientes == 0) return const SizedBox.shrink();

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 15),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_off, color: Colors.orange),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "$pendientes gasto(s) pendiente(s) de "
                          "sincronizar (guardados en este dispositivo)",
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.orange,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: sincronizarAhora,
                        child: const Text("Sincronizar ahora"),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: Buscador(
                    controller: buscarController,
                    hint: "Buscar gasto...",
                    onChanged: buscarGasto,
                  ),
                ),
                const SizedBox(width: 20),
                Text(
                  "Total: \$${total.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xff163A5F),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (!cargando && gastoPorProyecto.isNotEmpty) ...[
              Text(
                "Gastado por proyecto",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: context.colorTextoPrincipal,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 62,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: gastoPorProyecto.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final entrada = gastoPorProyecto[i];

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: context.colorFondoSuave,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: context.colorBorde),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entrada.key,
                            style: TextStyle(
                              fontSize: 11,
                              color: context.colorTextoSecundario,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            "\$${entrada.value.toStringAsFixed(2)}",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xffEF4444),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],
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
                              "Fecha",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Categoría",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Descripción",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Proveedor",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Proyecto",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Monto",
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
                        rows: gastosFiltrados.map((gasto) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(gasto.fecha),
                                onTap: () => editarGasto(gasto),
                              ),
                              DataCell(Text(gasto.categoria)),
                              DataCell(Text(gasto.descripcion)),
                              DataCell(Text(gasto.proveedor)),
                              DataCell(Text(nombreProyecto(gasto.proyectoId))),
                              DataCell(
                                Text(
                                  "\$${gasto.monto.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                              ),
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
                                        editarGasto(gasto);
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
                                          eliminarGasto(gasto);
                                        },
                                      ),
                                    if (gasto.imagen.isNotEmpty)
                                      IconButton(
                                        tooltip: "Ver comprobante",
                                        icon: const Icon(
                                          Icons.receipt_long,
                                          color: Colors.teal,
                                        ),
                                        onPressed: () {
                                          verComprobante(gasto);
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
