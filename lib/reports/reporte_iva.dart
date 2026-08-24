import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../database.dart';
import '../models/factura.dart';
import '../models/gasto.dart';

import '../pdf/pdf_reporte.dart';

import '../utils/colores.dart';
import '../utils/guardar_archivo.dart';
import '../widgets/titulo_pagina.dart';

import 'excel_reporte.dart';

/// Resumen de IVA (débito, crédito estimado, neto) por rango de fechas,
/// exportable en PDF/Excel para entregarle al contador. El cálculo usa
/// la misma lógica que la tarjeta de IVA del Dashboard
/// (lib/widgets/tarjeta_iva.dart), pero con rango de fechas elegible en
/// vez de estar fijo al mes actual.
class ReporteIvaPage extends StatefulWidget {
  const ReporteIvaPage({super.key});

  @override
  State<ReporteIvaPage> createState() => _ReporteIvaPageState();
}

class _ReporteIvaPageState extends State<ReporteIvaPage> {
  final fechaInicioController = TextEditingController();
  final fechaFinController = TextEditingController();

  List<Factura> facturas = [];
  List<Gasto> gastos = [];

  bool cargando = true;
  bool exportando = false;

  @override
  void initState() {
    super.initState();

    final ahora = DateTime.now();
    final inicioMes = DateTime(ahora.year, ahora.month, 1);

    fechaInicioController.text = inicioMes.toIso8601String().substring(0, 10);
    fechaFinController.text = ahora.toIso8601String().substring(0, 10);

    cargarDatos();
  }

  Future<void> cargarDatos() async {
    setState(() {
      cargando = true;
    });

    try {
      final facturasDB = await DatabaseService.obtenerFacturas();
      final gastosDB = await DatabaseService.obtenerGastos();

      facturas = facturasDB.map((e) => Factura.fromMap(e)).toList();
      gastos = gastosDB.map((e) => Gasto.fromMap(e)).toList();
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

  List<Factura> get facturasFiltradas {
    return facturas.where((factura) {
      final coincideInicio =
          fechaInicioController.text.isEmpty ||
          factura.fecha.compareTo(fechaInicioController.text) >= 0;

      final coincideFin =
          fechaFinController.text.isEmpty ||
          factura.fecha.compareTo(fechaFinController.text) <= 0;

      return coincideInicio && coincideFin;
    }).toList();
  }

  List<Gasto> get gastosFiltrados {
    return gastos.where((gasto) {
      final coincideInicio =
          fechaInicioController.text.isEmpty ||
          gasto.fecha.compareTo(fechaInicioController.text) >= 0;

      final coincideFin =
          fechaFinController.text.isEmpty ||
          gasto.fecha.compareTo(fechaFinController.text) <= 0;

      return coincideInicio && coincideFin;
    }).toList();
  }

  double get ventasDelPeriodo {
    return facturasFiltradas.fold(0.0, (s, f) => s + f.subtotal);
  }

  double get ivaDebito {
    return facturasFiltradas.fold(0.0, (s, f) => s + f.iva);
  }

  double get comprasDelPeriodo {
    return gastosFiltrados.fold(0.0, (s, g) => s + g.monto);
  }

  double get ivaCredito => comprasDelPeriodo * (0.13 / 1.13);

  double get ivaNeto => ivaDebito - ivaCredito;

  List<String> get columnasReporte => ["Concepto", "Monto"];

  List<List<String>> get filasReporte => [
    ["Ventas del período (subtotal)", "\$${ventasDelPeriodo.toStringAsFixed(2)}"],
    ["IVA Débito (13% de ventas)", "\$${ivaDebito.toStringAsFixed(2)}"],
    ["Compras del período", "\$${comprasDelPeriodo.toStringAsFixed(2)}"],
    [
      "IVA Crédito (estimado, 13% de compras)",
      "\$${ivaCredito.toStringAsFixed(2)}",
    ],
  ];

  Future<void> seleccionarFecha(TextEditingController controlador) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (fecha != null) {
      setState(() {
        controlador.text = fecha.toIso8601String().substring(0, 10);
      });
    }
  }

  Future<void> exportarPDF() async {
    setState(() {
      exportando = true;
    });

    try {
      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final bytes = await PdfReporte.generar(
        titulo: "Reporte de IVA",
        subtitulo:
            "Del ${fechaInicioController.text} al ${fechaFinController.text}",
        columnas: columnasReporte,
        filas: filasReporte,
        totalLabel: "IVA Neto a Declarar",
        totalValor: "\$${ivaNeto.toStringAsFixed(2)}",
        notaFinal:
            "El IVA crédito es una estimación sobre los gastos registrados "
            "en el sistema; confirma las cifras exactas con tu contador "
            "antes de declarar.",
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Reporte_IVA.pdf",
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
        tituloHoja: "IVA",
        columnas: columnasReporte,
        filas: [
          ...filasReporte,
          ["IVA Neto a Declarar", "\$${ivaNeto.toStringAsFixed(2)}"],
        ],
      );

      final guardado = await guardarArchivo(
        bytes: bytes,
        nombreArchivo: "Reporte_IVA.xlsx",
        extensiones: ["xlsx"],
        dialogTitle: "Guardar reporte de IVA",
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
        title: const Text("Reporte de IVA"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Reporte de IVA",
              subtitulo:
                  "Elige el rango de fechas y exporta el resumen para tu contador",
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
            const SizedBox(height: 25),
            if (cargando)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else
              Expanded(
                child: SingleChildScrollView(
                  child: Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                      side: BorderSide(color: context.colorBorde),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              _metrica(
                                context,
                                "Ventas del período",
                                "\$${ventasDelPeriodo.toStringAsFixed(2)}",
                                Colores.primario,
                              ),
                              _metrica(
                                context,
                                "IVA Débito",
                                "\$${ivaDebito.toStringAsFixed(2)}",
                                const Color(0xff2563EB),
                              ),
                              _metrica(
                                context,
                                "Compras del período",
                                "\$${comprasDelPeriodo.toStringAsFixed(2)}",
                                Colores.primario,
                              ),
                              _metrica(
                                context,
                                "IVA Crédito (estimado)",
                                "\$${ivaCredito.toStringAsFixed(2)}",
                                const Color(0xff8B5CF6),
                              ),
                              _metrica(
                                context,
                                ivaNeto >= 0
                                    ? "IVA Neto a Pagar"
                                    : "IVA Neto a Favor",
                                "\$${ivaNeto.abs().toStringAsFixed(2)}",
                                ivaNeto >= 0
                                    ? Colores.alerta
                                    : Colores.exito,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xffFFFBEB),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xffFDE68A),
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  color: Color(0xffF59E0B),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    "El IVA crédito es una estimación sobre "
                                    "los gastos registrados; confirma las "
                                    "cifras exactas con tu contador antes "
                                    "de declarar.",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xff92400E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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

  Widget _metrica(
    BuildContext context,
    String titulo,
    String valor,
    Color color,
  ) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colorFondoSuave,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.colorTextoSecundario,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            valor,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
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
