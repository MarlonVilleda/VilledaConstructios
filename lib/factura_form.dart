import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database.dart';

import 'models/cliente.dart';
import 'models/proyecto.dart';
import 'models/producto.dart';
import 'models/factura.dart';

import 'utils/colores.dart';
import 'utils/formatos.dart';
import 'utils/responsive.dart';
import 'utils/sesion_actual.dart';

import 'widgets/boton_guardar.dart';
import 'widgets/selector_producto.dart';
import 'widgets/titulo_pagina.dart';

class FacturaFormPage extends StatefulWidget {
  final Factura? factura;

  const FacturaFormPage({super.key, this.factura});

  @override
  State<FacturaFormPage> createState() => _FacturaFormPageState();
}

class _FacturaFormPageState extends State<FacturaFormPage> {
  final numeroController = TextEditingController();
  final fechaController = TextEditingController();
  final observacionesController = TextEditingController();

  bool editando = false;
  bool guardando = false;
  bool cargando = true;

  Cliente? clienteSeleccionado;
  Proyecto? proyectoSeleccionado;

  String estado = "Pendiente";

  bool aplicarIva = true;

  List<Cliente> clientes = [];
  List<Proyecto> proyectos = [];
  List<Producto> productos = [];

  /// Solo los productos activos se pueden elegir en líneas nuevas
  /// (un producto suspendido no desaparece del historial, pero ya no
  /// se puede seguir facturando).
  List<Producto> get productosActivos =>
      productos.where((p) => p.activo).toList();

  List<Map<String, dynamic>> detalle = [];

  double subtotal = 0;
  double iva = 0;
  double total = 0;

  @override
  void initState() {
    super.initState();

    cargarDatos();

    if (widget.factura != null) {
      editando = true;

      numeroController.text = widget.factura!.numero;
      fechaController.text = widget.factura!.fecha;
      observacionesController.text = widget.factura!.observaciones;
      estado = widget.factura!.estado;
    } else {
      fechaController.text = DateTime.now().toIso8601String().substring(0, 10);

      // El número real (correlativo) se asigna en cargarDatos(), una
      // vez que se conocen las facturas ya existentes.
      numeroController.text = "Generando...";
    }
  }

