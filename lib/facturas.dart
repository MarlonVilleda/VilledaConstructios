import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'abonos_factura.dart';
import 'database.dart';
import 'models/abono_factura.dart';
import 'models/cliente.dart';
import 'models/dte_documento.dart';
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

  /// Panel de Facturación Electrónica (DTE) de una factura, en modo
  /// simulado: todavía no hay conexión real con el Ministerio de
  /// Hacienda (falta la documentación oficial), así que este panel
  /// solo prueba el flujo de estados con datos de ejemplo. Ver
  /// supabase/functions/dte-generar, dte-transmitir y dte-anular.
  Future<void> abrirDte(Factura factura) async {
    final motivoController = TextEditingController();

    DteDocumento? dte;
    bool cargando = true;
    bool procesando = false;
    String? error;

    Future<void> cargar(void Function(void Function()) setDialogState) async {
      setDialogState(() {
        cargando = true;
        error = null;
      });

      try {
        final datos = await DatabaseService.obtenerDteDeFactura(factura.id!);
        dte = datos == null ? null : DteDocumento.fromMap(datos);
      } catch (e) {
        error = e.toString();
      }

      setDialogState(() {
        cargando = false;
      });
    }

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            if (cargando && dte == null && error == null) {
              cargar(setDialogState);
            }

            Future<void> ejecutar(Future<void> Function() accion) async {
              setDialogState(() {
                procesando = true;
                error = null;
              });

              try {
                await accion();
                await cargar(setDialogState);
              } catch (e) {
                setDialogState(() {
                  error = e.toString();
                });
              }

              setDialogState(() {
                procesando = false;
              });
            }

            return AlertDialog(
              title: Text("DTE de la factura ${factura.numero}"),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: const Text(
                        "MODO PRUEBA: todavía no está conectado al "
                        "Ministerio de Hacienda. Nada de esto es un "
                        "documento tributario real.",
                        style: TextStyle(fontSize: 12, color: Colors.brown),
                      ),
                    ),
                    const SizedBox(height: 15),
                    if (cargando)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (dte == null)
                      const Text("Todavía no se ha generado un DTE.")
                    else ...[
                      Text(
                        "Estado: ${dte!.estado}",
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      if (dte!.numeroControl != null)
                        Text("N° control: ${dte!.numeroControl}"),
                      if (dte!.codigoGeneracion != null)
                        Text("Código generación: ${dte!.codigoGeneracion}"),
                      if (dte!.selloRecepcion != null)
                        Text("Sello: ${dte!.selloRecepcion}"),
                      if (dte!.mensajeRespuesta != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          dte!.mensajeRespuesta!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(error!, style: const TextStyle(color: Colors.red)),
                    ],
                    if (dte != null && dte!.estado == "AUTHORIZED") ...[
                      const SizedBox(height: 15),
                      TextField(
                        controller: motivoController,
                        decoration: const InputDecoration(
                          labelText: "Motivo de anulación",
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text("Cerrar"),
                ),
                if (!cargando && !procesando && dte == null)
                  ElevatedButton(
                    onPressed: () => ejecutar(
                      () => DatabaseService.generarDte(factura.id!),
                    ),
                    child: const Text("Generar DTE (prueba)"),
                  ),
                if (!cargando && !procesando && dte?.estado == "GENERATED")
                  ElevatedButton(
                    onPressed: () => ejecutar(
                      () => DatabaseService.transmitirDte(dte!.id!),
                    ),
                    child: const Text("Transmitir (simular)"),
                  ),
                if (!cargando &&
                    !procesando &&
                    dte?.estado == "AUTHORIZED" &&
                    SesionActual.esAdmin)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: motivoController.text.trim().isEmpty
                        ? null
                        : () => ejecutar(
                            () => DatabaseService.anularDte(
                              dte!.id!,
                              motivoController.text.trim(),
                            ),
                          ),
                    child: const Text("Anular"),
                  ),
                if (procesando)
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );

    motivoController.dispose();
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
                                    IconButton(
                                      tooltip:
                                          "Facturación Electrónica (DTE) "
                                          "— modo prueba",
                                      icon: const Icon(
                                        Icons.verified_outlined,
                                        color: Colors.indigo,
                                      ),
                                      onPressed: () {
                                        abrirDte(factura);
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
