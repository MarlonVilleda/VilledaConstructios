import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../utils/formato.dart';
import '../widgets/comunes.dart';
import 'inicio.dart';

class Reportes extends StatefulWidget {
  const Reportes({super.key});

  @override
  State<Reportes> createState() => _ReportesState();
}

class _ReportesState extends State<Reportes> {
  int _vista = 0;
  String? _sucursal;
  int _dias = 30;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final ahora = DateTime.now();
    final cots = e.cotizaciones
        .where((c) => e.visible(c.sucursalId, filtro: _sucursal) && ahora.difference(c.fecha).inDays < _dias)
        .toList();
    final vendidas = cots.where((c) => c.estado == EstadoCotizacion.vendida).toList();
    final totalCot = cots.fold(0.0, (s, c) => s + c.total);
    final totalVen = vendidas.fold(0.0, (s, c) => s + c.total);

    final kpis = [
      Kpi(titulo: 'Total cotizado', valor: dinero(totalCot), detalle: '${cots.length} cotizaciones'),
      Kpi(titulo: 'Total vendido', valor: dinero(totalVen), detalle: '${vendidas.length} ventas', color: Marca.amarillo),
      Kpi(titulo: 'Convertidas en venta', valor: '${cots.isEmpty ? 0 : (vendidas.length * 100 / cots.length).round()}%', color: Marca.navy),
      Kpi(titulo: 'Cotización promedio', valor: dinero(cots.isEmpty ? 0 : totalCot / cots.length)),
    ];

