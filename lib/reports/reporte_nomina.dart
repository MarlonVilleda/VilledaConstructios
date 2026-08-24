import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../database.dart';
import '../models/empleado.dart';
import '../models/pago.dart';

import '../pdf/pdf_reporte.dart';

import '../utils/colores.dart';
import '../utils/guardar_archivo.dart';
import '../widgets/titulo_pagina.dart';

import 'excel_reporte.dart';

/// Reporte general de nómina: cuánto se ha pagado semana a semana
/// (sumando a todos los empleados), por ejemplo "Semana del 17 al 22
/// de agosto 2026: $530.00". Debajo se deja también el total
/// histórico por empleado. El detalle semana a semana de un empleado
/// en particular sigue estando en el panel lateral de Empleados.
class ReporteNominaPage extends StatefulWidget {
  const ReporteNominaPage({super.key});

  @override
  State<ReporteNominaPage> createState() => _ReporteNominaPageState();
}

class _FilaSemana {
  final String semana;
  final double totalPagado;
  final int cantidadPagos;

  _FilaSemana({
    required this.semana,
    required this.totalPagado,
    required this.cantidadPagos,
  });
}

class _FilaNomina {
  final Empleado empleado;
  final double totalPagado;
  final int cantidadPagos;

  _FilaNomina({
    required this.empleado,
    required this.totalPagado,
    required this.cantidadPagos,
  });
}

class _ReporteNominaPageState extends State<ReporteNominaPage> {
  List<_FilaSemana> filasSemana = [];
  List<_FilaNomina> filas = [];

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
      final empleadosDatos = await DatabaseService.obtenerEmpleados();
      final pagosDatos = await DatabaseService.obtenerTodosPagos();

      final empleados = empleadosDatos.map((e) => Empleado.fromMap(e)).toList();
      final pagos = pagosDatos.map((e) => Pago.fromMap(e)).toList();

      filas = empleados.map((empleado) {
        final pagosEmpleado = pagos.where((p) => p.empleadoId == empleado.id);

        return _FilaNomina(
          empleado: empleado,
          totalPagado: pagosEmpleado.fold(0.0, (s, p) => s + p.total),
          cantidadPagos: pagosEmpleado.length,
        );
      }).toList();

      filas.sort((a, b) => b.totalPagado.compareTo(a.totalPagado));

      // Agrupa TODOS los pagos (de todos los empleados) por semana,
      // en el orden en que ya vienen (más reciente primero, porque
      // obtenerTodosPagos ordena por fecha_pago descendente).
      final totalesPorSemana = <String, double>{};
      final cantidadPorSemana = <String, int>{};

      for (final pago in pagos) {
        final etiqueta = pago.semana.isEmpty ? pago.fechaPago : pago.semana;
        totalesPorSemana[etiqueta] = (totalesPorSemana[etiqueta] ?? 0) + pago.total;
        cantidadPorSemana[etiqueta] = (cantidadPorSemana[etiqueta] ?? 0) + 1;
      }

      filasSemana = totalesPorSemana.entries.map((entrada) {
        return _FilaSemana(
          semana: entrada.key,
          totalPagado: entrada.value,
          cantidadPagos: cantidadPorSemana[entrada.key] ?? 0,
        );
      }).toList();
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

  double get totalGeneral => filas.fold(0, (s, f) => s + f.totalPagado);

  List<String> get columnasReporte =>
      ["Semana", "Pagos Registrados", "Total Pagado"];

  List<List<String>> get filasReporte {
    return filasSemana.map((fila) {
      return [
        fila.semana,
        fila.cantidadPagos.toString(),
        "\$${fila.totalPagado.toStringAsFixed(2)}",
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
        titulo: "Reporte de Nómina",
        subtitulo:
            "Generado el ${DateTime.now().toIso8601String().substring(0, 10)}",
        columnas: columnasReporte,
        filas: filasReporte,
        totalLabel: "Total pagado",
        totalValor: "\$${totalGeneral.toStringAsFixed(2)}",
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Reporte_Nomina.pdf",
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
        tituloHoja: "Nómina",
        columnas: columnasReporte,
        filas: filasReporte,
      );

      final guardado = await guardarArchivo(
        bytes: bytes,
        nombreArchivo: "Reporte_Nomina.xlsx",
        extensiones: ["xlsx"],
        dialogTitle: "Guardar reporte de nómina",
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
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Reporte de Nómina"),
          backgroundColor: const Color(0xff163A5F),
          foregroundColor: Colors.white,
          bottom: const TabBar(
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: "Por semana"),
              Tab(text: "Por empleado"),
            ],
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TituloPagina(
                titulo: "Reporte de Nómina",
                subtitulo:
                    "Ej.: \"Semana del 17 al 22 de agosto 2026: \$530.00\" "
                    "es el total pagado esa semana a todos los empleados. "
                    "El detalle semana a semana de un empleado en "
                    "particular sigue estando en Empleados, en el ícono "
                    "de historial.",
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
                    label: const Text("Exportar PDF (por semana)"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xff163A5F),
                      foregroundColor: Colors.white,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: exportando ? null : exportarExcel,
                    icon: const Icon(Icons.grid_on),
                    label: const Text("Exportar Excel (por semana)"),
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
                  "Total pagado a todos los empleados: "
                  "\$${totalGeneral.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                    fontSize: 15,
                  ),
                ),
              const SizedBox(height: 15),
              Expanded(
                child: cargando
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                        children: [
                          _tablaPorSemana(context),
                          _tablaPorEmpleado(context),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tablaPorSemana(BuildContext context) {
    if (filasSemana.isEmpty) {
      return const Center(
        child: Text(
          "No hay pagos registrados",
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Card(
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
                  "Semana",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  "Pagos Registrados",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  "Total Pagado",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
            rows: filasSemana.map((fila) {
              return DataRow(
                cells: [
                  DataCell(Text(fila.semana)),
                  DataCell(Text(fila.cantidadPagos.toString())),
                  DataCell(
                    Text(
                      "\$${fila.totalPagado.toStringAsFixed(2)}",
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
    );
  }

  Widget _tablaPorEmpleado(BuildContext context) {
    if (filas.isEmpty) {
      return const Center(
        child: Text(
          "No hay empleados registrados",
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Card(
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
                  "Empleado",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  "Cargo",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  "Pagos Registrados",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  "Total Pagado",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
            rows: filas.map((fila) {
              return DataRow(
                cells: [
                  DataCell(Text(fila.empleado.nombre)),
                  DataCell(Text(fila.empleado.cargo)),
                  DataCell(Text(fila.cantidadPagos.toString())),
                  DataCell(
                    Text(
                      "\$${fila.totalPagado.toStringAsFixed(2)}",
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
    );
  }
}
