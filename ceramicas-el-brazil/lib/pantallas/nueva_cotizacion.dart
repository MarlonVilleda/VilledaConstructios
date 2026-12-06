import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../utils/formato.dart';
import '../widgets/comunes.dart';
import 'clientes.dart';
import 'cotizaciones.dart';

class NuevaCotizacion extends StatefulWidget {
  const NuevaCotizacion({super.key, required this.onTerminar});
  final VoidCallback onTerminar;

  @override
  State<NuevaCotizacion> createState() => _NuevaCotizacionState();
}

class _NuevaCotizacionState extends State<NuevaCotizacion> {
  Cliente? _cliente;
  final _atencion = TextEditingController();
  final _documento = TextEditingController();
  final _lineas = <LineaCotizacion>[];
  bool _guardando = false;

  double get _total => _lineas.fold(0.0, (s, l) => s + l.total);

  void _agregar(Producto p, {int? cajas, double? cantidad}) {
    final e = context.read<AppEstado>();
    final existente = _lineas.where((l) => l.productoId == p.id).firstOrNull;
    setState(() {
      if (existente != null) {
        if (p.porCaja) {
          existente.cajas = (existente.cajas ?? 0) + (cajas ?? 1);
          existente.cantidad = _m2(existente.cajas!, p);
        } else {
          existente.cantidad += cantidad ?? 1;
        }
        _asignarLote(existente, e);
        return;
      }
      final linea = LineaCotizacion(
        productoId: p.id,
        codigo: p.codigo,
        descripcion: p.nombre,
        unidad: p.unidad,
        cajas: p.porCaja ? (cajas ?? 1) : null,
        cantidad: p.porCaja ? _m2(cajas ?? 1, p) : (cantidad ?? 1),
        precio: p.precio,
      );
      _asignarLote(linea, e);
      _lineas.add(linea);
    });
  }

  static double _m2(int cajas, Producto p) => double.parse((cajas * p.m2PorCaja!).toStringAsFixed(2));

  /// Elige el lote de la sucursal con más existencias que alcance para el pedido.
  void _asignarLote(LineaCotizacion l, AppEstado e) {
    final lotes = e.lotesDe(l.productoId, sucursalId: e.usuario!.sucursalId);
    if (lotes.isEmpty || lotes.first.codigo.isEmpty) {
      l.lote = null;
      return;
    }
    final necesita = l.cajas?.toDouble() ?? l.cantidad;
    final alcanza = lotes.where((x) => x.existencia >= necesita).toList()..sort((a, b) => a.existencia.compareTo(b.existencia));
    l.lote = (alcanza.isNotEmpty ? alcanza.first : lotes.first).codigo;
  }

  Future<void> _elegirProducto() async {
    final p = await showDialog<Producto>(context: context, builder: (_) => const _SelectorProducto());
    if (p != null) _agregar(p);
  }

  Future<void> _guardar() async {
    if (_cliente == null) {
      avisar(context, 'Selecciona o crea el cliente', error: true);
      return;
    }
    if (_lineas.isEmpty) {
      avisar(context, 'Agrega al menos un producto', error: true);
      return;
    }
    setState(() => _guardando = true);
    final e = context.read<AppEstado>();
    final c = await e.crearCotizacion(
      cliente: _cliente!,
      atencionA: _atencion.text.trim(),
      documentoSolicitado: _documento.text.trim(),
      lineas: List.of(_lineas),
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Marca.verde, size: 44),
        title: Text('Cotización ${c.numero} guardada'),
        content: Text('Total ${dinero(c.total)} · ${c.clienteNombre}', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton.icon(onPressed: () => verPdf(ctx, c), icon: const Icon(Icons.picture_as_pdf_outlined), label: const Text('Ver PDF')),
          ElevatedButton.icon(
            onPressed: () => enviarWhatsApp(ctx, c),
            style: ElevatedButton.styleFrom(backgroundColor: Marca.whatsapp),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('WhatsApp'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Listo')),
        ],
      ),
    );
    widget.onTerminar();
  }

