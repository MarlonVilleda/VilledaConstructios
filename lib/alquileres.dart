import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'alquiler_form.dart';
import 'database.dart';
import 'pagos_alquiler.dart';

import 'models/alquiler.dart';
import 'models/pago_alquiler.dart';
import 'models/proyecto.dart';

import 'pdf/pdf_reporte.dart';
import 'reports/excel_reporte.dart';

import 'utils/colores.dart';
import 'utils/guardar_archivo.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/titulo_pagina.dart';

class AlquileresPage extends StatefulWidget {
  const AlquileresPage({super.key});

  @override
  State<AlquileresPage> createState() => _AlquileresPageState();
}

class _AlquileresPageState extends State<AlquileresPage> {
  final buscarController = TextEditingController();

  List<Alquiler> alquileres = [];
  List<Alquiler> alquileresFiltrados = [];
  List<Proyecto> proyectos = [];
  Map<int, double> pagadoPorAlquiler = {};
  Set<int> seleccionados = {};

  bool cargando = true;
  bool exportando = false;

  @override
  void initState() {
    super.initState();
    cargarAlquileres();
  }

  Future<void> cargarAlquileres() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerAlquileres();
      final proyectosDatos = await DatabaseService.obtenerProyectos();

      alquileres = datos.map((e) => Alquiler.fromMap(e)).toList();
      proyectos = proyectosDatos.map((e) => Proyecto.fromMap(e)).toList();
      aplicarFiltro();

