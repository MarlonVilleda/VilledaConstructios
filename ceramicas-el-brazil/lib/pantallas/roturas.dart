import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../utils/formato.dart';
import '../widgets/comunes.dart';

class Roturas extends StatefulWidget {
  const Roturas({super.key});

  @override
  State<Roturas> createState() => _RoturasState();
}

class _RoturasState extends State<Roturas> {
  Producto? _producto;
  Lote? _lote;
  final _cantidad = TextEditingController();
  bool _porCaja = false;
  String _lugar = 'Bodega';
  final _motivo = TextEditingController();

  Future<void> _registrar() async {
    final e = context.read<AppEstado>();
    final p = _producto;
    final n = double.tryParse(_cantidad.text) ?? 0;
    if (p == null || n <= 0) {
      avisar(context, 'Elige el producto y la cantidad', error: true);
      return;
    }
    // Para productos por caja: si se registran piezas, se descuenta la fracción de caja.
    final descontar = p.porCaja && !_porCaja ? 0.0 : n;
    final valor = p.porCaja ? (_porCaja ? n * p.m2PorCaja! * p.precio : 0.0) : n * p.precio;
    await e.registrarRotura(
      Rotura(
        id: e.nuevoId(),
        fecha: DateTime.now(),
        productoId: p.id,
        productoNombre: p.nombre,
        lote: _lote?.codigo ?? '',
        cantidad: n,
        unidadTexto: p.porCaja ? (_porCaja ? 'cajas' : 'piezas') : p.unidad.plural,
        lugar: _lugar,
        motivo: _motivo.text.trim(),
        registro: e.usuario!.nombreCompleto,
        valor: valor,
        sucursalId: e.usuario!.sucursalId,
      ),
      _lote,
      descontar,
    );
    if (!mounted) return;
    setState(() {
      _cantidad.clear();
      _motivo.clear();
    });
    avisar(context, 'Rotura registrada${descontar > 0 ? ' y descontada del inventario' : ''}');
  }

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final lista = e.roturas.where((r) => e.visible(r.sucursalId)).toList()..sort((a, b) => b.fecha.compareTo(a.fecha));
    final ahora = DateTime.now();
    final delMes = lista.where((r) => r.fecha.month == ahora.month && r.fecha.year == ahora.year).toList();
    final porLugar = <String, int>{};
    for (final r in delMes) {
      porLugar[r.lugar] = (porLugar[r.lugar] ?? 0) + 1;
    }
    final masComun = porLugar.entries.isEmpty ? '—' : (porLugar.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
    final lotes = _producto == null ? <Lote>[] : e.lotesDe(_producto!.id, sucursalId: e.usuario!.sucursalId);

    final formulario = Tarjeta(
      titulo: 'Registrar rotura',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        DropdownButtonFormField<Producto>(
          value: _producto,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Producto'),
          items: [for (final p in e.productos) DropdownMenuItem(value: p, child: Text(p.nombre, overflow: TextOverflow.ellipsis))],
          onChanged: (v) => setState(() {
            _producto = v;
            _lote = null;
            _porCaja = false;
          }),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<Lote>(
          value: _lote,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Lote'),
          items: [
            for (final l in lotes)
              DropdownMenuItem(value: l, child: Text('${l.codigo}${l.tono.isEmpty ? '' : ' · Tono ${l.tono}'} · ${numeroEntero(l.existencia)} disp.')),
          ],
          onChanged: (v) => setState(() => _lote = v),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _cantidad,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: const InputDecoration(labelText: 'Cantidad'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _producto?.porCaja == true
                ? DropdownButtonFormField<bool>(
                    value: _porCaja,
                    decoration: const InputDecoration(labelText: 'Unidad'),
                    items: const [DropdownMenuItem(value: false, child: Text('Piezas')), DropdownMenuItem(value: true, child: Text('Cajas'))],
                    onChanged: (v) => setState(() => _porCaja = v!),
                  )
                : InputDecorator(decoration: const InputDecoration(labelText: 'Unidad'), child: Text(_producto?.unidad.plural ?? '—')),
          ),
        ]),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _lugar,
          decoration: const InputDecoration(labelText: 'Dónde ocurrió'),
          items: [for (final l in ['Bodega', 'Transporte', 'Sala de ventas', 'Descarga de proveedor']) DropdownMenuItem(value: l, child: Text(l))],
          onChanged: (v) => setState(() => _lugar = v!),
        ),
        const SizedBox(height: 10),
        TextField(controller: _motivo, maxLines: 2, decoration: const InputDecoration(labelText: 'Motivo')),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => avisar(context, 'La foto se toma desde la app del celular'),
          icon: const Icon(Icons.photo_camera_outlined, size: 18),
          label: const Text('Agregar foto'),
        ),
        const SizedBox(height: 10),
        ElevatedButton(onPressed: _registrar, child: const Text('Registrar y descontar del inventario')),
      ]),
    );

    final resumen = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Kpi(titulo: 'Roturas este mes', valor: '${delMes.length}')),
        const SizedBox(width: 16),
        Expanded(child: Kpi(titulo: 'Valor perdido (mes)', valor: dinero(delMes.fold(0.0, (s, r) => s + r.valor)), color: Marca.amarillo)),
        const SizedBox(width: 16),
        Expanded(child: Kpi(titulo: 'Dónde más ocurre', valor: masComun, color: Marca.navy)),
      ]),
      const SizedBox(height: 16),
      Tarjeta(
        titulo: 'Últimas roturas',
        child: Tabla(
          columnas: const ['Fecha', 'Producto', 'Lote', 'Cantidad', 'Dónde', 'Motivo', 'Registró'],
          flex: const [2, 5, 2, 2, 2, 3, 3],
          derecha: const {3},
          filas: [
            for (final r in lista)
              [
                Text(fecha(r.fecha), style: textoGris),
                Text(r.productoNombre, style: textoNegrita, overflow: TextOverflow.ellipsis),
                Text(r.lote.isEmpty ? '—' : r.lote, style: textoCodigo),
                Text('${numeroEntero(r.cantidad)} ${r.unidadTexto}'),
                Padding(padding: EdgeInsets.zero, child: Chip2(r.lugar, fondo: Marca.ambarClaro, color: Marca.ambar)),
                Text(r.motivo, overflow: TextOverflow.ellipsis),
                Text(r.registro, style: textoGris, overflow: TextOverflow.ellipsis),
              ]
          ],
        ),
      ),
    ]);

    return LayoutBuilder(builder: (context, box) {
      final angosto = box.maxWidth < 1000;
      return SingleChildScrollView(
        padding: EdgeInsets.all(angosto ? 14 : 24),
        child: angosto
            ? Column(children: [formulario, const SizedBox(height: 16), resumen])
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 360, child: formulario),
                const SizedBox(width: 16),
                Expanded(child: resumen),
              ]),
      );
    });
  }
}