  Cotizacion _borrador(AppEstado e) => Cotizacion(
        id: '',
        numero: '${e.miSucursal.prefijo}-${e.miSucursal.siguienteNumero.toString().padLeft(6, '0')}',
        fecha: DateTime.now(),
        clienteId: _cliente?.id ?? '',
        clienteNombre: _cliente?.nombre ?? 'Cliente',
        clienteTelefono: _cliente?.telefono ?? '',
        atencionA: _atencion.text,
        documentoSolicitado: _documento.text,
        usuarioId: e.usuario!.id,
        atendidoPor: e.usuario!.nombreCompleto,
        sucursalId: e.usuario!.sucursalId,
        lineas: _lineas,
      );

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();

    final encabezado = Tarjeta(
      child: LayoutBuilder(builder: (context, box) {
        final campos = <Widget>[
          _SelectorCliente(
            cliente: _cliente,
            onCambio: (c) => setState(() => _cliente = c),
          ),
          TextField(controller: _atencion, decoration: const InputDecoration(labelText: 'Atención a')),
          TextField(controller: _documento, decoration: const InputDecoration(labelText: 'Documento solicitado')),
          _CampoFijo('Fecha · automática', fecha(DateTime.now()), Icons.event),
          _CampoFijo('Atendido por · automático', e.usuario!.nombreCompleto, Icons.person),
        ];
        if (box.maxWidth < 700) {
          return Column(children: [for (final c in campos) Padding(padding: const EdgeInsets.only(bottom: 10), child: c)]);
        }
        return Column(children: [
          Row(children: [
            Expanded(flex: 3, child: campos[0]),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: campos[1]),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: campos[2]),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: campos[3]),
            const SizedBox(width: 10),
            Expanded(child: campos[4]),
            const SizedBox(width: 10),
            Expanded(child: _CampoFijo('Sucursal · número', '${e.miSucursal.nombre} · ${e.miSucursal.prefijo}-…', Icons.store)),
          ]),
        ]);
      }),
    );

    final productos = Tarjeta(
      titulo: 'Productos',
      accion: OutlinedButton.icon(onPressed: _elegirProducto, icon: const Icon(Icons.add, size: 18), label: const Text('Agregar producto')),
      child: _lineas.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Column(children: [
                const Icon(Icons.add_shopping_cart, size: 40, color: Marca.linea),
                const SizedBox(height: 8),
                const Text('Agrega productos con el botón o con la calculadora de m²', style: textoGris),
                const SizedBox(height: 12),
                ElevatedButton.icon(onPressed: _elegirProducto, icon: const Icon(Icons.add), label: const Text('Agregar producto')),
              ]),
            )
          : Column(children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Row(children: [
                  Expanded(flex: 2, child: Th('Código')),
                  Expanded(flex: 8, child: Th('Producto')),
                  Expanded(flex: 4, child: Th('Cantidad', derecha: true)),
                  Expanded(flex: 3, child: Th('Precio', derecha: true)),
                  Expanded(flex: 3, child: Th('Total', derecha: true)),
                  SizedBox(width: 40),
                ]),
              ),
              const Divider(height: 1),
              for (final l in _lineas)
                _FilaLinea(
                  key: ObjectKey(l),
                  linea: l,
                  onCambio: () => setState(() => _asignarLote(l, e)),
                  onQuitar: () => setState(() => _lineas.remove(l)),
                ),
            ]),
    );

    final calculadora = _Calculadora(
      productoInicial: _lineas.where((l) => l.unidad == Unidad.m2).map((l) => e.producto(l.productoId)).whereType<Producto>().lastOrNull,
      onAgregar: (p, cajas) => _agregar(p, cajas: cajas),
      onSugeridos: (pegamento, fragua) {
        final peg = e.productos.where((p) => p.nombre.toLowerCase().contains('pegamento')).firstOrNull;
        final fra = e.productos.where((p) => p.nombre.toLowerCase().contains('fragua')).firstOrNull;
        if (peg != null && pegamento > 0) _agregar(peg, cantidad: pegamento.toDouble());
        if (fra != null && fragua > 0) _agregar(fra, cantidad: fragua.toDouble());
      },
    );

    final totales = Tarjeta(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Text('Total', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const Spacer(),
          Text(dinero(_total), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Marca.azul)),
        ]),
        const SizedBox(height: 2),
        const Text('Precios con IVA incluido.', style: textoGris),
        if (_lineas.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(montoEnLetras(_total), style: const TextStyle(fontSize: 11, color: Marca.gris)),
        ],
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _lineas.isEmpty ? null : () => verPdf(context, _borrador(e)),
              icon: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text('Vista previa'),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: _guardando ? null : _guardar,
          style: ElevatedButton.styleFrom(backgroundColor: Marca.amarillo, foregroundColor: Marca.navy, padding: const EdgeInsets.symmetric(vertical: 16)),
          icon: const Icon(Icons.check),
          label: Text(_guardando ? 'Guardando…' : 'Guardar cotización'),
        ),
      ]),
    );

    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < 1000) {
        return ListView(padding: const EdgeInsets.all(14), children: [
          encabezado,
          const SizedBox(height: 14),
          productos,
          const SizedBox(height: 14),
          calculadora,
          const SizedBox(height: 14),
          totales,
        ]);
      }
      return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(24, 24, 8, 24), children: [encabezado, const SizedBox(height: 16), productos]),
        ),
        SizedBox(
          width: 380,
          child: ListView(padding: const EdgeInsets.fromLTRB(8, 24, 24, 24), children: [calculadora, const SizedBox(height: 16), totales]),
        ),
      ]);
    });
  }
}

