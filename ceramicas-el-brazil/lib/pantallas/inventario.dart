import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../utils/formato.dart';
import '../widgets/comunes.dart';
import 'inicio.dart';

class Inventario extends StatefulWidget {
  const Inventario({super.key});

  @override
  State<Inventario> createState() => _InventarioState();
}

class _InventarioState extends State<Inventario> {
  int _vista = 0; // 0 por lote, 1 por producto, 2 existencias bajas
  String? _sucursal;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final sucFiltro = e.veTodasLasSucursales ? _sucursal : e.usuario!.sucursalId;
    final lotes = e.lotes
        .where((l) => e.visible(l.sucursalId, filtro: _sucursal))
        .where((l) {
          if (_q.isEmpty) return true;
          final p = e.producto(l.productoId);
          return l.codigo.toLowerCase().contains(_q) || (p?.nombre.toLowerCase().contains(_q) ?? false);
        })
        .toList()
      ..sort((a, b) => (e.producto(a.productoId)?.nombre ?? '').compareTo(e.producto(b.productoId)?.nombre ?? ''));
    final bajos = e.productos.where((p) => e.existenciaBaja(p.id, sucursalId: sucFiltro)).toList();

    String unidadDe(Producto? p) => p == null ? '' : (p.porCaja ? 'cajas' : p.unidad.plural);

    final kpis = [
      Kpi(titulo: 'Productos activos', valor: '${e.productos.where((p) => p.activo).length}'),
      Kpi(titulo: 'Lotes en bodega', valor: '${lotes.where((l) => l.existencia > 0).length}', color: Marca.amarillo),
      Kpi(titulo: 'Existencias bajas', valor: '${bajos.length}', detalle: 'Revisar pedido a proveedor', detalleMalo: true, color: Marca.navy),
      Kpi(
          titulo: 'm² disponibles',
          valor: num2(lotes.fold(0.0, (s, l) {
            final p = e.producto(l.productoId);
            return s + (p?.porCaja == true ? l.existencia * p!.m2PorCaja! : 0);
          }))),
    ];

