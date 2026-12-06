import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../utils/formato.dart';
import '../widgets/comunes.dart';
import 'cotizaciones.dart';
import 'shell.dart';

class Inicio extends StatelessWidget {
  const Inicio({super.key});

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final u = e.usuario!;
    final ahora = DateTime.now();
    bool mismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

    // El vendedor ve sus propias cotizaciones; admin/ingeniero ven todo.
    final cots = e.cotizaciones
        .where((c) => e.visible(c.sucursalId) && (u.rol != Rol.vendedor || c.usuarioId == u.id))
        .toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));

    final hoy = cots.where((c) => mismoDia(c.fecha, ahora));
    final ayer = cots.where((c) => mismoDia(c.fecha, ahora.subtract(const Duration(days: 1))));
    final cotizadoHoy = hoy.fold(0.0, (s, c) => s + c.total);
    final cotizadoAyer = ayer.fold(0.0, (s, c) => s + c.total);

    final delMes = cots.where((c) => c.fecha.month == ahora.month && c.fecha.year == ahora.year).toList();
    final mesBase = delMes.isEmpty ? cots.where((c) => ahora.difference(c.fecha).inDays < 30).toList() : delMes;
    final cerradas = mesBase.where((c) => c.estado == EstadoCotizacion.vendida || c.estado == EstadoCotizacion.noCompro).length;
    final vendidas = mesBase.where((c) => c.estado == EstadoCotizacion.vendida).length;
    final conversion = cerradas == 0 ? 0 : (vendidas * 100 / max(mesBase.length, 1)).round();

    final sinRespuesta = cots.where((c) => c.estado == EstadoCotizacion.pendiente || c.estado == EstadoCotizacion.seguimiento).length;

    final entregasHoy = e.entregas.where((x) => e.visible(x.sucursalId) && mismoDia(x.fecha, ahora)).toList()
      ..sort((a, b) => a.fecha.compareTo(b.fecha));
    final entregadas = entregasHoy.where((x) => x.estado == EstadoEntrega.entregado).length;

    // Lo más cotizado del mes (por m² o unidades).
    final conteo = <String, double>{};
    for (final c in cots.where((c) => ahora.difference(c.fecha).inDays < 31)) {
      for (final l in c.lineas) {
        if (l.unidad == Unidad.m2) conteo[l.productoId] = (conteo[l.productoId] ?? 0) + l.cantidad;
      }
    }
    final top = conteo.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final topMax = top.isEmpty ? 1.0 : top.first.value;

    // Cotizado vs vendido últimos 6 días.
    final dias = List.generate(6, (i) => DateTime(ahora.year, ahora.month, ahora.day).subtract(Duration(days: 5 - i)));
    final serie = [
      for (final d in dias)
        (
          d,
          cots.where((c) => mismoDia(c.fecha, d)).fold(0.0, (s, c) => s + c.total),
          cots.where((c) => mismoDia(c.fecha, d) && c.estado == EstadoCotizacion.vendida).fold(0.0, (s, c) => s + c.total),
        )
    ];
    final serieMax = serie.fold(1.0, (m, x) => max(m, x.$2));

    final variacion = cotizadoAyer == 0 ? null : ((cotizadoHoy - cotizadoAyer) * 100 / cotizadoAyer).round();
    final saludo = ahora.hour < 12 ? 'Buenos días' : ahora.hour < 19 ? 'Buenas tardes' : 'Buenas noches';

    return LayoutBuilder(builder: (context, box) {
      final ancho = box.maxWidth;
      final cols = ancho > 1100 ? 4 : ancho > 650 ? 2 : 1;

      final kpis = [
        Kpi(
          titulo: 'Cotizado hoy',
          valor: dinero(cotizadoHoy),
          detalle: variacion == null || variacion.abs() > 300
              ? '${hoy.length} cotizaciones · ayer ${dinero(cotizadoAyer)}'
              : '${variacion >= 0 ? '▲' : '▼'} ${variacion.abs()}% vs. ayer',
          detalleMalo: (variacion ?? 0) < 0,
        ),
        Kpi(
          titulo: 'Cotizaciones convertidas en venta (mes)',
          valor: '$conversion%',
          detalle: '$vendidas vendidas de ${mesBase.length}',
          color: Marca.amarillo,
        ),
        Kpi(
          titulo: 'Cotizaciones sin respuesta',
          valor: '$sinRespuesta',
          detalle: 'Dar seguimiento',
          detalleMalo: true,
          color: Marca.navy,
        ),
        Kpi(
          titulo: 'Entregas de hoy',
          valor: '${entregasHoy.length}',
          detalle: '$entregadas entregadas · ${entregasHoy.length - entregadas} pendientes',
        ),
      ];

      final ultimas = Tarjeta(
        titulo: 'Últimas cotizaciones',
        accion: TextButton(onPressed: () => Navegacion.of(context).ir(Seccion.cotizaciones), child: const Text('Ver todas →')),
        child: Tabla(
          columnas: const ['No.', 'Cliente', 'Fecha', 'Total', 'Estado'],
          flex: const [3, 4, 2, 3, 3],
          derecha: const {3},
          filas: [
            for (final c in cots.take(6))
              [
                Text(c.numero, style: textoCodigo),
                Text(c.clienteNombre, overflow: TextOverflow.ellipsis),
                Text(fechaRelativa(c.fecha), style: textoGris),
                Text(dinero(c.total), style: textoNegrita),
                Padding(padding: EdgeInsets.zero, child: Chip2.estado(c.estado)),
              ]
          ],
          onTap: (i) => mostrarDetalleCotizacion(context, cots[i]),
        ),
      );

      final masCotizado = Tarjeta(
        titulo: 'Lo más cotizado del mes',
        child: Column(children: [
          if (top.isEmpty) const Text('Sin datos todavía', style: textoGris),
          for (var i = 0; i < min(5, top.length); i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Expanded(child: Text(e.producto(top[i].key)?.nombre ?? '', style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)),
                  Text('${num2(top[i].value)} m²', style: textoNegrita),
                ]),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: top[i].value / topMax,
                    minHeight: 8,
                    backgroundColor: Marca.fondo,
                    color: i == 0 ? Marca.amarillo : Marca.azul,
                  ),
                ),
              ]),
            ),
        ]),
      );

      final grafica = Tarjeta(
        titulo: 'Cotizado vs. vendido (últimos días)',
        accion: const Row(mainAxisSize: MainAxisSize.min, children: [
          _Leyenda(Marca.azulClaro, 'Cotizado'),
          SizedBox(width: 10),
          _Leyenda(Marca.azul, 'Vendido'),
        ]),
        child: SizedBox(
          height: 190,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final s in serie)
              Expanded(
                child: Tooltip(
                  message: 'Cotizado ${dinero(s.$2)}\nVendido ${dinero(s.$3)}',
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      _Barra(150 * s.$2 / serieMax, Marca.azulClaro),
                      const SizedBox(width: 4),
                      _Barra(150 * s.$3 / serieMax, Marca.azul),
                    ]),
                    const SizedBox(height: 6),
                    Text(['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'][s.$1.weekday - 1], style: textoGris),
                  ]),
                ),
              ),
          ]),
        ),
      );

      final entregas = Tarjeta(
        titulo: 'Entregas de hoy',
        accion: e.seccionesPermitidas.contains(Seccion.entregas)
            ? TextButton(onPressed: () => Navegacion.of(context).ir(Seccion.entregas), child: const Text('Ver entregas →'))
            : null,
        child: Column(children: [
          if (entregasHoy.isEmpty) const Text('No hay entregas programadas hoy', style: textoGris),
          for (final x in entregasHoy.take(5))
            Container(
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Marca.linea))),
              child: Row(children: [
                SizedBox(width: 50, child: Text(hora(x.fecha), style: textoNegrita)),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(x.clienteNombre, overflow: TextOverflow.ellipsis),
                    Text(x.direccion, style: textoGris, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                Chip2.entrega(x.estado),
              ]),
            ),
        ]),
      );

      return SingleChildScrollView(
        padding: EdgeInsets.all(ancho < 650 ? 14 : 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('¡$saludo, ${u.nombre}!', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          Text('${fechaLarga(ahora)} · ${e.veTodasLasSucursales ? 'Todas las sucursales' : e.miSucursal.nombre}', style: textoGris),
          const SizedBox(height: 16),
          _Rejilla(columnas: cols, hijos: kpis),
          const SizedBox(height: 16),
          if (ancho > 1000) ...[
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(flex: 16, child: ultimas),
                const SizedBox(width: 16),
                Expanded(flex: 10, child: masCotizado),
              ]),
            ),
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Expanded(flex: 16, child: grafica),
                const SizedBox(width: 16),
                Expanded(flex: 10, child: entregas),
              ]),
            ),
          ] else ...[
            ultimas,
            const SizedBox(height: 16),
            masCotizado,
            const SizedBox(height: 16),
            grafica,
            const SizedBox(height: 16),
            entregas,
          ],
        ]),
      );
    });
  }
}