class _CampoFijo extends StatelessWidget {
  const _CampoFijo(this.etiqueta, this.valor, this.icono);
  final String etiqueta;
  final String valor;
  final IconData icono;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: InputDecoration(labelText: etiqueta, fillColor: Marca.fondo, prefixIcon: Icon(icono, size: 18)),
        child: Text(valor, overflow: TextOverflow.ellipsis),
      );
}

class _SelectorCliente extends StatelessWidget {
  const _SelectorCliente({required this.cliente, required this.onCambio});
  final Cliente? cliente;
  final ValueChanged<Cliente?> onCambio;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    if (cliente != null) {
      return InputDecorator(
        decoration: InputDecoration(
          labelText: 'Cliente',
          prefixIcon: const Icon(Icons.person_outline, size: 18),
          suffixIcon: IconButton(icon: const Icon(Icons.close, size: 18), tooltip: 'Cambiar cliente', onPressed: () => onCambio(null)),
        ),
        child: Text('${cliente!.nombre}${cliente!.telefono.isEmpty ? '' : ' · ${cliente!.telefono}'}',
            style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
      );
    }
    return Row(children: [
      Expanded(
        child: Autocomplete<Cliente>(
          displayStringForOption: (c) => c.nombre,
          optionsBuilder: (v) {
            final t = v.text.toLowerCase().trim();
            return e.clientes.where((c) => t.isEmpty || c.nombre.toLowerCase().contains(t) || c.telefono.contains(t));
          },
          onSelected: onCambio,
          fieldViewBuilder: (context, ctrl, foco, enviar) => TextField(
            controller: ctrl,
            focusNode: foco,
            decoration: const InputDecoration(labelText: 'Cliente', hintText: 'Buscar por nombre o teléfono', prefixIcon: Icon(Icons.search, size: 18)),
          ),
          optionsViewBuilder: (context, elegir, opciones) => Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260, maxWidth: 380),
                child: ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [
                  for (final c in opciones)
                    ListTile(dense: true, title: Text(c.nombre), subtitle: Text('${c.telefono} · ${c.tipo}'), onTap: () => elegir(c)),
                ]),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 6),
      IconButton.filledTonal(
        tooltip: 'Nuevo cliente',
        onPressed: () async {
          final c = await editarCliente(context);
          if (c != null) onCambio(c);
        },
        icon: const Icon(Icons.person_add_alt),
      ),
    ]);
  }
}

class _FilaLinea extends StatefulWidget {
  const _FilaLinea({super.key, required this.linea, required this.onCambio, required this.onQuitar});
  final LineaCotizacion linea;
  final VoidCallback onCambio;
  final VoidCallback onQuitar;

