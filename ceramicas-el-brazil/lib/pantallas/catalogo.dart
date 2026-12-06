import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../utils/formato.dart';
import '../widgets/comunes.dart';

class Catalogo extends StatefulWidget {
  const Catalogo({super.key});

  @override
  State<Catalogo> createState() => _CatalogoState();
}

class _CatalogoState extends State<Catalogo> {
  String _cat = 'Todos';
  String _q = '';
  bool _cuadricula = false;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final suc = e.veTodasLasSucursales ? null : e.usuario!.sucursalId;
    final cats = ['Todos', ...{for (final p in e.productos) p.categoria}];
    final lista = e.productos
        .where((p) => _cat == 'Todos' || p.categoria == _cat)
        .where((p) => _q.isEmpty || p.nombre.toLowerCase().contains(_q) || p.codigo.contains(_q))
        .toList();

    Widget existencias(Producto p) {
      final ex = e.existencia(p.id, sucursalId: suc);
      final txt = '${numeroEntero(ex)} ${p.porCaja ? 'cj' : p.unidad.plural}';
      if (ex <= 0) return Chip2('Agotado', fondo: Marca.rojoClaro, color: Marca.rojo);
      if (ex < e.empresa.minimoCajas) return Chip2(txt, fondo: Marca.ambarClaro, color: Marca.ambar);
      return Chip2(txt, fondo: Marca.verdeClaro, color: Marca.verde);
    }