class _Rejilla extends StatelessWidget {
  const _Rejilla({required this.columnas, required this.hijos});
  final int columnas;
  final List<Widget> hijos;

  @override
  Widget build(BuildContext context) {
    final filas = <Widget>[];
    for (var i = 0; i < hijos.length; i += columnas) {
      final grupo = hijos.sublist(i, min(i + columnas, hijos.length));
      filas.add(IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var j = 0; j < columnas; j++) ...[
            if (j > 0) const SizedBox(width: 16),
            Expanded(child: j < grupo.length ? grupo[j] : const SizedBox()),
          ],
        ]),
      ));
      if (i + columnas < hijos.length) filas.add(const SizedBox(height: 16));
    }
    return Column(children: filas);
  }
}

class _Barra extends StatelessWidget {
  const _Barra(this.alto, this.color);
  final double alto;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 18,
        height: max(alto, 2),
        decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
      );
}

class _Leyenda extends StatelessWidget {
  const _Leyenda(this.color, this.texto);
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, color: color),
        const SizedBox(width: 4),
        Text(texto, style: textoGris),
      ]);
}

/// Rejilla reutilizable para otras pantallas.
Widget rejilla(int columnas, List<Widget> hijos) => _Rejilla(columnas: columnas, hijos: hijos);
