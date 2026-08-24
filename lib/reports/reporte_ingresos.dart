import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../database.dart';
import '../models/factura.dart';

import '../pdf/pdf_reporte.dart';

import '../utils/colores.dart';
import '../utils/guardar_archivo.dart';
import '../widgets/estado_badge.dart';
import '../widgets/titulo_pagina.dart';

import 'excel_reporte.dart';

class ReporteIngresosPage extends StatefulWidget {
  const ReporteIngresosPage({super.key});

  @override
  State<ReporteIngresosPage> createState() => _ReporteIngresosPageState();
}

class _ReporteIngresosPageState extends State<ReporteIngresosPage> {
  final fechaInicioController = TextEditingController();
  final fechaFinController = TextEditingController();

  List<Factura> facturas = [];
  List<Factura> facturasFiltradas = [];

  String filtroEstado = "Todas";

  bool cargando = true;
  bool exportando = false;

  @override
  void initState() {
    super.initState();
    cargarFacturas();
  }

  Future<void> cargarFacturas() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerFacturas();

      facturas = datos.map((e) => Factura.fromMap(e)).toList();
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
      facturasFiltradas = facturas.where((factura) {
        final coincideEstado =
            filtroEstado == "Todas" || factura.estado == filtroEstado;

        final coincideInicio =
            fechaInicioController.text.isEmpty ||
            factura.fecha.compareTo(fechaInicioController.text) >= 0;

        final coincideFin =
            fechaFinController.text.isEmpty ||
            factura.fecha.compareTo(fechaFinController.text) <= 0;

        return coincideEstado && coincideInicio && coincideFin;
      }).toList();
    });
  }

  void limpiarFiltros() {
    fechaInicioController.clear();
    fechaFinController.clear();
    filtroEstado = "Todas";
    aplicarFiltros();
  }

  double get totalIngresos {
    return facturasFiltradas.fold(0, (suma, factura) => suma + factura.total);
  }

  List<String> get columnasReporte => ["Número", "Fecha", "Estado", "Total"];

  List<List<String>> get filasReporte {
    return facturasFiltradas.map((factura) {
      return [
        factura.numero,
        factura.fecha,
        factura.estado,
        "\$${factura.total.toStringAsFixed(2)}",
      ];
    }).toList();
  }

  Future<void> exportarPDF() async {
    setState(() {
      exportando = true;
    });

    try {
      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final bytes = await PdfReporte.generar(
        titulo: "Reporte de Ingresos",
        subtitulo:
            "Generado el ${DateTime.now().toIso8601String().substring(0, 10)}",
        columnas: columnasReporte,
        filas: filasReporte,
        totalLabel: "Total de ingresos",
        totalValor: "\$${totalIngresos.toStringAsFixed(2)}",
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Reporte_Ingresos.pdf",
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
        tituloHoja: "Ingresos",
        columnas: columnasReporte,
        filas: filasReporte,
      );

      final guardado = await guardarArchivo(
        bytes: bytes,
        nombreArchivo: "Reporte_Ingresos.xlsx",
        extensiones: ["xlsx"],
        dialogTitle: "Guardar reporte de ingresos",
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
        title: const Text("Reporte de Ingresos"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Reporte de Ingresos",
              subtitulo:
                  "Filtra las facturas por fecha y estado, y exporta el resultado",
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
                  width: 200,
                  child: DropdownButtonFormField<String>(
                    initialValue: filtroEstado,
                    decoration: InputDecoration(
                      labelText: "Estado",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: "Todas", child: Text("Todas")),
                      DropdownMenuItem(
                        value: "Pendiente",
                        child: Text("Pendiente"),
                      ),
                      DropdownMenuItem(value: "Pagada", child: Text("Pagada")),
                      DropdownMenuItem(
                        value: "Anulada",
                        child: Text("Anulada"),
                      ),
                    ],
                    onChanged: (valor) {
                      filtroEstado = valor!;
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
              "Total: ${facturasFiltradas.length} factura(s) · "
              "\$${totalIngresos.toStringAsFixed(2)}",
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
                              "Número",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Fecha",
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
                              "Total",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: facturasFiltradas.map((factura) {
                          return DataRow(
                            cells: [
                              DataCell(Text(factura.numero)),
                              DataCell(Text(factura.fecha)),
                              DataCell(EstadoBadge(estado: factura.estado)),
                              DataCell(
                                Text(
                                  "\$${factura.total.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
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
