import 'package:flutter/material.dart';

import 'reporte_clientes.dart';
import 'reporte_gastos.dart';
import 'reporte_ingresos.dart';
import 'reporte_iva.dart';
import 'reporte_nomina.dart';
import 'reporte_rentabilidad.dart';

import '../widgets/titulo_pagina.dart';

class ReportesPage extends StatelessWidget {
  const ReportesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Reportes"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Reportes",
              subtitulo: "Consulta, filtra y exporta la información del ERP",
            ),
            const SizedBox(height: 25),
            Wrap(
              spacing: 20,
              runSpacing: 20,
              children: [
                _tarjetaReporte(
                  context,
                  titulo: "Clientes",
                  descripcion: "Listado de clientes por tipo y búsqueda",
                  icono: Icons.people,
                  color: Colors.blue,
                  pagina: const ReporteClientesPage(),
                ),
                _tarjetaReporte(
                  context,
                  titulo: "IVA",
                  descripcion: "Resumen de IVA débito/crédito por período",
                  icono: Icons.receipt_long,
                  color: Colors.deepPurple,
                  pagina: const ReporteIvaPage(),
                ),
                _tarjetaReporte(
                  context,
                  titulo: "Gastos",
                  descripcion: "Gastos por proyecto y rango de fechas",
                  icono: Icons.attach_money,
                  color: Colors.red,
                  pagina: const ReporteGastosPage(),
                ),
                _tarjetaReporte(
                  context,
                  titulo: "Ingresos",
                  descripcion: "Facturas por estado y rango de fechas",
                  icono: Icons.trending_up,
                  color: Colors.green,
                  pagina: const ReporteIngresosPage(),
                ),
                _tarjetaReporte(
                  context,
                  titulo: "Rentabilidad",
                  descripcion: "Ingresos menos gastos, por proyecto",
                  icono: Icons.pie_chart,
                  color: Colors.purple,
                  pagina: const ReporteRentabilidadPage(),
                ),
                _tarjetaReporte(
                  context,
                  titulo: "Nómina",
                  descripcion: "Total pagado historicamente por empleado",
                  icono: Icons.payments,
                  color: Colors.teal,
                  pagina: const ReporteNominaPage(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tarjetaReporte(
    BuildContext context, {
    required String titulo,
    required String descripcion,
    required IconData icono,
    required Color color,
    required Widget pagina,
  }) {
    return SizedBox(
      width: 260,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => pagina));
          },
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(icono, color: color, size: 28),
                ),
                const SizedBox(height: 15),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  descripcion,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