      try {
        final pagosDB = await DatabaseService.obtenerPagosAlquiler();

        pagadoPorAlquiler = {};
        for (final e in pagosDB) {
          final pago = PagoAlquiler.fromMap(e);
          pagadoPorAlquiler[pago.alquilerId] =
              (pagadoPorAlquiler[pago.alquilerId] ?? 0) + pago.monto;
        }
      } catch (e) {
        debugPrint(e.toString());
        pagadoPorAlquiler = {};
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              "No se pudieron cargar los alquileres: $e. Verifica que "
              "hayas corrido supabase_migracion_alquileres.sql.",
            ),
          ),
        );
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  void aplicarFiltro([String? texto]) {
    final busqueda = (texto ?? buscarController.text).toLowerCase();

    setState(() {
      alquileresFiltrados = alquileres.where((alquiler) {
        return busqueda.isEmpty ||
            alquiler.descripcion.toLowerCase().contains(busqueda) ||
            alquiler.proveedor.toLowerCase().contains(busqueda) ||
            nombreProyecto(alquiler.proyectoId).toLowerCase().contains(
              busqueda,
            );
      }).toList();
    });
  }

  String nombreProyecto(int? proyectoId) {
    if (proyectoId == null) return "Sin proyecto";

    try {
      return proyectos.firstWhere((p) => p.id == proyectoId).nombre;
    } catch (_) {
      return "Sin proyecto";
    }
  }

  /// Alquileres a incluir en el reporte: los marcados con checkbox, o
  /// todos los que están visibles (según el buscador) si no se marcó
  /// ninguno — así "todos" y "algunos" usan el mismo botón.
  List<Alquiler> get alquileresParaReporte {
    if (seleccionados.isEmpty) return alquileresFiltrados;

    return alquileresFiltrados
        .where((a) => seleccionados.contains(a.id))
        .toList();
  }

  void alternarSeleccion(int id, bool? marcado) {
    setState(() {
      if (marcado ?? false) {
        seleccionados.add(id);
      } else {
        seleccionados.remove(id);
      }
    });
  }

  List<String> get columnasReporte => [
    "Descripción",
    "Proyecto",
    "Proveedor",
    "Monto mensual",
    "Día pago",
    "Pagado",
    "Estado",
  ];

  List<List<String>> get filasReporte {
    return alquileresParaReporte.map((alquiler) {
      final pagado = pagadoPorAlquiler[alquiler.id] ?? 0.0;

      return [
        alquiler.descripcion,
        nombreProyecto(alquiler.proyectoId),
        alquiler.proveedor,
        "\$${alquiler.montoMensual.toStringAsFixed(2)}",
        alquiler.diaPago == null ? "-" : "Día ${alquiler.diaPago}",
        "\$${pagado.toStringAsFixed(2)}",
        alquiler.activo ? "Activo" : "Inactivo",
      ];
    }).toList();
  }

  double get totalMensualReporte {
    return alquileresParaReporte.fold(
      0.0,
      (suma, a) => suma + a.montoMensual,
    );
  }

  Future<void> exportarPDF() async {
    setState(() {
      exportando = true;
    });

    try {
      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final bytes = await PdfReporte.generar(
        titulo: "Alquileres",
        subtitulo:
            "Generado el ${DateTime.now().toIso8601String().substring(0, 10)}"
            "${seleccionados.isEmpty ? " (todos)" : " (seleccionados)"}",
        columnas: columnasReporte,
        filas: filasReporte,
        totalLabel: "Compromiso mensual total",
        totalValor: "\$${totalMensualReporte.toStringAsFixed(2)}",
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Reporte_Alquileres.pdf",
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        exportando = false;
      });
    }
  }

  Future<void> exportarExcel() async {
    setState(() {
      exportando = true;
    });

    try {
      final bytes = ExcelReporte.generar(
        tituloHoja: "Alquileres",
        columnas: columnasReporte,
        filas: filasReporte,
      );

      final guardado = await guardarArchivo(
        bytes: bytes,
        nombreArchivo: "Reporte_Alquileres.xlsx",
        extensiones: ["xlsx"],
        dialogTitle: "Guardar reporte de alquileres",
      );

      if (!mounted) return;

      if (guardado) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(content: Text("Excel generado correctamente")),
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
        exportando = false;
      });
    }
  }

  double get totalMensualActivos {
    return alquileres
        .where((a) => a.activo)
        .fold(0.0, (suma, a) => suma + a.montoMensual);
  }

  Future<void> nuevoAlquiler() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AlquilerFormPage()),
    );

    if (resultado == true) cargarAlquileres();
  }

  Future<void> editarAlquiler(Alquiler alquiler) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AlquilerFormPage(alquiler: alquiler)),
    );

    if (resultado == true) cargarAlquileres();
  }

  Future<void> verPagos(Alquiler alquiler) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PagosAlquilerPage(alquiler: alquiler)),
    );

    cargarAlquileres();
  }

  Future<void> eliminarAlquiler(Alquiler alquiler) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Alquiler"),
        content: Text(
          "¿Desea eliminar \"${alquiler.descripcion}\"? Los pagos ya "
          "registrados (y sus gastos) no se borran.",
        ),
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
      await DatabaseService.eliminarAlquiler(alquiler.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Alquiler eliminado correctamente")),
        );

      cargarAlquileres();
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
        title: const Text("Alquileres"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevoAlquiler,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Nuevo Alquiler"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Alquileres",
              subtitulo:
                  "Renta de equipo, terreno u otros, por proyecto. Cada "
                  "pago se descuenta del proyecto como gasto.",
            ),
            const SizedBox(height: 20),
            Buscador(
              controller: buscarController,
              hint: "Buscar por descripción, proveedor o proyecto...",
              onChanged: aplicarFiltro,
            ),
            const SizedBox(height: 15),
            Text(
              "Compromiso mensual activo: "
              "\$${totalMensualActivos.toStringAsFixed(2)}",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colores.primario,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 15),
            Wrap(
              spacing: 15,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  seleccionados.isEmpty
                      ? "Marca alquileres específicos para exportar solo "
                            "esos, o exporta todos de una vez"
                      : "${seleccionados.length} seleccionado(s) para el "
                            "reporte",
                  style: TextStyle(
                    fontSize: 12,
                    color: context.colorTextoSecundario,
                  ),
                ),
                if (seleccionados.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(() => seleccionados.clear()),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text("Quitar selección"),
                  ),
                OutlinedButton.icon(
                  onPressed: exportando ? null : exportarPDF,
                  icon: exportando
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf),
                  label: const Text("Exportar PDF"),
                ),
                OutlinedButton.icon(
                  onPressed: exportando ? null : exportarExcel,
                  icon: const Icon(Icons.grid_on),
                  label: const Text("Exportar Excel"),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.green.shade700,
                    side: BorderSide(color: Colors.green.shade700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            if (cargando)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (alquileresFiltrados.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    "No hay alquileres registrados",
                    style: TextStyle(
                      fontSize: 18,
                      color: context.colorTextoSecundario,
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                    side: BorderSide(color: context.colorBorde),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          context.colorFondoSuave,
                        ),
                        columns: [
                          DataColumn(
                            label: Checkbox(
                              value: alquileresFiltrados.isNotEmpty &&
                                  alquileresFiltrados.every(
                                    (a) => seleccionados.contains(a.id),
                                  ),
                              onChanged: (marcado) {
                                setState(() {
                                  if (marcado ?? false) {
                                    seleccionados.addAll(
                                      alquileresFiltrados.map((a) => a.id!),
                                    );
                                  } else {
                                    seleccionados.removeAll(
                                      alquileresFiltrados.map((a) => a.id!),
                                    );
                                  }
                                });
                              },
                            ),
                          ),
                          const DataColumn(label: Text("Descripción")),
                          const DataColumn(label: Text("Proyecto")),
                          const DataColumn(label: Text("Proveedor")),
                          const DataColumn(label: Text("Mensual")),
                          const DataColumn(label: Text("Día pago")),
                          const DataColumn(label: Text("Pagado")),
                          const DataColumn(label: Text("Estado")),
                          const DataColumn(label: Text("Acciones")),
                        ],
                        rows: alquileresFiltrados.map((alquiler) {
                          final pagado = pagadoPorAlquiler[alquiler.id] ?? 0.0;

                          return DataRow(
                            cells: [
                              DataCell(
                                Checkbox(
                                  value: seleccionados.contains(alquiler.id),
                                  onChanged: (marcado) =>
                                      alternarSeleccion(alquiler.id!, marcado),
                                ),
                              ),
                              DataCell(
                                Text(alquiler.descripcion),
                                onTap: () => editarAlquiler(alquiler),
                              ),
                              DataCell(
                                Text(nombreProyecto(alquiler.proyectoId)),
                              ),
                              DataCell(Text(alquiler.proveedor)),
                              DataCell(
                                Text(
                                  "\$${alquiler.montoMensual.toStringAsFixed(2)}",
                                ),
                              ),
                              DataCell(
                                Text(
                                  alquiler.diaPago == null
                                      ? "-"
                                      : "Día ${alquiler.diaPago}",
                                ),
                              ),
                              DataCell(
                                Text(
                                  "\$${pagado.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colores.exito,
                                  ),
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        (alquiler.activo
                                                ? Colores.exito
                                                : Colores.textoTerciario)
                                            .withValues(alpha: .15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    alquiler.activo ? "Activo" : "Inactivo",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: alquiler.activo
                                          ? Colores.exito
                                          : Colores.textoTerciario,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: "Pagos",
                                      icon: const Icon(
                                        Icons.payments,
                                        color: Colors.green,
                                      ),
                                      onPressed: () => verPagos(alquiler),
                                    ),
                                    IconButton(
                                      tooltip: "Editar",
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blue,
                                      ),
                                      onPressed: () =>
                                          editarAlquiler(alquiler),
                                    ),
                                    if (SesionActual.esAdmin)
                                      IconButton(
                                        tooltip: "Eliminar",
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () =>
                                            eliminarAlquiler(alquiler),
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