  @override
  State<_FilaLinea> createState() => _FilaLineaState();
}

class _FilaLineaState extends State<_FilaLinea> {
  late final TextEditingController _cant;
  late final TextEditingController _precio;

  @override
  void initState() {
    super.initState();
    final l = widget.linea;
    _cant = TextEditingController(text: l.cajas?.toString() ?? numeroEntero(l.cantidad));
    _precio = TextEditingController(text: l.precio.toStringAsFixed(2));
  }

  @override
  void didUpdateWidget(covariant _FilaLinea old) {
    super.didUpdateWidget(old);
    final l = widget.linea;
    final txt = l.cajas?.toString() ?? numeroEntero(l.cantidad);
    if (_cant.text != txt && double.tryParse(_cant.text) != (l.cajas?.toDouble() ?? l.cantidad)) _cant.text = txt;
  }

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final l = widget.linea;
    final p = e.producto(l.productoId);
    final suc = e.usuario!.sucursalId;
    final lotes = e.lotesDe(l.productoId, sucursalId: suc);
    final necesita = l.cajas?.toDouble() ?? l.cantidad;
    final total = e.existencia(l.productoId, sucursalId: suc);
    final lote = lotes.where((x) => x.codigo == l.lote).firstOrNull;
    final unidadExist = p?.porCaja == true ? 'cajas' : (p?.unidad.plural ?? '');

    Widget? etiqueta;
    if (total < necesita) {
      etiqueta = _Etiqueta('⚠ Existencias insuficientes: hay ${numeroEntero(total)} $unidadExist en ${e.miSucursal.nombreCorto}', Marca.rojoClaro, Marca.rojo);
    } else if (lote != null && lote.existencia < necesita) {
      etiqueta = _Etiqueta('⚠ Ningún lote alcanza solo: lote ${lote.codigo} tiene ${numeroEntero(lote.existencia)}; se necesitan ${numeroEntero(necesita)}',
          Marca.rojoClaro, Marca.rojo);
    } else if (lote != null) {
      etiqueta = _Etiqueta(
          [
            'Lote ${lote.codigo}',
            if (lote.tono.isNotEmpty) 'Tono ${lote.tono}',
            if (lote.calibre.isNotEmpty) 'Cal. ${lote.calibre}',
            '${numeroEntero(lote.existencia)} $unidadExist en bodega',
          ].join(' · '),
          const Color(0xFFFFF6CC),
          const Color(0xFF7A5D00));
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Marca.linea))),
      child: Row(children: [
        Expanded(flex: 2, child: Text(l.codigo, style: textoCodigo)),
        Expanded(
          flex: 8,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.descripcion),
            if (etiqueta != null) ...[const SizedBox(height: 3), etiqueta],
          ]),
        ),
        Expanded(
          flex: 4,
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            SizedBox(
              width: 64,
              child: TextField(
                controller: _cant,
                textAlign: TextAlign.right,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                onChanged: (v) {
                  final n = double.tryParse(v) ?? 0;
                  if (l.cajas != null && p != null) {
                    l.cajas = n.ceil();
                    l.cantidad = double.parse((l.cajas! * p.m2PorCaja!).toStringAsFixed(2));
                  } else {
                    l.cantidad = n;
                  }
                  widget.onCambio();
                },
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 62,
              child: Text(l.cajas != null ? 'cj\n${num2(l.cantidad)} m²' : l.unidad.plural, style: const TextStyle(fontSize: 11, color: Marca.gris)),
            ),
          ]),
        ),
        Expanded(
          flex: 3,
          child: Align(
            alignment: Alignment.centerRight,
            child: e.puedeEditarPrecios
                ? SizedBox(
                    width: 84,
                    child: TextField(
                      controller: _precio,
                      textAlign: TextAlign.right,
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                      decoration: const InputDecoration(prefixText: '\$', contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8)),
                      onChanged: (v) {
                        l.precio = double.tryParse(v) ?? l.precio;
                        widget.onCambio();
                      },
                    ),
                  )
                : Tooltip(
                    message: 'Solo el administrador o el ingeniero encargado pueden cambiar precios',
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                      decoration: BoxDecoration(color: Marca.fondo, borderRadius: BorderRadius.circular(6), border: Border.all(color: Marca.linea)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.lock_outline, size: 13, color: Marca.gris),
                        const SizedBox(width: 3),
                        Text(dinero(l.precio), style: const TextStyle(fontSize: 12.5)),
                      ]),
                    ),
                  ),
          ),
        ),
        Expanded(flex: 3, child: Text(dinero(l.total), textAlign: TextAlign.right, style: textoNegrita)),
        SizedBox(
          width: 40,
          child: IconButton(onPressed: widget.onQuitar, icon: const Icon(Icons.close, size: 18, color: Marca.gris), tooltip: 'Quitar'),
        ),
      ]),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto, this.fondo, this.color);
  final String texto;
  final Color fondo;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(4)),
        child: Text(texto, style: TextStyle(fontSize: 11, color: color)),
      );
}

