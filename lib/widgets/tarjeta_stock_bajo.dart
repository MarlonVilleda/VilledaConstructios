import 'package:flutter/material.dart';

import '../database.dart';
import '../models/producto.dart';
import '../utils/colores.dart';

/// Lista los productos cuyo stock actual llegó a su stock mínimo
/// configurado (solo considera productos con stock mínimo mayor a 0).
class TarjetaStockBajo extends StatefulWidget {
  const TarjetaStockBajo({super.key});

  @override
  State<TarjetaStockBajo> createState() => _TarjetaStockBajoState();
}

class _TarjetaStockBajoState extends State<TarjetaStockBajo> {
  bool cargando = true;
  List<Producto> productosBajos = [];

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    try {
      final datos = await DatabaseService.obtenerProductos();
      final productos = datos.map((e) => Producto.fromMap(e)).toList();

      productosBajos = productos
          .where((p) => p.stockMinimo > 0 && p.stock <= p.stockMinimo)
          .toList();
    } catch (e) {
      debugPrint(e.toString());
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: context.colorBorde),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: cargando
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 30),
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: productosBajos.isEmpty
                            ? Colores.exito
                            : Colores.alerta,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "Stock bajo",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: context.colorTextoPrincipal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (productosBajos.isEmpty)
                    Text(
                      "Todo el inventario está en buen nivel.",
                      style: TextStyle(color: context.colorTextoSecundario),
                    )
                  else
                    Column(
                      children: productosBajos.map((producto) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  "${producto.codigo} · ${producto.nombre}",
                                  style: TextStyle(
                                    color: context.colorTextoPrincipal,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colores.alerta.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  "Stock: ${producto.stock.toStringAsFixed(0)} "
                                  "/ mín. ${producto.stockMinimo.toStringAsFixed(0)}",
                                  style: const TextStyle(
                                    color: Colores.alerta,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
      ),
    );
  }
}
