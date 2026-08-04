import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'database.dart';

import 'models/cliente.dart';
import 'models/cotizacion.dart';
import 'models/factura.dart';
import 'models/producto.dart';
import 'models/proyecto.dart';

import 'cotizacion_form.dart';
import 'factura_form.dart';
import 'pdf/pdf_cotizacion.dart';
import 'whatsap/enviar_cotizacion.dart';

import 'utils/colores.dart';
import 'utils/formatos.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/estado_badge.dart';
import 'widgets/titulo_pagina.dart';

class CotizacionesPage extends StatefulWidget {
  const CotizacionesPage({super.key});

  @override
  State<CotizacionesPage> createState() => _CotizacionesPageState();
}

class _CotizacionesPageState extends State<CotizacionesPage> {
  final buscarController = TextEditingController();

  List<Cotizacion> cotizaciones = [];

  List<Cotizacion> cotizacionesFiltradas = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();

    cargarCotizaciones();
  }

  Future<void> cargarCotizaciones() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerCotizaciones();

      cotizaciones = datos.map((e) => Cotizacion.fromMap(e)).toList();

      cotizacionesFiltradas = List.from(cotizaciones);
    } catch (e) {
      debugPrint(e.toString());

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  void buscarCotizacion(String texto) {
    if (texto.trim().isEmpty) {
      setState(() {
        cotizacionesFiltradas = List.from(cotizaciones);
      });

      return;
    }

    final busqueda = texto.toLowerCase();

    setState(() {
      cotizacionesFiltradas = cotizaciones.where((cotizacion) {
        return cotizacion.numero.toLowerCase().contains(busqueda) ||
            cotizacion.estado.toLowerCase().contains(busqueda) ||
            cotizacion.total.toString().contains(busqueda);
      }).toList();
    });
  }

  Future<void> nuevaCotizacion() async {
    final resultado = await Navigator.push(
      context,

      MaterialPageRoute(builder: (_) => const CotizacionFormPage()),
    );

    if (resultado == true) {
      cargarCotizaciones();
    }
  }

  Future<void> editarCotizacion(Cotizacion cotizacion) async {
    if (cotizacion.estado == "Facturada") {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              "Esta cotización ya fue facturada y no se puede editar",
            ),
          ),
        );
      return;
    }

    final resultado = await Navigator.push(
      context,

      MaterialPageRoute(
        builder: (_) => CotizacionFormPage(cotizacion: cotizacion),
      ),
    );

    if (resultado == true) {
      cargarCotizaciones();
    }
  }

  Future<void> eliminarCotizacion(Cotizacion cotizacion) async {
    final eliminar = await showDialog<bool>(
      context: context,

      builder: (_) => AlertDialog(
        title: const Text("Eliminar Cotización"),

        content: Text("¿Desea eliminar la cotización ${cotizacion.numero}?"),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
            },

            child: const Text("Cancelar"),
          ),

          ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true);
            },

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
      await DatabaseService.eliminarCotizacion(cotizacion.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Cotización eliminada correctamente")),
        );

      cargarCotizaciones();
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
        title: const Text("Cotizaciones"),

        backgroundColor: const Color(0xff163A5F),

        foregroundColor: Colors.white,
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevaCotizacion,

        backgroundColor: const Color(0xff163A5F),

        icon: const Icon(Icons.add),

        label: const Text("Nueva Cotización"),
      ),

      body: Padding(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const TituloPagina(
              titulo: "Cotizaciones",

              subtitulo: "Administración de cotizaciones",
            ),

            const SizedBox(height: 20),

            Buscador(
              controller: buscarController,

              hint: "Buscar cotización...",

              onChanged: buscarCotizacion,
            ),

            const SizedBox(height: 15),

            Text(
              "Total de cotizaciones: ${cotizacionesFiltradas.length}",

              style: const TextStyle(
                fontWeight: FontWeight.bold,

                color: Colors.grey,

                fontSize: 15,
              ),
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
                        columnSpacing: 35,

                        horizontalMargin: 20,

                        headingRowHeight: 55,

                        dataRowMinHeight: 55,

                        dataRowMaxHeight: 55,

                        showBottomBorder: true,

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
                              "Subtotal",

                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),

                          DataColumn(
                            label: Text(
                              "IVA",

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
                              "Acciones",

                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],

                        rows: cotizacionesFiltradas.map((cotizacion) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(cotizacion.numero),

                                onTap: () {
                                  editarCotizacion(cotizacion);
                                },
                              ),

                              DataCell(Text(cotizacion.fecha)),

                              DataCell(EstadoBadge(estado: cotizacion.estado)),

                              DataCell(
                                Text(
                                  "\$${cotizacion.subtotal.toStringAsFixed(2)}",
                                ),
                              ),

                              DataCell(
                                Text("\$${cotizacion.iva.toStringAsFixed(2)}"),
                              ),

                              DataCell(
                                Text(
                                  "\$${cotizacion.total.toStringAsFixed(2)}",

                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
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
                                        editarCotizacion(cotizacion);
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
                                          eliminarCotizacion(cotizacion);
                                        },
                                      ),

                                    IconButton(
                                      tooltip: "PDF",

                                      icon: const Icon(
                                        Icons.picture_as_pdf,

                                        color: Colors.deepOrange,
                                      ),

                                      onPressed: () {
                                        generarPDF(cotizacion);
                                      },
                                    ),

                                    IconButton(
                                      tooltip: "Enviar por WhatsApp",

                                      icon: const Icon(
                                        Icons.chat,

                                        color: Colors.teal,
                                      ),

                                      onPressed: () {
                                        enviarPorWhatsApp(cotizacion);
                                      },
                                    ),

                                    IconButton(
                                      tooltip: cotizacion.estado == "Facturada"
                                          ? "Ya facturada"
                                          : "Facturar",

                                      icon: Icon(
                                        Icons.receipt_long,

                                        color: cotizacion.estado == "Facturada"
                                            ? Colors.grey
                                            : Colors.green,
                                      ),

                                      onPressed: () {
                                        facturarCotizacion(cotizacion);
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
                            "Total Cotizaciones",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            "${cotizacionesFiltradas.length}",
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
                            "${cotizaciones.where((e) => e.estado == "Pendiente").length}",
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
                            "Aprobadas",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            "${cotizaciones.where((e) => e.estado == "Aprobada").length}",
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

  //=========================================
  // RESUMEN GENERAL
  //=========================================

  double get totalCotizaciones {
    double total = 0;

    for (var cotizacion in cotizaciones) {
      total += cotizacion.total;
    }

    return total;
  }

  int get totalPendientes {
    return cotizaciones.where((e) => e.estado == "Pendiente").length;
  }

  int get totalAprobadas {
    return cotizaciones.where((e) => e.estado == "Aprobada").length;
  }

  int get totalFacturadas {
    return cotizaciones.where((e) => e.estado == "Facturada").length;
  }

  //=========================================
  // FUTURO PDF
  //=========================================

  Future<void> generarPDF(Cotizacion cotizacion) async {
    try {
      final clienteMap = await DatabaseService.obtenerClientePorId(
        cotizacion.clienteId!,
      );

      if (clienteMap == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text("No se encontró el cliente de esta cotización"),
            ),
          );
        return;
      }

      final cliente = Cliente.fromMap(clienteMap);

      Proyecto? proyecto;
      if (cotizacion.proyectoId != null) {
        final proyectoMap = await DatabaseService.obtenerProyectoPorId(
          cotizacion.proyectoId!,
        );
        if (proyectoMap != null) {
          proyecto = Proyecto.fromMap(proyectoMap);
        }
      }

      final detalle = await DatabaseService.obtenerDetalleCotizacion(
        cotizacion.id!,
      );

      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final bytes = await PdfCotizacion.generar(
        cotizacion: cotizacion,
        cliente: cliente,
        proyecto: proyecto,
        detalle: detalle,
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Cotizacion_${cotizacion.numero}.pdf",
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  //=========================================
  // ENVIAR POR WHATSAPP
  //=========================================

  Future<void> enviarPorWhatsApp(Cotizacion cotizacion) async {
    try {
      final clienteMap = await DatabaseService.obtenerClientePorId(
        cotizacion.clienteId!,
      );

      if (clienteMap == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text("No se encontró el cliente de esta cotización"),
            ),
          );
        return;
      }

      final cliente = Cliente.fromMap(clienteMap);

      Proyecto? proyecto;
      if (cotizacion.proyectoId != null) {
        final proyectoMap = await DatabaseService.obtenerProyectoPorId(
          cotizacion.proyectoId!,
        );
        if (proyectoMap != null) {
          proyecto = Proyecto.fromMap(proyectoMap);
        }
      }

      final detalle = await DatabaseService.obtenerDetalleCotizacion(
        cotizacion.id!,
      );

      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final bytes = await PdfCotizacion.generar(
        cotizacion: cotizacion,
        cliente: cliente,
        proyecto: proyecto,
        detalle: detalle,
        configuracion: configuracion,
      );

      if (!mounted) return;

      await enviarCotizacionWhatsApp(
        context,
        cliente: cliente,
        cotizacion: cotizacion,
        pdfBytes: bytes,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  //=========================================
  // CONVERTIR COTIZACION EN FACTURA
  //=========================================

  Future<void> facturarCotizacion(Cotizacion cotizacion) async {
    if (cotizacion.estado == "Facturada") {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Esta cotización ya fue facturada")),
        );
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Generar Factura"),
        content: Text(
          "¿Desea generar una factura a partir de la cotización "
          "${cotizacion.numero}?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text("Facturar"),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      final detalleCotizacion = await DatabaseService.obtenerDetalleCotizacion(
        cotizacion.id!,
      );

      final facturasDB = await DatabaseService.obtenerFacturas();
      final numero = Formatos.siguienteNumero(facturasDB, "FAC-");

      final factura = Factura(
        numero: numero,
        clienteId: cotizacion.clienteId,
        proyectoId: cotizacion.proyectoId,
        subtotal: cotizacion.subtotal,
        iva: cotizacion.iva,
        total: cotizacion.total,
        estado: "Pendiente",
        fecha: DateTime.now().toIso8601String().substring(0, 10),
        observaciones: "Generada desde la cotización ${cotizacion.numero}",
      );

      await DatabaseService.insertarFactura(factura.toMap());

      final listaFacturas = await DatabaseService.obtenerFacturas();
      final facturaId = listaFacturas.first["id"];

      for (final item in detalleCotizacion) {
        await DatabaseService.insertarDetalleFactura({
          "factura_id": facturaId,
          "producto_id": item["producto_id"],
          "descripcion": item["descripcion"],
          "cantidad": item["cantidad"],
          "precio": item["precio"],
          "total": item["total"],
        });
      }

      // Descuenta el stock de los productos vendidos (una cotización no
      // descuenta stock; solo al convertirse en factura, que sí es una
      // venta real).
      final productosDB = await DatabaseService.obtenerProductos();
      final productos = productosDB.map((e) => Producto.fromMap(e)).toList();

      for (final item in detalleCotizacion) {
        final productoId = item["producto_id"];
        if (productoId == null) continue;

        Producto? producto;
        try {
          producto = productos.firstWhere((p) => p.id == productoId);
        } catch (_) {
          producto = null;
        }
        if (producto == null) continue;

        final cantidad = (item["cantidad"] as num).toDouble();

        await DatabaseService.actualizarProducto(producto.id!, {
          "stock": producto.stock - cantidad,
        });
      }

      await DatabaseService.actualizarCotizacion(cotizacion.id!, {
        "estado": "Facturada",
      });

      if (!mounted) return;

      cargarCotizaciones();

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text("Factura $numero generada correctamente"),
            action: SnackBarAction(
              label: "Ver",
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FacturaFormPage(
                      factura: Factura.fromMap(listaFacturas.first),
                    ),
                  ),
                );
              },
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }
  //=========================================
  // FORMATO DE MONEDA
  //=========================================

  String formatoMoneda(double valor) {
    return "\$${valor.toStringAsFixed(2)}";
  }

  //=========================================
  // REFRESCAR
  //=========================================

  Future<void> refrescar() async {
    await cargarCotizaciones();
  }

  //=========================================
  // LIMPIAR BUSCADOR
  //=========================================

  void limpiarBusqueda() {
    buscarController.clear();

    buscarCotizacion("");
  }

  @override
  void dispose() {
    buscarController.dispose();

    super.dispose();
  }
}
