import 'package:flutter/material.dart';

import 'database.dart';
import 'models/producto.dart';
import 'producto_form.dart';

import 'utils/cache_local.dart';
import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/estado_badge.dart';
import 'widgets/titulo_pagina.dart';

class ProductosPage extends StatefulWidget {
  const ProductosPage({super.key});

  @override
  State<ProductosPage> createState() => _ProductosPageState();
}

class _ProductosPageState extends State<ProductosPage> {
  final buscarController = TextEditingController();

  List<Producto> productos = [];
  List<Producto> productosFiltrados = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarProductos();
  }

  Future<void> cargarProductos() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerProductos();
      await CacheLocal.guardar('productos', datos);

      productos = datos.map((e) => Producto.fromMap(e)).toList();
      productosFiltrados = List.from(productos);
    } catch (e) {
      debugPrint(e.toString());

      final cache = await CacheLocal.leer('productos');

      if (cache != null) {
        productos = cache.map((e) => Producto.fromMap(e)).toList();
        productosFiltrados = List.from(productos);
      } else if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  void buscarProducto(String texto) {
    if (texto.trim().isEmpty) {
      setState(() {
        productosFiltrados = List.from(productos);
      });
      return;
    }

    final busqueda = texto.toLowerCase();

    setState(() {
      productosFiltrados = productos.where((producto) {
        return producto.nombre.toLowerCase().contains(busqueda) ||
            producto.codigo.toLowerCase().contains(busqueda) ||
            producto.categoria.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  Future<void> nuevoProducto() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProductoFormPage()),
    );

    if (resultado == true) {
      cargarProductos();
    }
  }

  Future<void> editarProducto(Producto producto) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductoFormPage(producto: producto)),
    );

    if (resultado == true) {
      cargarProductos();
    }
  }

  /// Por control de inventario, un producto nunca se borra: solo se
  /// suspende (deja de poder elegirse en cotizaciones/facturas
  /// nuevas, pero el historial que ya lo usa no se pierde).
  Future<void> alternarActivoProducto(Producto producto) async {
    final suspender = producto.activo;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(suspender ? "Suspender Producto" : "Reactivar Producto"),
        content: Text(
          suspender
              ? "¿Desea suspender \"${producto.nombre}\"? Ya no se podrá "
                    "elegir en cotizaciones o facturas nuevas."
              : "¿Desea reactivar \"${producto.nombre}\"?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: suspender ? Colors.red : Colors.green,
              foregroundColor: Colors.white,
            ),
            child: Text(suspender ? "Suspender" : "Reactivar"),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await DatabaseService.actualizarProducto(producto.id!, {
        "activo": !suspender,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              suspender ? "Producto suspendido" : "Producto reactivado",
            ),
          ),
        );

      cargarProductos();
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
        title: const Text("Productos"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: SesionActual.esAdmin
          ? FloatingActionButton.extended(
              onPressed: nuevoProducto,
              backgroundColor: const Color(0xff163A5F),
              icon: const Icon(Icons.add),
              label: const Text("Nuevo Producto"),
            )
          : null,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Productos",
              subtitulo: "Catálogo de productos y servicios",
            ),
            const SizedBox(height: 20),
            Buscador(
              controller: buscarController,
              hint: "Buscar producto...",
              onChanged: buscarProducto,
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
                              "Código",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Nombre",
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
                              "Precio Venta",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Stock",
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
                              "Acciones",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: productosFiltrados.map((producto) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(producto.codigo),
                                onTap: SesionActual.esAdmin
                                    ? () => editarProducto(producto)
                                    : null,
                              ),
                              DataCell(Text(producto.nombre)),
                              DataCell(Text(producto.categoria)),
                              DataCell(
                                Text(
                                  "\$${producto.precioVenta.toStringAsFixed(2)}",
                                ),
                              ),
                              DataCell(Text(producto.stock.toStringAsFixed(2))),
                              DataCell(
                                EstadoBadge(
                                  estado: producto.activo
                                      ? "Activo"
                                      : "Inactivo",
                                ),
                              ),
                              DataCell(
                                Row(
                                  children: [
                                    if (SesionActual.esAdmin)
                                      IconButton(
                                        tooltip: "Editar",
                                        icon: const Icon(
                                          Icons.edit,
                                          color: Colors.blue,
                                        ),
                                        onPressed: () {
                                          editarProducto(producto);
                                        },
                                      ),
                                    if (SesionActual.esAdmin)
                                      IconButton(
                                        tooltip: producto.activo
                                            ? "Suspender"
                                            : "Reactivar",
                                        icon: Icon(
                                          producto.activo
                                              ? Icons.block
                                              : Icons.check_circle,
                                          color: producto.activo
                                              ? Colors.red
                                              : Colors.green,
                                        ),
                                        onPressed: () {
                                          alternarActivoProducto(producto);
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
