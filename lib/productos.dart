import 'package:flutter/material.dart';

import 'database.dart';
import 'models/producto.dart';
import 'producto_form.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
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

      productos = datos.map((e) => Producto.fromMap(e)).toList();
      productosFiltrados = List.from(productos);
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

  Future<void> eliminarProducto(Producto producto) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Producto"),
        content: Text("¿Desea eliminar \"${producto.nombre}\"?"),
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
            child: const Text("Eliminar"),
          ),
        ],
      ),
    );

    if (eliminar != true) return;

    try {
      await DatabaseService.eliminarProducto(producto.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Producto eliminado correctamente")),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevoProducto,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Nuevo Producto"),
      ),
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
                                onTap: () => editarProducto(producto),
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
                                Row(
                                  children: [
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
                                        tooltip: "Eliminar",
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () {
                                          eliminarProducto(producto);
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
