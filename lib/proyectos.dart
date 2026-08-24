import 'package:flutter/material.dart';

import 'database.dart';
import 'models/gasto.dart';
import 'models/proyecto.dart';
import 'proyecto_form.dart';

import 'utils/cache_local.dart';
import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/estado_badge.dart';
import 'widgets/titulo_pagina.dart';

class ProyectosPage extends StatefulWidget {
  const ProyectosPage({super.key});

  @override
  State<ProyectosPage> createState() => _ProyectosPageState();
}

class _ProyectosPageState extends State<ProyectosPage> {
  final buscarController = TextEditingController();

  List<Proyecto> proyectos = [];
  List<Proyecto> proyectosFiltrados = [];
  List<Gasto> gastos = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarProyectos();
  }

  Future<void> cargarProyectos() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerProyectos();
      final gastosDB = await DatabaseService.obtenerGastos();

      await CacheLocal.guardar('proyectos', datos);
      await CacheLocal.guardar('gastos', gastosDB);

      proyectos = datos.map((e) => Proyecto.fromMap(e)).toList();
      proyectosFiltrados = List.from(proyectos);
      gastos = gastosDB.map((e) => Gasto.fromMap(e)).toList();
    } catch (e) {
      debugPrint(e.toString());

      final cacheProyectos = await CacheLocal.leer('proyectos');
      final cacheGastos = await CacheLocal.leer('gastos');

      if (cacheProyectos != null) {
        proyectos = cacheProyectos.map((e) => Proyecto.fromMap(e)).toList();
        proyectosFiltrados = List.from(proyectos);
        gastos = (cacheGastos ?? []).map((e) => Gasto.fromMap(e)).toList();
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

  void buscarProyecto(String texto) {
    if (texto.trim().isEmpty) {
      setState(() {
        proyectosFiltrados = List.from(proyectos);
      });
      return;
    }

    final busqueda = texto.toLowerCase();

    setState(() {
      proyectosFiltrados = proyectos.where((proyecto) {
        return proyecto.nombre.toLowerCase().contains(busqueda) ||
            proyecto.estado.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  Future<void> nuevoProyecto() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProyectoFormPage()),
    );

    if (resultado == true) {
      cargarProyectos();
    }
  }

  Future<void> editarProyecto(Proyecto proyecto) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProyectoFormPage(proyecto: proyecto)),
    );

    if (resultado == true) {
      cargarProyectos();
    }
  }

  double gastadoDe(Proyecto proyecto) {
    return gastos
        .where((g) => g.proyectoId == proyecto.id)
        .fold(0.0, (suma, g) => suma + g.monto);
  }

  Future<void> eliminarProyecto(Proyecto proyecto) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Proyecto"),
        content: Text("¿Desea eliminar \"${proyecto.nombre}\"?"),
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
      await DatabaseService.eliminarProyecto(proyecto.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Proyecto eliminado correctamente")),
        );

      cargarProyectos();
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
        title: const Text("Proyectos"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevoProyecto,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Nuevo Proyecto"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Proyectos",
              subtitulo: "Administración de proyectos de construcción",
            ),
            const SizedBox(height: 20),
            Buscador(
              controller: buscarController,
              hint: "Buscar proyecto...",
              onChanged: buscarProyecto,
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
                              "Presupuesto",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Gastado",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Fecha Inicio",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Estado",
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
                        rows: proyectosFiltrados.map((proyecto) {
                          final gastado = gastadoDe(proyecto);
                          final pct = proyecto.presupuesto > 0
                              ? gastado / proyecto.presupuesto
                              : 0.0;
                          final sobrePresupuesto = pct >= 0.9;

                          return DataRow(
                            cells: [
                              DataCell(
                                Text(proyecto.nombre),
                                onTap: () => editarProyecto(proyecto),
                              ),
                              DataCell(
                                Text(
                                  "\$${proyecto.presupuesto.toStringAsFixed(2)}",
                                ),
                              ),
                              DataCell(
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      "\$${gastado.toStringAsFixed(2)}",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: sobrePresupuesto
                                            ? const Color(0xffEF4444)
                                            : const Color(0xff0F172A),
                                      ),
                                    ),
                                    if (sobrePresupuesto)
                                      Text(
                                        "⚠ Presupuesto ajustado "
                                        "(${(pct * 100).toStringAsFixed(0)}%)",
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xffEF4444),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              DataCell(Text(proyecto.fechaInicio)),
                              DataCell(EstadoBadge(estado: proyecto.estado)),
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
                                        editarProyecto(proyecto);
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
                                          eliminarProyecto(proyecto);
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
