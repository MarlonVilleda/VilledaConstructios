import 'package:flutter/material.dart';

import '../database.dart';
import '../models/abono_factura.dart';
import '../models/alquiler.dart';
import '../models/cotizacion.dart';
import '../models/factura.dart';
import '../models/pago_alquiler.dart';
import '../models/producto.dart';
import '../utils/colores.dart';
import '../utils/responsive.dart';

class _Alerta {
  final IconData icono;
  final Color color;
  final String titulo;
  final String subtitulo;

  _Alerta({
    required this.icono,
    required this.color,
    required this.titulo,
    required this.subtitulo,
  });
}

/// Campana de notificaciones del sidebar: junta en un solo lugar las
/// alertas que hoy viven sueltas por la app (stock bajo, facturas con
/// saldo pendiente, cotizaciones sin respuesta hace varios días).
class CentroNotificaciones extends StatefulWidget {
  final Color colorIcono;

  const CentroNotificaciones({super.key, required this.colorIcono});

  @override
  State<CentroNotificaciones> createState() => _CentroNotificacionesState();
}

class _CentroNotificacionesState extends State<CentroNotificaciones> {
  bool cargando = true;
  List<_Alerta> alertas = [];

  @override
  void initState() {
    super.initState();
    cargarAlertas();
  }

  Future<void> cargarAlertas() async {
    setState(() {
      cargando = true;
    });

    final nuevasAlertas = <_Alerta>[];

    try {
      // Productos con stock bajo.
      final productosDB = await DatabaseService.obtenerProductos();
      final productos = productosDB.map((e) => Producto.fromMap(e)).toList();

      final stockBajo = productos
          .where((p) => p.stockMinimo > 0 && p.stock <= p.stockMinimo)
          .toList();

      for (final producto in stockBajo) {
        nuevasAlertas.add(
          _Alerta(
            icono: Icons.warning_amber_rounded,
            color: Colores.alerta,
            titulo: "Stock bajo: ${producto.nombre}",
            subtitulo:
                "Quedan ${producto.stock.toStringAsFixed(0)} "
                "(mínimo ${producto.stockMinimo.toStringAsFixed(0)})",
          ),
        );
      }

      // Facturas pendientes con saldo (cuentas por cobrar).
      final facturasDB = await DatabaseService.obtenerFacturas();
      final abonosDB = await DatabaseService.obtenerAbonos();

      final facturas = facturasDB.map((e) => Factura.fromMap(e)).toList();

      final abonadoPorFactura = <int, double>{};
      for (final e in abonosDB) {
        final abono = AbonoFactura.fromMap(e);
        abonadoPorFactura[abono.facturaId] =
            (abonadoPorFactura[abono.facturaId] ?? 0) + abono.monto;
      }

      final facturasConSaldo = facturas.where((f) {
        if (f.estado != "Pendiente") return false;
        final abonado = abonadoPorFactura[f.id] ?? 0.0;
        return (f.total - abonado) > 0;
      });

      for (final factura in facturasConSaldo) {
        final abonado = abonadoPorFactura[factura.id] ?? 0.0;
        final saldo = factura.total - abonado;

        nuevasAlertas.add(
          _Alerta(
            icono: Icons.request_quote,
            color: Colores.primario,
            titulo: "Factura ${factura.numero} con saldo",
            subtitulo: "Pendiente de cobro: \$${saldo.toStringAsFixed(2)}",
          ),
        );
      }

      // Cotizaciones pendientes hace más de 5 días sin respuesta.
      final cotizacionesDB = await DatabaseService.obtenerCotizaciones();
      final cotizaciones = cotizacionesDB
          .map((e) => Cotizacion.fromMap(e))
          .toList();

      final limite = DateTime.now().subtract(const Duration(days: 5));

      for (final cotizacion in cotizaciones) {
        if (cotizacion.estado != "Pendiente") continue;

        final fecha = DateTime.tryParse(cotizacion.fecha);
        if (fecha == null || !fecha.isBefore(limite)) continue;

        final dias = DateTime.now().difference(fecha).inDays;

        nuevasAlertas.add(
          _Alerta(
            icono: Icons.hourglass_bottom,
            color: Colores.violeta,
            titulo: "Cotización ${cotizacion.numero} sin respuesta",
            subtitulo: "Lleva $dias día(s) como Pendiente",
          ),
        );
      }
    } catch (e) {
      debugPrint(e.toString());
    }

    try {
      // Alquileres cuyo día de pago del mes ya pasó (y no se ha
      // registrado el pago de este mes) o está por llegar en los
      // próximos 5 días.
      final alquileresDB = await DatabaseService.obtenerAlquileres();
      final pagosDB = await DatabaseService.obtenerPagosAlquiler();

      final alquileres = alquileresDB
          .map((e) => Alquiler.fromMap(e))
          .where((a) => a.activo && a.diaPago != null)
          .toList();

      final pagos = pagosDB.map((e) => PagoAlquiler.fromMap(e)).toList();

      final ahora = DateTime.now();

      for (final alquiler in alquileres) {
        final pagadoEsteMes = pagos.any((pago) {
          if (pago.alquilerId != alquiler.id) return false;
          final fecha = DateTime.tryParse(pago.fecha);
          return fecha != null &&
              fecha.year == ahora.year &&
              fecha.month == ahora.month;
        });

        if (pagadoEsteMes) continue;

        final fechaVencimiento = DateTime(
          ahora.year,
          ahora.month,
          alquiler.diaPago!,
        );
        final diasParaVencer = fechaVencimiento.difference(ahora).inDays;

        if (diasParaVencer > 5) continue;

        final vencido = diasParaVencer < 0;

        nuevasAlertas.add(
          _Alerta(
            icono: Icons.event_repeat,
            color: vencido ? Colores.peligro : Colores.alerta,
            titulo: "Alquiler: ${alquiler.descripcion}",
            subtitulo: vencido
                ? "Venció el día ${alquiler.diaPago} de este mes"
                : diasParaVencer == 0
                ? "Vence hoy (día ${alquiler.diaPago})"
                : "Vence en $diasParaVencer día(s) (día ${alquiler.diaPago})",
          ),
        );
      }
    } catch (e) {
      debugPrint(e.toString());
    }

    if (mounted) {
      setState(() {
        alertas = nuevasAlertas;
        cargando = false;
      });
    }
  }

