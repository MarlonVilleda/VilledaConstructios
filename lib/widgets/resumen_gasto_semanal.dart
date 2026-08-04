import 'package:flutter/material.dart';

import '../database.dart';
import '../models/pago.dart';
import '../utils/colores.dart';

/// Tarjeta resumen (sin gráfica) de cuánto se ha pagado de nómina en la
/// semana actual (lunes a domingo), reemplazando la gráfica de barras
/// que mostraba el histórico de las últimas semanas.
class ResumenGastoSemanal extends StatefulWidget {
  const ResumenGastoSemanal({super.key});

  @override
  State<ResumenGastoSemanal> createState() => _ResumenGastoSemanalState();
}

class _ResumenGastoSemanalState extends State<ResumenGastoSemanal> {
  bool cargando = true;
  double totalSemana = 0;
  int cantidadPagos = 0;

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    try {
      final datos = await DatabaseService.obtenerTabla("pagos");
      final pagos = datos.map((e) => Pago.fromMap(e)).toList();

      final hoy = DateTime.now();
      final inicioSemana = DateTime(
        hoy.year,
        hoy.month,
        hoy.day,
      ).subtract(Duration(days: hoy.weekday - 1));
      final finSemana = inicioSemana.add(const Duration(days: 7));

      double total = 0;
      int cantidad = 0;

      for (final pago in pagos) {
        final fecha = DateTime.tryParse(pago.fechaPago);
        if (fecha == null) continue;

        if (!fecha.isBefore(inicioSemana) && fecha.isBefore(finSemana)) {
          total += pago.total;
          cantidad++;
        }
      }

      totalSemana = total;
      cantidadPagos = cantidad;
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
            ? const SizedBox(
                height: 40,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            : Row(
                children: [
                  Icon(
                    Icons.calendar_view_week,
                    color: Colores.primario,
                    size: 32,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Gasto de nómina esta semana",
                          style: TextStyle(
                            fontSize: 13,
                            color: context.colorTextoSecundario,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "\$${totalSemana.toStringAsFixed(2)}",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: context.colorTextoPrincipal,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colores.exito.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      "$cantidadPagos pago(s)",
                      style: const TextStyle(
                        color: Colores.exito,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
