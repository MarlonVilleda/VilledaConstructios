import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../database.dart';
import '../models/cliente.dart';

import '../pdf/pdf_reporte.dart';

import '../utils/colores.dart';
import '../utils/guardar_archivo.dart';
import '../widgets/buscador.dart';
import '../widgets/titulo_pagina.dart';

import 'excel_reporte.dart';

class ReporteClientesPage extends StatefulWidget {
  const ReporteClientesPage({super.key});

  @override
  State<ReporteClientesPage> createState() => _ReporteClientesPageState();
}

class _ReporteClientesPageState extends State<ReporteClientesPage> {
  final buscarController = TextEditingController();

  List<Cliente> clientes = [];
  List<Cliente> clientesFiltrados = [];

  String filtroTipo = "Todos";

  bool cargando = true;
  bool exportando = false;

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

      clientes = datos.map((e) => Cliente.fromMap(e)).toList();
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

  void aplicarFiltros([String? texto]) {
    final busqueda = (texto ?? buscarController.text).toLowerCase();

    setState(() {
      clientesFiltrados = clientes.where((cliente) {
        final coincideTipo =
            filtroTipo == "Todos" || cliente.tipoCliente == filtroTipo;

        final coincideBusqueda =
            busqueda.isEmpty ||
            cliente.nombre.toLowerCase().contains(busqueda) ||
            cliente.empresa.toLowerCase().contains(busqueda) ||
            cliente.dui.toLowerCase().contains(busqueda) ||
            cliente.nit.toLowerCase().contains(busqueda);

        return coincideTipo && coincideBusqueda;
      }).toList();
    });
  }

  List<String> get columnasReporte => [
    "Nombre",
    "Tipo",
    "Teléfono",
    "Correo",
    "Dirección",
  ];

  List<List<String>> get filasReporte {
    return clientesFiltrados.map((cliente) {
      return [
        cliente.empresa.isNotEmpty
            ? "${cliente.nombre} (${cliente.empresa})"
            : cliente.nombre,
        cliente.tipoCliente,
        cliente.telefono,
        cliente.correo,
        cliente.direccion,
      ];
    }).toList();
  }

  Future<void> exportarPDF() async {
    setState(() {
      exportando = true;
    });

    try {
      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final columnas = columnasReporte;
      final filas = filasReporte;

      final consumidorFinal = clientesFiltrados
          .where((c) => c.tipoCliente == "Consumidor Final")
          .length;
      final creditoFiscal = clientesFiltrados
          .where((c) => c.tipoCliente == "Credito Fiscal")
          .length;

      final bytes = await PdfReporte.generar(
        titulo: "Reporte de Clientes",
        subtitulo:
            "Generado el ${DateTime.now().toIso8601String().substring(0, 10)}",
        columnas: columnas,
        filas: filas,
        totalLabel: "Total de clientes",
        totalValor:
            "${clientesFiltrados.length} "
            "($consumidorFinal Consumidor Final, $creditoFiscal Crédito Fiscal)",
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Reporte_Clientes.pdf",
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
        tituloHoja: "Clientes",
        columnas: columnasReporte,
        filas: filasReporte,
      );

      final guardado = await guardarArchivo(
        bytes: bytes,
        nombreArchivo: "Reporte_Clientes.xlsx",
        extensiones: ["xlsx"],
        dialogTitle: "Guardar reporte de clientes",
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
        title: const Text("Reporte de Clientes"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Reporte de Clientes",
              subtitulo: "Filtra y exporta la información de tus clientes",
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Buscador(
                  controller: buscarController,
                  hint: "Buscar cliente...",
                  onChanged: aplicarFiltros,
                ),
                const SizedBox(width: 15),
                SizedBox(
                  width: 220,
                  child: DropdownButtonFormField<String>(
                    initialValue: filtroTipo,
                    decoration: InputDecoration(
                      labelText: "Tipo de cliente",
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: "Todos", child: Text("Todos")),
                      DropdownMenuItem(
                        value: "Consumidor Final",
                        child: Text("Consumidor Final"),
                      ),
                      DropdownMenuItem(
                        value: "Credito Fiscal",
                        child: Text("Crédito Fiscal"),
                      ),
                    ],
                    onChanged: (valor) {
                      filtroTipo = valor!;
                      aplicarFiltros();
                    },
                  ),
                ),
                const Spacer(),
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
                const SizedBox(width: 10),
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
              "Total: ${clientesFiltrados.length} cliente(s)",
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
                              "Nombre",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Tipo",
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
                              "Correo",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Dirección",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: clientesFiltrados.map((cliente) {
                          return DataRow(
                            cells: [
                              Text(cliente.nombre),
                              Text(cliente.tipoCliente),
                              Text(cliente.telefono),
                              Text(cliente.correo),
                              Text(cliente.direccion),
                            ].map((texto) => DataCell(texto)).toList(),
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