    Widget precio(Producto p) => e.puedeEditarPrecios
        ? OutlinedButton.icon(
            onPressed: () => _editarPrecio(context, p),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), minimumSize: Size.zero),
            icon: const Icon(Icons.edit_outlined, size: 14),
            label: Text('${dinero(p.precio)} /${p.unidad.nombre}', style: const TextStyle(fontSize: 12.5)),
          )
        : Text('${dinero(p.precio)} /${p.unidad.nombre}', style: const TextStyle(fontWeight: FontWeight.w700, color: Marca.azul));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Filtros<String>(opciones: {for (final c in cats) c: c}, valor: _cat, onCambio: (v) => setState(() => _cat = v)),
          SizedBox(
            width: 240,
            child: TextField(
              decoration: const InputDecoration(hintText: 'Buscar nombre o código', prefixIcon: Icon(Icons.search, size: 18)),
              onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            ),
          ),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, icon: Icon(Icons.view_list, size: 18), label: Text('Lista')),
              ButtonSegment(value: true, icon: Icon(Icons.grid_view, size: 18), label: Text('Cuadrícula')),
            ],
            selected: {_cuadricula},
            onSelectionChanged: (s) => setState(() => _cuadricula = s.first),
          ),
          if (e.puedeEditarPrecios)
            ElevatedButton.icon(
              onPressed: () => _editarProducto(context),
              style: ElevatedButton.styleFrom(backgroundColor: Marca.amarillo, foregroundColor: Marca.navy),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nuevo producto'),
            ),
        ]),
        const SizedBox(height: 14),
        if (_cuadricula)
          Wrap(spacing: 14, runSpacing: 14, children: [
            for (final p in lista)
              SizedBox(
                width: 210,
                child: Tarjeta(
                  padding: EdgeInsets.zero,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    SizedBox(height: 120, child: Muestra(p.colorMuestra, size: double.infinity)),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.nombre, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
                        Text('Código ${p.codigo}', style: textoGris),
                        const SizedBox(height: 6),
                        precio(p),
                        const SizedBox(height: 6),
                        existencias(p),
                      ]),
                    ),
                  ]),
                ),
              ),
          ])
        else
          Tarjeta(
            child: Tabla(
              columnas: const ['Producto', 'Categoría', 'Presentación', 'Precio (IVA incl.)', 'Existencias'],
              flex: const [6, 2, 2, 3, 2],
              derecha: const {3},
              filas: [
                for (final p in lista)
                  [
                    Row(children: [
                      Muestra(p.colorMuestra),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.nombre, style: textoNegrita, overflow: TextOverflow.ellipsis),
                          Text('Código ${p.codigo}', style: textoGris),
                        ]),
                      ),
                    ]),
                    Text(p.categoria),
                    Text(p.porCaja ? 'Caja ${num2(p.m2PorCaja!)} m²' : p.unidad.nombre),
                    precio(p),
                    Padding(padding: EdgeInsets.zero, child: existencias(p)),
                  ]
              ],
              onTap: e.puedeEditarPrecios ? (i) => _editarProducto(context, producto: lista[i]) : null,
            ),
          ),
      ]),
    );
  }

  Future<void> _editarPrecio(BuildContext context, Producto p) async {
    final e = context.read<AppEstado>();
    final ctrl = TextEditingController(text: p.precio.toStringAsFixed(2));
    final nuevo = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cambiar precio'),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.nombre, style: textoNegrita),
            Text('Precio actual: ${dinero(p.precio)} /${p.unidad.nombre}', style: textoGris),
            const SizedBox(height: 14),
            TextField(
              controller: ctrl,
              autofocus: true,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              decoration: InputDecoration(labelText: 'Nuevo precio con IVA', prefixText: '\$ ', suffixText: '/${p.unidad.nombre}'),
            ),
            const SizedBox(height: 8),
            const Text('El cambio aplica a las cotizaciones nuevas. Las ya hechas conservan su precio.', style: textoGris),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, double.tryParse(ctrl.text)), child: const Text('Guardar')),
        ],
      ),
    );
    if (nuevo != null && nuevo > 0) {
      p.precio = nuevo;
      await e.guardarProducto(p);
      if (context.mounted) avisar(context, 'Precio actualizado: ${p.nombre} ${dinero(nuevo)}');
    }
  }

  Future<void> _editarProducto(BuildContext context, {Producto? producto}) async {
    final e = context.read<AppEstado>();
    final codigo = TextEditingController(text: producto?.codigo);
    final nombre = TextEditingController(text: producto?.nombre);
    final cat = TextEditingController(text: producto?.categoria ?? 'Porcelanato');
    final m2 = TextEditingController(text: producto?.m2PorCaja?.toString() ?? '');
    final precio = TextEditingController(text: producto?.precio.toStringAsFixed(2) ?? '');
    var unidad = producto?.unidad ?? Unidad.m2;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(producto == null ? 'Nuevo producto' : 'Editar producto'),
          content: SizedBox(
            width: 460,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                SizedBox(width: 120, child: TextField(controller: codigo, decoration: const InputDecoration(labelText: 'Código'))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: cat, decoration: const InputDecoration(labelText: 'Categoría'))),
              ]),
              const SizedBox(height: 10),
              TextField(controller: nombre, decoration: const InputDecoration(labelText: 'Nombre del producto')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<Unidad>(
                    value: unidad,
                    decoration: const InputDecoration(labelText: 'Se vende por'),
                    items: [for (final u in Unidad.values) DropdownMenuItem(value: u, child: Text(u.nombre))],
                    onChanged: (v) => set(() => unidad = v!),
                  ),
                ),
                const SizedBox(width: 10),
                if (unidad == Unidad.m2)
                  Expanded(child: TextField(controller: m2, decoration: const InputDecoration(labelText: 'm² por caja'))),
              ]),
              const SizedBox(height: 10),
              TextField(controller: precio, decoration: InputDecoration(labelText: 'Precio con IVA', prefixText: '\$ ', suffixText: '/${unidad.nombre}')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (nombre.text.trim().isEmpty || codigo.text.trim().isEmpty) return;
                final p = producto ??
                    Producto(id: e.nuevoId(), codigo: '', nombre: '', categoria: '', unidad: unidad, precio: 0, colorMuestra: 0xFFE5E7EB);
                p
                  ..codigo = codigo.text.trim()
                  ..nombre = nombre.text.trim()
                  ..categoria = cat.text.trim().isEmpty ? 'General' : cat.text.trim()
                  ..unidad = unidad
                  ..m2PorCaja = unidad == Unidad.m2 ? double.tryParse(m2.text) : null
                  ..precio = double.tryParse(precio.text) ?? 0;
                await e.guardarProducto(p);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
