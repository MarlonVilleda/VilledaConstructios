import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'abonos_factura.dart';
import 'database.dart';
import 'models/abono_factura.dart';
import 'models/cliente.dart';
import 'models/factura.dart';
import 'models/proyecto.dart';
import 'factura_form.dart';

import 'pdf/pdf_factura.dart';
import 'whatsap/enviar_factura.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/estado_badge.dart';

import 'widgets/buscador.dart';
import 'widgets/titulo_pagina.dart';

class FacturasPage extends StatefulWidget {
  const FacturasPage({super.key});

  @override
  State<FacturasPage> createState() => _FacturasPageState();
}

class _FacturasPageState extends State<FacturasPage> {
  final buscarController = TextEditingController();

  List<Factura> facturas = [];
  List<Factura> facturasFiltradas = [];
  Map<int, double> abonadoPorFactura = {};

  bool cargando = true;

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
      facturasFiltradas = List.from(facturas);

      // Se calcula por separado: si la tabla 'abonos_factura' todavía no
      // existe en Supabase (falta correr la migración), no debe romper
      // la lista de facturas, solo se muestra el saldo igual al total.
      try {
        final abonosDB = await DatabaseService.obtenerAbonos();

        abonadoPorFactura = {};
        for (final e in abonosDB) {
          final abono = AbonoFactura.fromMap(e);
          abonadoPorFactura[abono.facturaId] =
              (abonadoPorFactura[abono.facturaId] ?? 0) + abono.monto;
        }
      } catch (e) {
        debugPrint(e.toString());
        abonadoPorFactura = {};
      }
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

  void buscarFactura(String texto) {
    if (texto.trim().isEmpty) {
      setState(() {
        facturasFiltradas = List.from(facturas);
      });
      return;
    }

    final busqueda = texto.toLowerCase();

    setState(() {
      facturasFiltradas = facturas.where((factura) {
        return factura.numero.toLowerCase().contains(busqueda) ||
            factura.estado.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  Future<void> nuevaFactura() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FacturaFormPage()),
    );

    if (resultado == true) {
      cargarFacturas();
    }
  }

  Future<void> editarFactura(Factura factura) async {
    final abonado = abonadoPorFactura[factura.id] ?? 0.0;

    if (abonado > 0) {
      final continuar = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Factura con abonos registrados"),
          content: Text(
            "Esta factura ya tiene \$${abonado.toStringAsFixed(2)} "
            "abonado(s). Si cambias el total, el saldo pendiente se "
            "recalculará. ¿Deseas continuar?",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancelar"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Continuar"),
            ),
          ],
        ),
      );

