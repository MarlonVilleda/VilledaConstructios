import 'package:flutter/material.dart';

import '../models/producto.dart';
import '../utils/colores.dart';
import '../utils/responsive.dart';

/// Abre un diálogo con buscador para elegir rápidamente un producto del
/// catálogo (filtra por código, nombre o categoría mientras se escribe).
/// Devuelve el producto elegido, o null si se cancela.
Future<Producto?> seleccionarProducto(
  BuildContext context,
  List<Producto> productos,
) {
  return showDialog<Producto>(
    context: context,
    builder: (_) => _DialogoSeleccionarProducto(productos: productos),
  );
}

class _DialogoSeleccionarProducto extends StatefulWidget {
  final List<Producto> productos;

  const _DialogoSeleccionarProducto({required this.productos});

  @override
  State<_DialogoSeleccionarProducto> createState() =>
      _DialogoSeleccionarProductoState();
}

class _DialogoSeleccionarProductoState
    extends State<_DialogoSeleccionarProducto> {
  final buscarController = TextEditingController();
  late List<Producto> filtrados;

  @override
  void initState() {
    super.initState();
    filtrados = widget.productos;
  }

  void buscar(String texto) {
    final busqueda = texto.trim().toLowerCase();

    setState(() {
      if (busqueda.isEmpty) {
        filtrados = widget.productos;
        return;
      }

      filtrados = widget.productos.where((producto) {
        return producto.nombre.toLowerCase().contains(busqueda) ||
            producto.codigo.toLowerCase().contains(busqueda) ||
            producto.categoria.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Buscar Producto"),
      content: SizedBox(
        width: anchoTarjeta(context, 460),
        height: 460,
        child: Column(
          children: [
            TextField(
              controller: buscarController,
              autofocus: true,
              onChanged: buscar,
              decoration: InputDecoration(
                hintText: "Buscar por código, nombre o categoría...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: filtrados.isEmpty
                  ? Center(
                      child: Text(
                        "Sin resultados",
                        style: TextStyle(color: context.colorTextoSecundario),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtrados.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final producto = filtrados[index];

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colores.primario.withValues(
                              alpha: .12,
                            ),
                            child: Text(
                              producto.codigo,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colores.primario,
                              ),
                            ),
                          ),
                          title: Text(producto.nombre),
                          subtitle: Text(
                            "${producto.categoria.isEmpty ? "Sin categoría" : producto.categoria} "
                            "· Stock: ${producto.stock.toStringAsFixed(0)}",
                          ),
                          trailing: Text(
                            "\$${producto.precioVenta.toStringAsFixed(2)}",
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          onTap: () => Navigator.pop(context, producto),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar"),
        ),
      ],
    );
  }

  @override
  void dispose() {
    buscarController.dispose();
    super.dispose();
  }
}