    Widget contenido;
    switch (_vista) {
      case 0:
        final porVendedor = <String, List<Cotizacion>>{};
        for (final c in cots) {
          porVendedor.putIfAbsent(c.usuarioId, () => []).add(c);
        }
        final filas = porVendedor.entries.toList()
          ..sort((a, b) => b.value.fold(0.0, (s, c) => s + c.total).compareTo(a.value.fold(0.0, (s, c) => s + c.total)));
        contenido = Tarjeta(
          titulo: 'Desempeño por vendedor',
          child: Tabla(
            columnas: const ['Vendedor', 'Sucursal', 'Cotizaciones', 'Cotizado', 'Vendidas', 'Vendido', 'Conversión'],
            flex: const [3, 2, 2, 2, 2, 2, 3],
            derecha: const {2, 3, 4, 5},
            filas: [
              for (final f in filas)
                () {
                  final u = e.usuarioPorId(f.key);
                  final v = f.value.where((c) => c.estado == EstadoCotizacion.vendida);
                  final pct = (v.length * 100 / f.value.length).round();
                  return [
                    Text(u?.nombreCompleto ?? f.value.first.atendidoPor, style: textoNegrita),
                    Text(e.sucursal(f.value.first.sucursalId).nombreCorto),
                    Text('${f.value.length}'),
                    Text(dinero(f.value.fold(0.0, (s, c) => s + c.total))),
                    Text('${v.length}'),
                    Text(dinero(v.fold(0.0, (s, c) => s + c.total)), style: textoNegrita),
                    Padding(
                      padding: EdgeInsets.zero,
                      child: Row(children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(value: pct / 100, minHeight: 8, backgroundColor: Marca.fondo, color: Marca.azul),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('$pct%', style: textoNegrita),
                      ]),
                    ),
                  ];
                }(),
            ],
          ),
        );
      case 1:
        final porProducto = <String, (double, double)>{};
        for (final c in vendidas) {
          for (final l in c.lineas) {
            final a = porProducto[l.productoId] ?? (0.0, 0.0);
            porProducto[l.productoId] = (a.$1 + l.cantidad, a.$2 + l.total);
          }
        }
        final filas = porProducto.entries.toList()..sort((a, b) => b.value.$2.compareTo(a.value.$2));
        contenido = Tarjeta(
          titulo: 'Productos más vendidos',
          child: Tabla(
            columnas: const ['Producto', 'Cantidad vendida', 'Monto vendido'],
            flex: const [6, 2, 2],
            derecha: const {1, 2},
            filas: [
              for (final f in filas)
                [
                  Text(e.producto(f.key)?.nombre ?? '', style: textoNegrita),
                  Text('${num2(f.value.$1)} ${e.producto(f.key)?.unidad.plural ?? ''}'),
                  Text(dinero(f.value.$2), style: textoNegrita),
                ]
            ],
          ),
        );
      default:
        final porSucursal = {for (final s in e.sucursales) s: cots.where((c) => c.sucursalId == s.id).toList()};
        contenido = Tarjeta(
          titulo: 'Comparativo por sucursal',
          child: Tabla(
            columnas: const ['Sucursal', 'Cotizaciones', 'Cotizado', 'Vendido', 'Conversión'],
            flex: const [3, 2, 2, 2, 2],
            derecha: const {1, 2, 3, 4},
            filas: [
              for (final f in porSucursal.entries)
                () {
                  final v = f.value.where((c) => c.estado == EstadoCotizacion.vendida);
                  return [
                    Text(f.key.nombre, style: textoNegrita),
                    Text('${f.value.length}'),
                    Text(dinero(f.value.fold(0.0, (s, c) => s + c.total))),
                    Text(dinero(v.fold(0.0, (s, c) => s + c.total)), style: textoNegrita),
                    Text('${f.value.isEmpty ? 0 : (v.length * 100 / f.value.length).round()}%'),
                  ];
                }(),
            ],
          ),
        );
    }

    // Ventas de los últimos 6 meses.
    final meses = List.generate(6, (i) => DateTime(ahora.year, ahora.month - 5 + i));
    final ventasMes = [
      for (final m in meses)
        e.cotizaciones
            .where((c) => e.visible(c.sucursalId, filtro: _sucursal) && c.estado == EstadoCotizacion.vendida && c.fecha.year == m.year && c.fecha.month == m.month)
            .fold(0.0, (s, c) => s + c.total)
    ];
    final maxMes = ventasMes.fold(1.0, max);

    final grafica = Tarjeta(
      titulo: 'Ventas por mes',
      child: SizedBox(
        height: 210,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 0; i < meses.length; i++)
            Expanded(
              child: Tooltip(
                message: dinero(ventasMes[i]),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text(ventasMes[i] == 0 ? '' : '\$${(ventasMes[i] / 1000).toStringAsFixed(1)}k', style: const TextStyle(fontSize: 11, color: Marca.gris)),
                  const SizedBox(height: 4),
                  Container(
                    width: 34,
                    height: max(2, 160 * ventasMes[i] / maxMes),
                    decoration: BoxDecoration(
                      color: i == meses.length - 1 ? Marca.amarillo : Marca.azul,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(mesesCortos[meses[i].month - 1], style: textoGris),
                ]),
              ),
            ),
        ]),
      ),
    );

    return LayoutBuilder(builder: (context, box) {
      final cols = box.maxWidth > 1100 ? 4 : 2;
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Filtros<int>(opciones: const {0: 'Ventas por vendedor', 1: 'Productos', 2: 'Sucursales'}, valor: _vista, onCambio: (v) => setState(() => _vista = v)),
            DropdownButton<int>(
              value: _dias,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(value: 7, child: Text('Últimos 7 días')),
                DropdownMenuItem(value: 30, child: Text('Últimos 30 días')),
                DropdownMenuItem(value: 90, child: Text('Últimos 3 meses')),
                DropdownMenuItem(value: 365, child: Text('Último año')),
              ],
              onChanged: (v) => setState(() => _dias = v!),
            ),
            if (e.veTodasLasSucursales)
              DropdownButton<String?>(
                value: _sucursal,
                underline: const SizedBox(),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Todas las sucursales')),
                  for (final s in e.sucursales) DropdownMenuItem(value: s.id, child: Text(s.nombre)),
                ],
                onChanged: (v) => setState(() => _sucursal = v),
              ),
            OutlinedButton.icon(
              onPressed: () => avisar(context, 'La exportación a Excel/PDF se activa en la siguiente etapa'),
              icon: const Icon(Icons.download, size: 18),
              label: const Text('Exportar'),
            ),
          ]),
          const SizedBox(height: 16),
          rejilla(cols, kpis),
          const SizedBox(height: 16),
          if (box.maxWidth > 1100)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: 3, child: contenido),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: grafica),
            ])
          else ...[
            contenido,
            const SizedBox(height: 16),
            grafica,
          ],
        ]),
      );
    });
  }
}