    Widget tabla;
    if (_vista == 0) {
      tabla = Tabla(
        columnas: const ['Producto', 'Sucursal', 'Lote', 'Tono', 'Calibre', 'Existencia', 'Ubicación', ''],
        flex: const [6, 2, 2, 1, 1, 2, 2, 1],
        derecha: const {5},
        filas: [
          for (final l in lotes)
            [
              Text(e.producto(l.productoId)?.nombre ?? '', style: textoNegrita, overflow: TextOverflow.ellipsis),
              Text(e.sucursal(l.sucursalId).nombreCorto),
              Text(l.codigo, style: textoCodigo),
              Text(l.tono.isEmpty ? '—' : l.tono),
              Text(l.calibre.isEmpty ? '—' : l.calibre),
              Text('${numeroEntero(l.existencia)} ${unidadDe(e.producto(l.productoId))}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: l.existencia < e.empresa.minimoCajas ? Marca.rojo : Marca.navy)),
              Padding(padding: EdgeInsets.zero, child: Text(l.ubicacion, style: textoGris)),
              IconButton(tooltip: 'Ajustar existencia', icon: const Icon(Icons.tune, size: 18), onPressed: () => _ajustar(context, l)),
            ]
        ],
      );
    } else {
      final prods = _vista == 1 ? e.productos : bajos;
      tabla = Tabla(
        columnas: const ['Producto', 'Categoría', 'Lotes', 'Existencia total', 'm²'],
        flex: const [6, 2, 1, 2, 2],
        derecha: const {3, 4},
        vacio: 'No hay productos con existencias bajas',
        filas: [
          for (final p in prods)
            [
              Row(children: [Muestra(p.colorMuestra, size: 30), const SizedBox(width: 10), Expanded(child: Text(p.nombre, style: textoNegrita))]),
              Text(p.categoria),
              Text('${e.lotesDe(p.id, sucursalId: sucFiltro).length}'),
              Text('${numeroEntero(e.existencia(p.id, sucursalId: sucFiltro))} ${unidadDe(p)}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: e.existenciaBaja(p.id, sucursalId: sucFiltro) ? Marca.rojo : Marca.navy)),
              Text(p.porCaja ? num2(e.existencia(p.id, sucursalId: sucFiltro) * p.m2PorCaja!) : '—'),
            ]
        ],
      );
    }

    return LayoutBuilder(builder: (context, box) {
      final cols = box.maxWidth > 1100 ? 4 : 2;
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          rejilla(cols, kpis),
          const SizedBox(height: 16),
          Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Filtros<int>(
              opciones: {0: 'Por lote', 1: 'Por producto', 2: 'Existencias bajas  ${bajos.length}'},
              valor: _vista,
              onCambio: (v) => setState(() => _vista = v),
            ),
            SizedBox(
              width: 220,
              child: TextField(
                decoration: const InputDecoration(hintText: 'Buscar producto o lote', prefixIcon: Icon(Icons.search, size: 18)),
                onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
              ),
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
            OutlinedButton.icon(onPressed: () => _entrada(context), icon: const Icon(Icons.download, size: 18), label: const Text('Entrada de mercadería')),
          ]),
          const SizedBox(height: 14),
          Tarjeta(child: tabla),
        ]),
      );
    });
  }

  Future<void> _ajustar(BuildContext context, Lote l) async {
    final e = context.read<AppEstado>();
    final p = e.producto(l.productoId);
    final ctrl = TextEditingController(text: numeroEntero(l.existencia));
    final valor = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajustar existencia'),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${p?.nombre ?? ''} · Lote ${l.codigo}', style: textoNegrita),
            Text('Actual: ${numeroEntero(l.existencia)}', style: textoGris),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: const InputDecoration(labelText: 'Existencia contada'),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, double.tryParse(ctrl.text)), child: const Text('Guardar')),
        ],
      ),
    );
    if (valor != null) await e.ajustarLote(l, valor);
  }

  Future<void> _entrada(BuildContext context) async {
    final e = context.read<AppEstado>();
    Producto? prod = e.productos.first;
    var suc = e.usuario!.sucursalId;
    final lote = TextEditingController();
    final tono = TextEditingController();
    final cal = TextEditingController();
    final cant = TextEditingController();
    final ubic = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Entrada de mercadería'),
          content: SizedBox(
            width: 460,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<Producto>(
                value: prod,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Producto'),
                items: [for (final p in e.productos) DropdownMenuItem(value: p, child: Text(p.nombre, overflow: TextOverflow.ellipsis))],
                onChanged: (v) => set(() => prod = v),
              ),
              const SizedBox(height: 10),
              if (e.veTodasLasSucursales) ...[
                DropdownButtonFormField<String>(
                  value: suc,
                  decoration: const InputDecoration(labelText: 'Sucursal'),
                  items: [for (final s in e.sucursales) DropdownMenuItem(value: s.id, child: Text(s.nombre))],
                  onChanged: (v) => set(() => suc = v!),
                ),
                const SizedBox(height: 10),
              ],
              Row(children: [
                Expanded(child: TextField(controller: lote, decoration: const InputDecoration(labelText: 'Lote'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: tono, decoration: const InputDecoration(labelText: 'Tono'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: cal, decoration: const InputDecoration(labelText: 'Calibre'))),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: cant,
                    decoration: InputDecoration(labelText: 'Cantidad (${prod?.porCaja == true ? 'cajas' : prod?.unidad.plural ?? ''})'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: ubic, decoration: const InputDecoration(labelText: 'Ubicación'))),
              ]),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                final n = double.tryParse(cant.text) ?? 0;
                if (prod == null || n <= 0) return;
                final existente = e.lotes
                    .where((l) => l.productoId == prod!.id && l.sucursalId == suc && l.codigo == lote.text.trim())
                    .firstOrNull;
                if (existente != null) {
                  await e.ajustarLote(existente, existente.existencia + n);
                } else {
                  await e.agregarLote(Lote(
                    id: e.nuevoId(),
                    productoId: prod!.id,
                    sucursalId: suc,
                    codigo: lote.text.trim(),
                    tono: tono.text.trim(),
                    calibre: cal.text.trim(),
                    existencia: n,
                    ubicacion: ubic.text.trim(),
                  ));
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Registrar entrada'),
            ),
          ],
        ),
      ),
    );
  }
}