class _SelectorProducto extends StatefulWidget {
  const _SelectorProducto();

  @override
  State<_SelectorProducto> createState() => _SelectorProductoState();
}

class _SelectorProductoState extends State<_SelectorProducto> {
  String _q = '';
  String _cat = 'Todos';

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final cats = ['Todos', ...{for (final p in e.productos) p.categoria}];
    final lista = e.productos
        .where((p) => p.activo)
        .where((p) => _cat == 'Todos' || p.categoria == _cat)
        .where((p) => _q.isEmpty || p.nombre.toLowerCase().contains(_q) || p.codigo.contains(_q))
        .toList();
    final suc = e.usuario!.sucursalId;
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Text('Agregar producto', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ]),
            const SizedBox(height: 8),
            TextField(
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Buscar por nombre o código', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 10),
            Filtros<String>(opciones: {for (final c in cats) c: c}, valor: _cat, onCambio: (v) => setState(() => _cat = v)),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                itemCount: lista.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final p = lista[i];
                  final ex = e.existencia(p.id, sucursalId: suc);
                  final bajo = ex < e.empresa.minimoCajas;
                  return ListTile(
                    leading: Muestra(p.colorMuestra),
                    title: Text(p.nombre),
                    subtitle: Text('Código ${p.codigo} · ${p.categoria}${p.porCaja ? ' · caja ${num2(p.m2PorCaja!)} m²' : ''}'),
                    trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${dinero(p.precio)} /${p.unidad.nombre}', style: const TextStyle(fontWeight: FontWeight.w700, color: Marca.azul)),
                      Text('${numeroEntero(ex)} ${p.porCaja ? 'cajas' : p.unidad.plural}',
                          style: TextStyle(fontSize: 12, color: bajo ? Marca.rojo : Marca.verde, fontWeight: FontWeight.w600)),
                    ]),
                    onTap: () => Navigator.pop(context, p),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Calculadora de m² -> cajas.
class _Calculadora extends StatefulWidget {
  const _Calculadora({required this.productoInicial, required this.onAgregar, required this.onSugeridos});
  final Producto? productoInicial;
  final void Function(Producto, int cajas) onAgregar;
  final void Function(int pegamento, int fragua) onSugeridos;

  @override
  State<_Calculadora> createState() => _CalculadoraState();
}

class _CalculadoraState extends State<_Calculadora> {
  Producto? _p;
  final _largo = TextEditingController();
  final _ancho = TextEditingController();
  final _area = TextEditingController();
  double? _desperdicio;
  bool _porArea = false;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final opciones = e.productos.where((p) => p.porCaja && p.activo).toList();
    final p = _p ?? widget.productoInicial ?? (opciones.isEmpty ? null : opciones.first);
    final desp = _desperdicio ?? e.empresa.desperdicio;
    final area = _porArea
        ? (double.tryParse(_area.text) ?? 0)
        : (double.tryParse(_largo.text) ?? 0) * (double.tryParse(_ancho.text) ?? 0);
    final conDesp = area * (1 + desp / 100);
    final cajas = (p == null || area <= 0) ? 0 : (conDesp / p.m2PorCaja! - 1e-9).ceil();
    final entrega = p == null ? 0.0 : cajas * p.m2PorCaja!;
    final pegamento = area <= 0 ? 0 : (area / 4).ceil();
    final fragua = area <= 0 ? 0 : max(1, (area / 12).ceil());