  Future<void> abrirPanel() async {
    await cargarAlertas();

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.notifications, color: Colores.primario),
            const SizedBox(width: 10),
            const Expanded(child: Text("Notificaciones")),
            IconButton(
              tooltip: "Actualizar",
              icon: const Icon(Icons.refresh),
              onPressed: () async {
                await cargarAlertas();
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                  abrirPanel();
                }
              },
            ),
          ],
        ),
        content: SizedBox(
          width: anchoTarjeta(context, 420),
          child: cargando
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(child: CircularProgressIndicator()),
                )
              : alertas.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: Text(
                      "No hay nada pendiente por ahora.",
                      style: TextStyle(color: dialogContext.colorTextoSecundario),
                    ),
                  ),
                )
              : SizedBox(
                  height: 400,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: alertas.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final alerta = alertas[index];

                      return ListTile(
                        leading: Icon(alerta.icono, color: alerta.color),
                        title: Text(
                          alerta.titulo,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          alerta.subtitulo,
                          style: const TextStyle(fontSize: 12),
                        ),
                      );
                    },
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Cerrar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: "Notificaciones",
          onPressed: abrirPanel,
          icon: Icon(
            Icons.notifications_outlined,
            size: 18,
            color: widget.colorIcono,
          ),
        ),
        if (!cargando && alertas.isNotEmpty)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: Colores.peligro,
                borderRadius: BorderRadius.circular(8),
              ),
              constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
              child: Text(
                alertas.length > 9 ? "9+" : "${alertas.length}",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