  Future<void> cargarDatos() async {
    try {
      final clientesDB = await DatabaseService.obtenerClientes();
      final proyectosDB = await DatabaseService.obtenerProyectos();
      final productosDB = await DatabaseService.obtenerProductos();

      clientes = clientesDB.map((e) => Cliente.fromMap(e)).toList();
      proyectos = proyectosDB.map((e) => Proyecto.fromMap(e)).toList();
      productos = productosDB.map((e) => Producto.fromMap(e)).toList();

      if (widget.factura == null) {
        final facturasDB = await DatabaseService.obtenerFacturas();
        numeroController.text = Formatos.siguienteNumero(facturasDB, "FAC-");
      }

      if (widget.factura != null) {
        await cargarDetalleFactura();

        try {
          clienteSeleccionado = clientes.firstWhere(
            (c) => c.id == widget.factura!.clienteId,
          );
        } catch (_) {}

        if (widget.factura!.proyectoId != null) {
          try {
            proyectoSeleccionado = proyectos.firstWhere(
              (p) => p.id == widget.factura!.proyectoId,
            );
          } catch (_) {}
        }

        aplicarIva = widget.factura!.iva > 0;

        calcularTotales();
      }

      if (mounted) {
        setState(() {
          cargando = false;
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> cargarDetalleFactura() async {
    final detalleDB = await DatabaseService.obtenerDetalleFactura(
      widget.factura!.id!,
    );

    detalle.clear();

    for (final item in detalleDB) {
      Producto? producto;

      try {
        producto = productos.firstWhere((p) => p.id == item["producto_id"]);
      } catch (_) {
        producto = null;
      }

      detalle.add({
        "producto": producto,
        "producto_id": item["producto_id"],
        "descripcion": item["descripcion"],
        "cantidad": (item["cantidad"] as num).toDouble(),
        "precio": (item["precio"] as num).toDouble(),
        "total": (item["total"] as num).toDouble(),
      });
    }
  }

  void agregarFila() {
    setState(() {
      detalle.add({
        "producto": null,
        "producto_id": null,
        "descripcion": "",
        "cantidad": 1.0,
        "precio": 0.0,
        "total": 0.0,
      });
    });
  }

  /// Compara [cantidad] contra el stock de [producto]. Si no se pasa
  /// del stock, la devuelve tal cual. Si se pasa: un admin puede
  /// seguir (solo se le avisa), pero cualquier otro usuario queda
  /// limitado a lo que hay disponible.
  double validarCantidadContraStock(Producto producto, double cantidad) {
    // El admin sí puede agotar el stock (incluso dejarlo en 0 o
    // negativo), pero siempre se le avisa.
    if (SesionActual.esAdmin) {
      if (cantidad > producto.stock) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              backgroundColor: Colors.orange,
              content: Text(
                "Atención: solo hay ${producto.stock.toStringAsFixed(0)} "
                "unidades de \"${producto.nombre}\" en stock",
              ),
            ),
          );
      }
      return cantidad;
    }

    // Cualquier otro usuario no puede dejar el stock en 0: siempre
    // debe quedar al menos 1 unidad disponible.
    final maximoPermitido = producto.stock > 0 ? producto.stock - 1 : 0.0;

    if (cantidad <= maximoPermitido) return cantidad;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            "No puedes dejar \"${producto.nombre}\" en 0: debe quedar "
            "al menos 1 en existencia. Se ajustó la cantidad a "
            "${maximoPermitido.toStringAsFixed(0)}.",
          ),
        ),
      );