      if (continuar != true) return;
    }

    if (!mounted) return;

    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FacturaFormPage(factura: factura)),
    );

    if (resultado == true) {
      cargarFacturas();
    }
  }

  /// Por control interno, una factura nunca se borra: solo se anula
  /// (queda registrada, pero marcada como "Anulada").
  Future<void> anularFactura(Factura factura) async {
    if (factura.estado == "Anulada") return;

    final anular = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Anular Factura"),
        content: Text(
          "¿Desea anular la factura ${factura.numero}? Quedará "
          "registrada, pero marcada como anulada.",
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
            child: const Text("Anular"),
          ),
        ],
      ),
    );

    if (anular != true) return;

    try {
      await DatabaseService.actualizarFactura(factura.id!, {
        "estado": "Anulada",
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Factura anulada correctamente")),
        );

      cargarFacturas();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  int get totalPendientes {
    return facturas.where((e) => e.estado == "Pendiente").length;
  }

  int get totalPagadas {
    return facturas.where((e) => e.estado == "Pagada").length;
  }

  Future<void> enviarPorWhatsApp(Factura factura) async {
    try {
      final clienteMap = await DatabaseService.obtenerClientePorId(
        factura.clienteId!,
      );

      if (clienteMap == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text("No se encontró el cliente de esta factura"),
            ),
          );
        return;
      }

      final cliente = Cliente.fromMap(clienteMap);

      Proyecto? proyecto;
      if (factura.proyectoId != null) {
        final proyectoMap = await DatabaseService.obtenerProyectoPorId(
          factura.proyectoId!,
        );
        if (proyectoMap != null) {
          proyecto = Proyecto.fromMap(proyectoMap);
        }
      }

      final detalle = await DatabaseService.obtenerDetalleFactura(factura.id!);

      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final bytes = await PdfFactura.generar(
        factura: factura,
        cliente: cliente,
        proyecto: proyecto,
        detalle: detalle,
        configuracion: configuracion,
      );

      if (!mounted) return;

      await enviarFacturaWhatsApp(
        context,
        cliente: cliente,
        factura: factura,
        pdfBytes: bytes,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> generarPDF(Factura factura) async {
    try {
      final clienteMap = await DatabaseService.obtenerClientePorId(
        factura.clienteId!,
      );

      if (clienteMap == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text("No se encontró el cliente de esta factura"),
            ),
          );
        return;
      }

      final cliente = Cliente.fromMap(clienteMap);

      Proyecto? proyecto;
      if (factura.proyectoId != null) {
        final proyectoMap = await DatabaseService.obtenerProyectoPorId(
          factura.proyectoId!,
        );
        if (proyectoMap != null) {
          proyecto = Proyecto.fromMap(proyectoMap);
        }
      }

      final detalle = await DatabaseService.obtenerDetalleFactura(factura.id!);

      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final bytes = await PdfFactura.generar(
        factura: factura,
        cliente: cliente,
        proyecto: proyecto,
        detalle: detalle,
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Factura_${factura.numero}.pdf",
      );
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
        title: const Text("Facturas"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevaFactura,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Nueva Factura"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Facturas",
              subtitulo: "Administración de facturas",
            ),
            const SizedBox(height: 20),
            Buscador(
              controller: buscarController,
              hint: "Buscar factura...",
              onChanged: buscarFactura,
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
                          DataColumn(
                            label: Text(
                              "Saldo",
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
                        rows: facturasFiltradas.map((factura) {
                          final abonado =
                              abonadoPorFactura[factura.id] ?? 0.0;
                          final saldo = factura.total - abonado;

                          return DataRow(
                            cells: [
                              DataCell(
                                Text(factura.numero),
                                onTap: () => editarFactura(factura),
                              ),
                              DataCell(Text(factura.fecha)),
                              DataCell(EstadoBadge(estado: factura.estado)),
                              DataCell(
                                Text(
                                  "\$${factura.total.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              DataCell(
                                Text(
                                  "\$${saldo.toStringAsFixed(2)}",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: saldo > 0
                                        ? Colores.alerta
                                        : Colores.exito,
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
                                        editarFactura(factura);
                                      },
                                    ),
                                    IconButton(
                                      tooltip: "Abonos",
                                      icon: const Icon(
                                        Icons.savings,
                                        color: Colors.green,
                                      ),
                                      onPressed: () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => AbonosFacturaPage(
                                              factura: factura,
                                            ),
                                          ),
                                        );
                                        cargarFacturas();
                                      },
                                    ),
                                    if (SesionActual.esAdmin &&
                                        factura.estado != "Anulada")
                                      IconButton(
                                        tooltip: "Anular",
                                        icon: const Icon(
                                          Icons.block,
                                          color: Colors.red,
                                        ),
                                        onPressed: () {
                                          anularFactura(factura);
                                        },
                                      ),
                                    IconButton(
                                      tooltip: "PDF",
                                      icon: const Icon(
                                        Icons.picture_as_pdf,
                                        color: Colors.deepOrange,
                                      ),
                                      onPressed: () {
                                        generarPDF(factura);
                                      },
                                    ),
                                    IconButton(
                                      tooltip: "Enviar por WhatsApp",
                                      icon: const Icon(
                                        Icons.chat,
                                        color: Colors.teal,
                                      ),
                                      onPressed: () {
                                        enviarPorWhatsApp(factura);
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
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        children: [
                          const Text(
                            "Total Facturas",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "${facturasFiltradas.length}",
                            style: const TextStyle(
                              fontSize: 28,
                              color: Color(0xff163A5F),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        children: [
                          const Text(
                            "Pendientes",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "$totalPendientes",
                            style: const TextStyle(
                              fontSize: 28,
                              color: Colors.orange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        children: [
                          const Text(
                            "Pagadas",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "$totalPagadas",
                            style: const TextStyle(
                              fontSize: 28,
                              color: Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