    InputDecoration dec(String l) => InputDecoration(
          labelText: l,
          labelStyle: const TextStyle(color: Color(0xFF8FA3C4)),
          fillColor: const Color(0xFF16294A),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Marca.amarillo)),
        );
    const blanco = TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16);

    Widget fila(String a, String b, {bool resaltar = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Text(a, style: const TextStyle(fontSize: 13)),
            const Spacer(),
            Text(b, style: TextStyle(fontWeight: FontWeight.w700, color: resaltar ? Marca.azul : Marca.navy)),
          ]),
        );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Marca.navy, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Row(children: [
          Icon(Icons.calculate_outlined, color: Marca.amarillo, size: 20),
          SizedBox(width: 6),
          Text('Calculadora de m²', style: TextStyle(color: Marca.amarillo, fontWeight: FontWeight.w700, fontSize: 15)),
        ]),
        const SizedBox(height: 12),
        if (p != null)
          DropdownButtonFormField<Producto>(
            value: p,
            isExpanded: true,
            dropdownColor: const Color(0xFF16294A),
            style: const TextStyle(color: Colors.white, fontSize: 13),
            iconEnabledColor: Colors.white,
            decoration: dec('Producto'),
            items: [for (final o in opciones) DropdownMenuItem(value: o, child: Text('${o.nombre} · caja ${num2(o.m2PorCaja!)} m²', overflow: TextOverflow.ellipsis))],
            onChanged: (v) => setState(() => _p = v),
          ),
        const SizedBox(height: 10),
        Row(children: [
          ChoiceChip(
            label: const Text('Largo × ancho'),
            selected: !_porArea,
            onSelected: (_) => setState(() => _porArea = false),
          ),
          const SizedBox(width: 6),
          ChoiceChip(
            label: const Text('Ya tengo los m²'),
            selected: _porArea,
            onSelected: (_) => setState(() => _porArea = true),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          if (_porArea)
            Expanded(
              flex: 2,
              child: TextField(controller: _area, style: blanco, decoration: dec('Área m²'), onChanged: (_) => setState(() {})),
            )
          else ...[
            Expanded(child: TextField(controller: _largo, style: blanco, decoration: dec('Largo m'), onChanged: (_) => setState(() {}))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _ancho, style: blanco, decoration: dec('Ancho m'), onChanged: (_) => setState(() {}))),
          ],
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<double>(
              value: desp,
              dropdownColor: const Color(0xFF16294A),
              style: blanco,
              iconEnabledColor: Colors.white,
              decoration: dec('Desperdicio'),
              items: [for (final d in {0.0, 5.0, 10.0, 15.0, desp}) DropdownMenuItem(value: d, child: Text('${d.toStringAsFixed(0)} %'))],
              onChanged: (v) => setState(() => _desperdicio = v),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
          child: Column(children: [
            fila('Área', '${num2(area)} m²'),
            fila('Con desperdicio', '${num2(conDesp)} m²'),
            fila('Cajas necesarias', '$cajas cajas', resaltar: true),
            fila('Se entregan', '${num2(entrega)} m²'),
            if (p != null) fila('Subtotal', dinero(entrega * p.precio)),
          ]),
        ),
        const SizedBox(height: 8),
        if (area > 0)
          Text('Sugerido: $pegamento bolsas de pegamento · $fragua de fragua (aproximado)',
              style: const TextStyle(color: Marca.menuTexto, fontSize: 12)),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: (p == null || cajas == 0) ? null : () => widget.onAgregar(p, cajas),
          icon: const Icon(Icons.add),
          label: const Text('Agregar a la cotización'),
        ),
        if (area > 0) ...[
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => widget.onSugeridos(pegamento, fragua),
            style: TextButton.styleFrom(foregroundColor: Marca.amarillo),
            child: const Text('+ Agregar pegamento y fragua sugeridos'),
          ),
        ],
      ]),
    );
  }
}