    return maximoPermitido;
  }

  void calcularTotales() {
    subtotal = 0;

    for (final item in detalle) {
      subtotal += item["total"];
    }

    iva = aplicarIva ? subtotal * 0.13 : 0;
    total = subtotal + iva;

    setState(() {});
  }

  Future<void> guardarFactura() async {
    if (clienteSeleccionado == null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text("Seleccione un cliente")));
      return;
    }

    if (detalle.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text("Agregue al menos un producto o servicio"),
          ),
        );
      return;
    }

    final hayCantidadInvalida = detalle.any(
      (item) => (item["cantidad"] as double) <= 0,
    );
    if (hayCantidadInvalida) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text("Cada línea debe tener una cantidad mayor a 0"),
          ),
        );
      return;
    }

    final hayPrecioInvalido = detalle.any(
      (item) => (item["precio"] as double) < 0,
    );
    if (hayPrecioInvalido) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("El precio no puede ser negativo")),
        );
      return;
    }

    // Última barrera antes de guardar: un usuario que no sea admin no
    // puede dejar el stock en 0 (el admin sí puede, ya se le avisó al
    // escribir la cantidad).
    if (!SesionActual.esAdmin) {
      for (final item in detalle) {
        final producto = item["producto"] as Producto?;
        if (producto == null) continue;

        final cantidad = item["cantidad"] as double;
        final maximoPermitido = producto.stock > 0 ? producto.stock - 1 : 0.0;

        if (cantidad > maximoPermitido) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  "No puedes dejar \"${producto.nombre}\" en 0 "
                  "(máximo disponible: "
                  "${maximoPermitido.toStringAsFixed(0)})",
                ),
              ),
            );
          return;
        }
      }
    }

    setState(() {
      guardando = true;
    });

    try {
      final factura = Factura(
        id: widget.factura?.id,
        numero: numeroController.text.trim(),
        clienteId: clienteSeleccionado!.id!,
        proyectoId: proyectoSeleccionado?.id,
        subtotal: subtotal,
        iva: iva,
        total: total,
        estado: estado,
        fecha: fechaController.text,
        observaciones: observacionesController.text.trim(),
      );

      if (editando) {
        await DatabaseService.actualizarFactura(factura.id!, factura.toMap());

        await DatabaseService.eliminarDetalleFactura(factura.id!);
      } else {
        await DatabaseService.insertarFactura(factura.toMap());
      }

      final lista = await DatabaseService.obtenerFacturas();
      final ultimoId = lista.first["id"];

      for (final item in detalle) {
        await DatabaseService.insertarDetalleFactura({
          "factura_id": editando ? factura.id : ultimoId,
          "producto_id": item["producto_id"],
          "descripcion": item["descripcion"],
          "cantidad": item["cantidad"],
          "precio": item["precio"],
          "total": item["total"],
        });
      }

      // Descuenta stock solo al crear una factura nueva (no al editar,
      // porque el detalle se borra y reinserta en cada edición y eso
      // descontaría dos veces).
      if (!editando) {
        for (final item in detalle) {
          final producto = item["producto"] as Producto?;
          if (producto == null) continue;

          final cantidad = item["cantidad"] as double;

          await DatabaseService.actualizarProducto(producto.id!, {
            "stock": producto.stock - cantidad,
          });
        }
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        guardando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        title: Text(editando ? "Editar Factura" : "Nueva Factura"),
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Container(
                  width: anchoTarjeta(context, 1100),
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: context.colorFondoTarjeta,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: const [
                      BoxShadow(blurRadius: 10, color: Colors.black12),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TituloPagina(
                        titulo: editando ? "Editar Factura" : "Nueva Factura",
                        subtitulo: "Información General",
                      ),

                      const SizedBox(height: 25),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: numeroController,
                              readOnly: true,
                              enabled: false,
                              decoration: InputDecoration(
                                labelText: "Número",
                                helperText: "Generado automáticamente",
                                prefixIcon: const Icon(Icons.tag),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: TextField(
                              controller: fechaController,
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: "Fecha",
                                prefixIcon: const Icon(Icons.calendar_today),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onTap: () async {
                                final fecha = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime.now(),
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(2100),
                                );

                                if (fecha != null) {
                                  fechaController.text = fecha
                                      .toIso8601String()
                                      .substring(0, 10);
                                }
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      DropdownButtonFormField<String>(
                        value: estado,
                        decoration: InputDecoration(
                          labelText: "Estado",
                          helperText:
                              "\"Pagada\" también se actualiza sola al "
                              "registrar abonos por el total",
                          prefixIcon: const Icon(Icons.flag),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: "Pendiente",
                            child: Text("Pendiente"),
                          ),
                          DropdownMenuItem(
                            value: "Pagada",
                            child: Text("Pagada"),
                          ),
                          DropdownMenuItem(
                            value: "Anulada",
                            child: Text("Anulada"),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() {
                            estado = value!;
                          });
                        },
                      ),

                      const SizedBox(height: 20),

                      DropdownButtonFormField<Cliente>(
                        value: clienteSeleccionado,
                        decoration: InputDecoration(
                          labelText: "Cliente",
                          prefixIcon: const Icon(Icons.person),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: clientes.map((cliente) {
                          return DropdownMenuItem(
                            value: cliente,
                            child: Text(cliente.nombre),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            clienteSeleccionado = value;
                          });
                        },
                      ),

                      const SizedBox(height: 20),

                      DropdownButtonFormField<Proyecto>(
                        value: proyectoSeleccionado,
                        decoration: InputDecoration(
                          labelText: "Proyecto",
                          prefixIcon: const Icon(Icons.home_work),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<Proyecto>(
                            value: null,
                            child: Text("Sin proyecto"),
                          ),
                          ...proyectos.map((proyecto) {
                            return DropdownMenuItem(
                              value: proyecto,
                              child: Text(proyecto.nombre),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          setState(() {
                            proyectoSeleccionado = value;
                          });
                        },
                      ),

                      const SizedBox(height: 20),

                      TextField(
                        controller: observacionesController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: "Observaciones",
                          prefixIcon: const Icon(Icons.description),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),

                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "Detalle de la Factura",
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  ElevatedButton.icon(
                                    onPressed: agregarFila,
                                    icon: const Icon(Icons.add),
                                    label: const Text("Agregar Concepto"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xff163A5F),
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 20),

                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  columnSpacing: 25,
                                  headingRowColor: WidgetStateProperty.all(
                                    context.colorFondoSuave,
                                  ),
                                  columns: const [
                                    DataColumn(label: Text("Producto")),
                                    DataColumn(label: Text("Descripción")),
                                    DataColumn(label: Text("Cantidad")),
                                    DataColumn(label: Text("Precio")),
                                    DataColumn(label: Text("Total")),
                                    DataColumn(label: Text("")),
                                  ],
                                  rows: List.generate(detalle.length, (index) {
                                    final item = detalle[index];

                                    return DataRow(
                                      cells: [
                                        DataCell(
                                          SizedBox(
                                            width: 220,
                                            child: _CeldaProducto(
                                              item: item,
                                              productos: productosActivos,
                                              onSeleccionar: (producto) {
                                                final cantidad =
                                                    validarCantidadContraStock(
                                                      producto,
                                                      item["cantidad"]
                                                          as double,
                                                    );

                                                setState(() {
                                                  item["producto"] = producto;
                                                  item["producto_id"] =
                                                      producto.id;
                                                  item["descripcion"] =
                                                      producto.nombre;
                                                  item["precio"] =
                                                      producto.precioVenta;
                                                  item["cantidad"] = cantidad;
                                                  item["total"] =
                                                      cantidad *
                                                      producto.precioVenta;
                                                  item["_version"] =
                                                      ((item["_version"]
                                                                  as int?) ??
                                                              0) +
                                                          1;
                                                });

                                                calcularTotales();
                                              },
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 250,
                                            child: item["producto"] != null
                                                ? Text(
                                                    item["descripcion"],
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  )
                                                : TextFormField(
                                                    initialValue:
                                                        item["descripcion"],
                                                    decoration:
                                                        const InputDecoration(
                                                          border:
                                                              OutlineInputBorder(),
                                                          isDense: true,
                                                          hintText:
                                                              "Concepto libre",
                                                        ),
                                                    onChanged: (value) {
                                                      item["descripcion"] =
                                                          value;
                                                    },
                                                  ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 80,
                                            child: TextFormField(
                                              key: ValueKey(
                                                'cantidad_${index}_${item["_version"] ?? 0}',
                                              ),
                                              initialValue: item["cantidad"]
                                                  .toString(),
                                              keyboardType:
                                                  const TextInputType.numberWithOptions(
                                                    decimal: true,
                                                  ),
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .deny(RegExp(r'-')),
                                              ],
                                              decoration: const InputDecoration(
                                                border: OutlineInputBorder(),
                                                isDense: true,
                                              ),
                                              onChanged: (value) {
                                                var cantidad =
                                                    double.tryParse(value) ?? 0;

                                                final producto =
                                                    item["producto"]
                                                        as Producto?;

                                                if (producto != null) {
                                                  final validada =
                                                      validarCantidadContraStock(
                                                        producto,
                                                        cantidad,
                                                      );

                                                  if (validada != cantidad) {
                                                    cantidad = validada;
                                                    item["_version"] =
                                                        ((item["_version"]
                                                                    as int?) ??
                                                                0) +
                                                            1;
                                                  }
                                                }

                                                setState(() {
                                                  item["cantidad"] = cantidad;
                                                  item["total"] =
                                                      cantidad *
                                                      item["precio"];
                                                });

                                                calcularTotales();
                                              },
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          SizedBox(
                                            width: 100,
                                            child: TextFormField(
                                              initialValue: item["precio"]
                                                  .toString(),
                                              keyboardType:
                                                  const TextInputType.numberWithOptions(
                                                    decimal: true,
                                                  ),
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .deny(RegExp(r'-')),
                                              ],
                                              decoration: const InputDecoration(
                                                border: OutlineInputBorder(),
                                                isDense: true,
                                              ),
                                              onChanged: (value) {
                                                final precio =
                                                    double.tryParse(value) ?? 0;

                                                item["precio"] = precio;
                                                item["total"] =
                                                    precio * item["cantidad"];

                                                calcularTotales();
                                              },
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            "\$${item["total"].toStringAsFixed(2)}",
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete,
                                              color: Colors.red,
                                            ),
                                            tooltip: "Eliminar Concepto",
                                            onPressed: () {
                                              setState(() {
                                                detalle.removeAt(index);
                                              });

                                              calcularTotales();
                                            },
                                          ),
                                        ),
                                      ],
                                    );
                                  }),
                                ),
                              ),

                              const SizedBox(height: 25),

                              Align(
                                alignment: Alignment.centerRight,
                                child: SizedBox(
                                  width: 380,
                                  child: Card(
                                    color: context.colorFondoSuave,
                                    elevation: 2,
                                    child: Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Column(
                                        children: [
                                          SwitchListTile(
                                            contentPadding: EdgeInsets.zero,
                                            title: const Text(
                                              "Incluir IVA (13%)",
                                            ),
                                            value: aplicarIva,
                                            onChanged: (value) {
                                              setState(() {
                                                aplicarIva = value;
                                              });

                                              calcularTotales();
                                            },
                                          ),

                                          const SizedBox(height: 5),

                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text(
                                                "Subtotal",
                                                style: TextStyle(fontSize: 18),
                                              ),
                                              Text(
                                                "\$${subtotal.toStringAsFixed(2)}",
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),

                                          const SizedBox(height: 15),

                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text(
                                                "IVA (13%)",
                                                style: TextStyle(fontSize: 18),
                                              ),
                                              Text(
                                                "\$${iva.toStringAsFixed(2)}",
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),

                                          const Divider(height: 30),

                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              const Text(
                                                "TOTAL",
                                                style: TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                "\$${total.toStringAsFixed(2)}",
                                                style: const TextStyle(
                                                  fontSize: 26,
                                                  color: Colors.green,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(height: 30),

                              if (guardando)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: CircularProgressIndicator(),
                                  ),
                                )
                              else
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () {
                                          Navigator.pop(context);
                                        },
                                        icon: const Icon(Icons.close),
                                        label: const Text("Cancelar"),
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(
                                            double.infinity,
                                            55,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      child: BotonGuardar(
                                        texto: editando
                                            ? "Actualizar Factura"
                                            : "Guardar Factura",
                                        onPressed: guardarFactura,
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    numeroController.dispose();
    fechaController.dispose();
    observacionesController.dispose();
    detalle.clear();
    super.dispose();
  }
}

/// Celda de la tabla de detalle que muestra el ID + nombre del producto
/// elegido (de solo lectura) o un botón para buscarlo si no hay ninguno
/// seleccionado todavía.
class _CeldaProducto extends StatelessWidget {
  final Map<String, dynamic> item;
  final List<Producto> productos;
  final ValueChanged<Producto> onSeleccionar;

  const _CeldaProducto({
    required this.item,
    required this.productos,
    required this.onSeleccionar,
  });

  Future<void> _buscar(BuildContext context) async {
    final producto = await seleccionarProducto(context, productos);
    if (producto == null) return;
    onSeleccionar(producto);
  }

  @override
  Widget build(BuildContext context) {
    final producto = item["producto"] as Producto?;

    if (producto == null) {
      return OutlinedButton.icon(
        onPressed: () => _buscar(context),
        icon: const Icon(Icons.search, size: 16),
        label: const Text("Buscar"),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _buscar(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: context.colorFondoSuave,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                "#${producto.id} · ${producto.nombre}",
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.edit, size: 14),
          ],
        ),
      ),
    );
  }
}
