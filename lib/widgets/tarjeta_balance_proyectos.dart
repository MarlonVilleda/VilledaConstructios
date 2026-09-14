import 'package:flutter/material.dart';

import '../database.dart';
import '../models/factura.dart';
import '../models/gasto.dart';
import '../models/proyecto.dart';
import '../utils/colores.dart';

class _BalanceProyecto {
  final Proyecto proyecto;
  final double ingresos;
  final double gastos;

  _BalanceProyecto({
    required this.proyecto,
    required this.ingresos,
    required this.gastos,
  });

  double get balance => ingresos - gastos;
}

/// Cuánto dinero queda (o falta) en cada proyecto: lo facturado/cobrado
/// menos lo gastado. Ordena los proyectos "en rojo" (gastaron más de lo
/// que han cobrado) primero, para verlos de un vistazo en el Dashboard
/// sin tener que entrar al reporte de Rentabilidad por Proyecto.
class TarjetaBalanceProyectos extends StatefulWidget {
  const TarjetaBalanceProyectos({super.key});

  @override
  State<TarjetaBalanceProyectos> createState() =>
      _TarjetaBalanceProyectosState();
}

class _TarjetaBalanceProyectosState extends State<TarjetaBalanceProyectos> {
  bool cargando = true;
  List<_BalanceProyecto> balances = [];

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    try {
      final proyectosDatos = await DatabaseService.obtenerProyectos();
      final facturasDatos = await DatabaseService.obtenerFacturas();
      final gastosDatos = await DatabaseService.obtenerGastos();

      final proyectos = proyectosDatos
          .map((e) => Proyecto.fromMap(e))
          .toList();
      final facturas = facturasDatos.map((e) => Factura.fromMap(e)).toList();
      final gastos = gastosDatos.map((e) => Gasto.fromMap(e)).toList();

      balances = proyectos
          .where((p) => p.estado != "Cancelado")
          .map((proyecto) {
            final ingresos = facturas
                .where((f) => f.proyectoId == proyecto.id)
                .fold(0.0, (suma, f) => suma + f.total);

            final gastosProyecto = gastos
                .where((g) => g.proyectoId == proyecto.id)
                .fold(0.0, (suma, g) => suma + g.monto);

            return _BalanceProyecto(
              proyecto: proyecto,
              ingresos: ingresos,
              gastos: gastosProyecto,
            );
          })
          .where((b) => b.ingresos > 0 || b.gastos > 0)
          .toList();

      balances.sort((a, b) => a.balance.compareTo(b.balance));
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
    final hayProyectosEnRojo = balances.any((b) => b.balance < 0);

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
                        hayProyectosEnRojo
                            ? Icons.trending_down
                            : Icons.trending_up,
                        color: hayProyectosEnRojo
                            ? Colores.peligro
                            : Colores.exito,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        "Balance por Proyecto",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: context.colorTextoPrincipal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Lo cobrado (facturado) menos lo gastado, por proyecto",
                    style: TextStyle(
                      fontSize: 12,
                      color: context.colorTextoSecundario,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (balances.isEmpty)
                    Text(
                      "Todavía no hay ingresos ni gastos registrados en "
                      "ningún proyecto.",
                      style: TextStyle(color: context.colorTextoSecundario),
                    )
                  else
                    Column(
                      children: balances.map((b) {
                        final enRojo = b.balance < 0;
                        final color = enRojo ? Colores.peligro : Colores.exito;

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      b.proyecto.nombre,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: context.colorTextoPrincipal,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      "Cobrado \$${b.ingresos.toStringAsFixed(2)}"
                                      " · Gastado \$${b.gastos.toStringAsFixed(2)}",
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: context.colorTextoSecundario,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  enRojo
                                      ? "-\$${b.balance.abs().toStringAsFixed(2)}"
                                      : "\$${b.balance.toStringAsFixed(2)}",
                                  style: TextStyle(
                                    color: color,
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
