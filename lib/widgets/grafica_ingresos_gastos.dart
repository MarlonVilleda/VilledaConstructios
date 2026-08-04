import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../database.dart';
import '../models/factura.dart';
import '../models/gasto.dart';

/// Compara ingresos (total de facturas) contra gastos, mes a mes,
/// durante los últimos 6 meses.
class GraficaIngresosGastos extends StatefulWidget {
  const GraficaIngresosGastos({super.key});

  @override
  State<GraficaIngresosGastos> createState() => _GraficaIngresosGastosState();
}

class _GraficaIngresosGastosState extends State<GraficaIngresosGastos> {
  bool cargando = true;
  List<_MesResumen> meses = [];

  static const _nombresMes = [
    "Ene",
    "Feb",
    "Mar",
    "Abr",
    "May",
    "Jun",
    "Jul",
    "Ago",
    "Sep",
    "Oct",
    "Nov",
    "Dic",
  ];

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    try {
      final facturasDB = await DatabaseService.obtenerFacturas();
      final gastosDB = await DatabaseService.obtenerGastos();

      final facturas = facturasDB.map((e) => Factura.fromMap(e)).toList();
      final gastos = gastosDB.map((e) => Gasto.fromMap(e)).toList();

      final ahora = DateTime.now();
      final lista = <_MesResumen>[];

      for (var i = 5; i >= 0; i--) {
        final fecha = DateTime(ahora.year, ahora.month - i, 1);
        final clave = "${fecha.year}-${fecha.month.toString().padLeft(2, '0')}";

        final ingresos = facturas
            .where((f) => f.fecha.startsWith(clave))
            .fold(0.0, (s, f) => s + f.total);

        final gastosMes = gastos
            .where((g) => g.fecha.startsWith(clave))
            .fold(0.0, (s, g) => s + g.monto);

        lista.add(
          _MesResumen(
            etiqueta: _nombresMes[fecha.month - 1],
            ingresos: ingresos,
            gastos: gastosMes,
          ),
        );
      }

      meses = lista;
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
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Ingresos vs Gastos",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Últimos 6 meses",
                      style: TextStyle(color: Color(0xff94A3B8), fontSize: 12),
                    ),
                  ],
                ),
                Row(
                  children: [
                    _leyenda("Ingresos", const Color(0xff2563EB)),
                    const SizedBox(width: 14),
                    _leyenda("Gastos", const Color(0xffEF4444)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (cargando)
              const SizedBox(
                height: 220,
                child: Center(child: CircularProgressIndicator()),
              )
            else
              SizedBox(height: 220, child: _grafica()),
          ],
        ),
      ),
    );
  }

  Widget _leyenda(String texto, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          texto,
          style: const TextStyle(fontSize: 11, color: Color(0xff64748B)),
        ),
      ],
    );
  }

  Widget _grafica() {
    final maxValor = meses
        .expand((m) => [m.ingresos, m.gastos])
        .fold(0.0, (a, b) => a > b ? a : b);

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxValor == 0 ? 10 : maxValor * 1.2,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (v) =>
              FlLine(color: const Color(0xffF1F5F9), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (spots) {
              return spots.map((spot) {
                final esIngreso = spot.barIndex == 0;
                return LineTooltipItem(
                  "\$${spot.y.toStringAsFixed(0)}",
                  TextStyle(
                    color: esIngreso
                        ? const Color(0xff2563EB)
                        : const Color(0xffEF4444),
                    fontWeight: FontWeight.bold,
                  ),
                );
              }).toList();
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (valor, meta) => Text(
                "\$${valor.toInt()}",
                style: const TextStyle(fontSize: 10, color: Color(0xff94A3B8)),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (valor, meta) {
                final indice = valor.toInt();
                if (indice < 0 || indice >= meses.length) {
                  return const SizedBox();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    meses[indice].etiqueta,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xff94A3B8),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < meses.length; i++)
                FlSpot(i.toDouble(), meses[i].ingresos),
            ],
            isCurved: true,
            color: const Color(0xff2563EB),
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xff2563EB).withValues(alpha: 0.12),
            ),
          ),
          LineChartBarData(
            spots: [
              for (var i = 0; i < meses.length; i++)
                FlSpot(i.toDouble(), meses[i].gastos),
            ],
            isCurved: true,
            color: const Color(0xffEF4444),
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: const Color(0xffEF4444).withValues(alpha: 0.08),
            ),
          ),
        ],
      ),
    );
  }
}

class _MesResumen {
  final String etiqueta;
  final double ingresos;
  final double gastos;

  _MesResumen({
    required this.etiqueta,
    required this.ingresos,
    required this.gastos,
  });
}
