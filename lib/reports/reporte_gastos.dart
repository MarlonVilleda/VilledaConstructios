import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../database.dart';
import '../models/gasto.dart';
import '../models/proyecto.dart';

import '../pdf/pdf_reporte.dart';

import '../utils/colores.dart';
import '../utils/guardar_archivo.dart';
import '../widgets/titulo_pagina.dart';

import 'excel_reporte.dart';

class ReporteGastosPage extends StatefulWidget {
  const ReporteGastosPage({super.key});

  @override
  State<ReporteGastosPage> createState() => _ReporteGastosPageState();
}

class _ReporteGastosPageState extends State<ReporteGastosPage> {
  final fechaInicioController = TextEditingController();
  final fechaFinController = TextEditingController();

  List<Gasto> gastos = [];
  List<Gasto> gastosFiltrados = [];
  List<Proyecto> proyectos = [];

  Proyecto? proyectoSeleccionado;

  bool cargando = true;
  bool exportando = false;

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    setState(() {
      cargando = true;
    });

    try {
      final gastosDB = await DatabaseService.obtenerGastos();
      final proyectosDB = await DatabaseService.obtenerProyectos();

      gastos = gastosDB.map((e) => Gasto.fromMap(e)).toList();
      proyectos = proyectosDB.map((e) => Proyecto.fromMap(e)).toList();

      aplicarFiltros();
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

  void aplicarFiltros() {
    setState(() {
      gastosFiltrados = gastos.where((gasto) {
        final coincideProyecto =
            proyectoSeleccionado == null ||
            gasto.proyectoId == proyectoSeleccionado!.id;

        final coincideInicio =
            fechaInicioController.text.isEmpty ||
            gasto.fecha.compareTo(fechaInicioController.text) >= 0;

        final coincideFin =
            fechaFinController.text.isEmpty ||
            gasto.fecha.compareTo(fechaFinController.text) <= 0;

        return coincideProyecto && coincideInicio && coincideFin;
      }).toList();
    });
  }

  void limpiarFiltros() {
    fechaInicioController.clear();
    fechaFinController.clear();
    proyectoSeleccionado = null;
    aplicarFiltros();
  }

  double get totalGastos {
    return gastosFiltrados.fold(0, (suma, gasto) => suma + gasto.monto);
  }

  String nombreProyecto(int? proyectoId) {
    if (proyectoId == null) return "Sin proyecto";

    try {
      return proyectos.firstWhere((p) => p.id == proyectoId).nombre;
    } catch (_) {
      return "Sin proyecto";
    }
  }

  List<String> get columnasReporte => [
    "Fecha",
    "Categoría",
    "Descripción",
    "Proveedor",
    "Proyecto",
    "Monto",
    "Comprobante",
  ];

  List<List<String>> get filasReporte {
    return gastosFiltrados.map((gasto) {
      return [
        gasto.fecha,
        gasto.categoria,
        gasto.descripcion,
        gasto.proveedor,
        nombreProyecto(gasto.proyectoId),
        "\$${gasto.monto.toStringAsFixed(2)}",
        gasto.imagen.isNotEmpty ? "Sí" : "No",
      ];
    }).toList();
  }

  // El PDF usa las mismas columnas que la pantalla/Excel, pero además
  // incluye el comprobante como miniatura real (no solo "Sí"/"No").
  List<String> get columnasPdf => [
    "Fecha",
    "Categoría",
    "Descripción",
    "Proveedor",
    "Proyecto",
    "Monto",
    "Comprobante",
  ];

  /// Arma las filas para el PDF, descargando la imagen de cada
  /// comprobante para mostrarla como miniatura en la tabla.
  Future<List<List<dynamic>>> construirFilasPdf() async {
    final filas = <List<dynamic>>[];

    for (final gasto in gastosFiltrados) {
      dynamic comprobante = "-";

      if (gasto.imagen.isNotEmpty) {
        try {
          final respuesta = await http.get(Uri.parse(gasto.imagen));

          if (respuesta.statusCode == 200) {
            comprobante = pw.Container(
              width: 34,
              height: 34,
              alignment: pw.Alignment.center,
              child: pw.Image(
                pw.MemoryImage(respuesta.bodyBytes),
                fit: pw.BoxFit.cover,
              ),
            );
          }
        } catch (_) {
          // Si falla la descarga, se deja el guion como respaldo.
        }
      }

      filas.add([
        gasto.fecha,
        gasto.categoria,
        gasto.descripcion,
        gasto.proveedor,
        nombreProyecto(gasto.proyectoId),
        "\$${gasto.monto.toStringAsFixed(2)}",
        comprobante,
      ]);
    }

    return filas;
  }

  Future<void> exportarPDF() async {
    setState(() {
      exportando = true;
    });

    try {
      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};
      final filas = await construirFilasPdf();

      final bytes = await PdfReporte.generar(
        titulo: "Reporte de Gastos",
        subtitulo:
            "Generado el ${DateTime.now().toIso8601String().substring(0, 10)}",
        columnas: columnasPdf,
        filas: filas,
        totalLabel: "Total de gastos",
        totalValor: "\$${totalGastos.toStringAsFixed(2)}",
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Reporte_Gastos.pdf",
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
        tituloHoja: "Gastos",
        columnas: columnasReporte,
        filas: filasReporte,
      );

      final guardado = await guardarArchivo(
        bytes: bytes,
        nombreArchivo: "Reporte_Gastos.xlsx",
        extensiones: ["xlsx"],
        dialogTitle: "Guardar reporte de gastos",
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

  Future<void> seleccionarFecha(TextEditingController controlador) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (fecha != null) {
      controlador.text = fecha.toIso8601String().substring(0, 10);
      aplicarFiltros();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Reporte de Gastos"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Reporte de Gastos",
              subtitulo: "Filtra por fecha y proyecto, y exporta el resultado",
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 15,
              runSpacing: 15,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: fechaInicioController,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: "Desde",
                      prefixIcon: const Icon(Icons.calendar_today),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onTap: () => seleccionarFecha(fechaInicioController),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: fechaFinController,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: "Hasta",
                      prefixIcon: const Icon(Icons.calendar_today),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onTap: () => seleccionarFecha(fechaFinController),
                  ),
                ),
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<Proyecto>(
                    initialValue: proyectoSeleccionado,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: "Proyecto",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: [
                      const DropdownMenuItem<Proyecto>(
                        value: null,
                        child: Text(
                          "Todos los proyectos",
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ...proyectos.map((proyecto) {
                        return DropdownMenuItem(
                          value: proyecto,
                          child: Text(
                            proyecto.nombre,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                    ],
                    onChanged: (valor) {
                      proyectoSeleccionado = valor;
                      aplicarFiltros();
                    },
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: limpiarFiltros,
                  icon: const Icon(Icons.filter_alt_off),
                  label: const Text("Limpiar filtros"),
                ),
                ElevatedButton.icon(
                  onPressed: exportando ? null : exportarPDF,
                  icon: exportando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.picture_as_pdf),
                  label: const Text("Exportar PDF"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xff163A5F),
                    foregroundColor: Colors.white,
                  ),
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
            Text(
              "Total: ${gastosFiltrados.length} gasto(s) · "
              "\$${totalGastos.toStringAsFixed(2)}",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 15),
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
                              "Comprobante",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: gastosFiltrados.map((gasto) {
                          return DataRow(
                            cells: [
                              DataCell(Text(gasto.fecha)),
                              DataCell(Text(gasto.categoria)),
                              DataCell(Text(gasto.descripcion)),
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
                                gasto.imagen.isEmpty
                                    ? const Icon(
                                        Icons.close,
                                        color: Colors.grey,
                                        size: 18,
                                      )
                                    : IconButton(
                                        tooltip: "Ver comprobante",
                                        icon: const Icon(
                                          Icons.receipt_long,
                                          color: Colors.teal,
                                        ),
                                        onPressed: () => verComprobante(gasto),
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
    fechaInicioController.dispose();
    fechaFinController.dispose();
    super.dispose();
  }
}
