import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../database.dart';
import '../models/factura.dart';
import '../models/gasto.dart';
import '../models/proyecto.dart';

import '../pdf/pdf_reporte.dart';

import '../utils/colores.dart';
import '../utils/guardar_archivo.dart';
import '../widgets/titulo_pagina.dart';

import 'excel_reporte.dart';

/// Rentabilidad real por proyecto: ingresos (facturas) menos gastos,
/// comparado contra el presupuesto asignado. No incluye mano de obra
/// porque hoy los pagos de planilla no están vinculados a un proyecto
/// específico en la base de datos.
class ReporteRentabilidadPage extends StatefulWidget {
  const ReporteRentabilidadPage({super.key});

  @override
  State<ReporteRentabilidadPage> createState() =>
      _ReporteRentabilidadPageState();
}

class _FilaRentabilidad {
  final Proyecto proyecto;
  final double ingresos;
  final double gastos;

  _FilaRentabilidad({
    required this.proyecto,
    required this.ingresos,
    required this.gastos,
  });

  double get utilidad => ingresos - gastos;
}

class _ReporteRentabilidadPageState extends State<ReporteRentabilidadPage> {
  List<_FilaRentabilidad> filas = [];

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
      final proyectosDatos = await DatabaseService.obtenerProyectos();
      final facturasDatos = await DatabaseService.obtenerFacturas();
      final gastosDatos = await DatabaseService.obtenerGastos();

      final proyectos = proyectosDatos.map((e) => Proyecto.fromMap(e)).toList();
      final facturas = facturasDatos.map((e) => Factura.fromMap(e)).toList();
      final gastos = gastosDatos.map((e) => Gasto.fromMap(e)).toList();

      filas = proyectos.map((proyecto) {
        final ingresos = facturas
            .where((f) => f.proyectoId == proyecto.id)
            .fold(0.0, (suma, f) => suma + f.total);

        final gastosProyecto = gastos
            .where((g) => g.proyectoId == proyecto.id)
            .fold(0.0, (suma, g) => suma + g.monto);

        return _FilaRentabilidad(
          proyecto: proyecto,
          ingresos: ingresos,
          gastos: gastosProyecto,
        );
      }).toList();

      filas.sort((a, b) => b.utilidad.compareTo(a.utilidad));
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

  double get totalIngresos => filas.fold(0, (s, f) => s + f.ingresos);
  double get totalGastos => filas.fold(0, (s, f) => s + f.gastos);
  double get totalUtilidad => totalIngresos - totalGastos;

  List<String> get columnasReporte =>
      ["Proyecto", "Presupuesto", "Ingresos", "Gastos", "Utilidad"];

  List<List<String>> get filasReporte {
    return filas.map((fila) {
      return [
        fila.proyecto.nombre,
        "\$${fila.proyecto.presupuesto.toStringAsFixed(2)}",
        "\$${fila.ingresos.toStringAsFixed(2)}",
        "\$${fila.gastos.toStringAsFixed(2)}",
        "\$${fila.utilidad.toStringAsFixed(2)}",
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
        titulo: "Rentabilidad por Proyecto",
        subtitulo:
            "Generado el ${DateTime.now().toIso8601String().substring(0, 10)}",
        columnas: columnasReporte,
        filas: filasReporte,
        totalLabel: "Utilidad total",
        totalValor: "\$${totalUtilidad.toStringAsFixed(2)}",
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Reporte_Rentabilidad.pdf",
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
        tituloHoja: "Rentabilidad",
        columnas: columnasReporte,
        filas: filasReporte,
      );

      final guardado = await guardarArchivo(
        bytes: bytes,
        nombreArchivo: "Reporte_Rentabilidad.xlsx",
        extensiones: ["xlsx"],
        dialogTitle: "Guardar reporte de rentabilidad",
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Rentabilidad por Proyecto"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Rentabilidad por Proyecto",
              subtitulo:
                  "Ingresos (facturado) menos gastos, por cada proyecto. "
                  "No incluye mano de obra: los pagos de planilla todavía "
                  "no están vinculados a un proyecto específico.",
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 15,
              runSpacing: 15,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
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
            if (!cargando)
              Text(
                "Total: \$${totalIngresos.toStringAsFixed(2)} ingresos · "
                "\$${totalGastos.toStringAsFixed(2)} gastos · "
                "\$${totalUtilidad.toStringAsFixed(2)} utilidad",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                  fontSize: 15,
                ),
              ),
            const SizedBox(height: 15),
            if (cargando)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (filas.isEmpty)
              const Expanded(
                child: Center(
                  child: Text(
                    "No hay proyectos registrados",
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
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
                              "Proyecto",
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
                              "Ingresos",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Gastos",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Utilidad",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: filas.map((fila) {
                          final colorUtilidad = fila.utilidad >= 0
                              ? Colors.green
                              : Colors.red;

                          return DataRow(
                            cells: [
                              DataCell(Text(fila.proyecto.nombre)),
                              DataCell(
                                Text(
                                  "\$${fila.proyecto.presupuesto.toStringAsFixed(2)}",
                                ),
                              ),
                              DataCell(
                                Text(
                                  "\$${fila.ingresos.toStringAsFixed(2)}",
                                  style: const TextStyle(color: Colors.green),
                                ),
                              ),
                              DataCell(
                                Text(
                                  "\$${fila.gastos.toStringAsFixed(2)}",
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                              DataCell(
                                Text(
                                  "\$${fila.utilidad.toStringAsFixed(2)}",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: colorUtilidad,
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
}
