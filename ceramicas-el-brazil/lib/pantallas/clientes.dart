import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../utils/formato.dart';
import '../widgets/comunes.dart';
import 'cotizaciones.dart';
import 'shell.dart';

class Clientes extends StatefulWidget {
  const Clientes({super.key});

  @override
  State<Clientes> createState() => _ClientesState();
}

class _ClientesState extends State<Clientes> {
  String _q = '';
  String? _sel;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final lista = e.clientes
        .where((c) => _q.isEmpty || c.nombre.toLowerCase().contains(_q) || c.telefono.contains(_q))
        .toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
    final sel = e.cliente(_sel ?? '') ?? (lista.isEmpty ? null : lista.first);

    double comprado(Cliente c) => e.cotizaciones
        .where((x) => x.clienteId == c.id && x.estado == EstadoCotizacion.vendida)
        .fold(0.0, (s, x) => s + x.total);
    int cotizaciones(Cliente c) => e.cotizaciones.where((x) => x.clienteId == c.id).length;

    final panelLista = Tarjeta(
      titulo: 'Clientes',
      accion: Text('${e.clientes.length} registrados', style: textoGris),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          decoration: const InputDecoration(hintText: 'Buscar por nombre o teléfono…', prefixIcon: Icon(Icons.search, size: 18)),
          onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
        ),
        const SizedBox(height: 8),
        for (final c in lista)
          Material(
            color: c == sel ? Marca.azulClaro : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _sel = c.id),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(children: [
                  Avatar(c.nombre[0], fondo: c == sel ? Marca.azul : Marca.fondo, color: c == sel ? Colors.white : Marca.navy),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(c.nombre, style: textoNegrita, overflow: TextOverflow.ellipsis),
                      Text('${c.telefono} · ${cotizaciones(c)} cotizaciones', style: textoGris),
                    ]),
                  ),
                  Text(dinero(comprado(c)), style: textoNegrita),
                ]),
              ),
            ),
          ),
      ]),
    );

    Widget detalle() {
      if (sel == null) return const Tarjeta(child: Text('Sin clientes todavía'));
      final hist = e.cotizaciones.where((x) => x.clienteId == sel.id).toList()..sort((a, b) => b.fecha.compareTo(a.fecha));
      final ultima = hist.isEmpty ? null : hist.first.fecha;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Tarjeta(
          child: Wrap(spacing: 16, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, alignment: WrapAlignment.spaceBetween, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Avatar(sel.nombre[0], size: 56, fondo: Marca.azul, color: Colors.white),
              const SizedBox(width: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(sel.nombre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text(
                    [
                      if (sel.telefono.isNotEmpty) '📞 ${sel.telefono}',
                      if (sel.correo.isNotEmpty) '✉ ${sel.correo}',
                      if (sel.direccion.isNotEmpty) '📍 ${sel.direccion}',
                    ].join('   '),
                    style: textoGris),
                const SizedBox(height: 6),
                Chip2('Cliente ${sel.tipo.toLowerCase()}', fondo: Marca.azulClaro, color: Marca.azul),
              ]),
            ]),
            Wrap(spacing: 8, children: [
              OutlinedButton.icon(onPressed: () => editarCliente(context, cliente: sel), icon: const Icon(Icons.edit_outlined, size: 16), label: const Text('Editar')),
              if (e.seccionesPermitidas.contains(Seccion.cotizaciones))
                ElevatedButton.icon(
                  onPressed: () => Navegacion.of(context).nuevaCotizacion(),
                  style: ElevatedButton.styleFrom(backgroundColor: Marca.amarillo, foregroundColor: Marca.navy),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Cotizar'),
                ),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Kpi(titulo: 'Cotizaciones', valor: '${hist.length}')),
          const SizedBox(width: 16),
          Expanded(child: Kpi(titulo: 'Total comprado', valor: dinero(comprado(sel)), color: Marca.amarillo)),
          const SizedBox(width: 16),
          Expanded(child: Kpi(titulo: 'Última cotización', valor: ultima == null ? '—' : fecha(ultima), color: Marca.navy)),
        ]),
        const SizedBox(height: 16),
        Tarjeta(
          titulo: 'Historial de cotizaciones',
          child: Tabla(
            columnas: const ['No.', 'Fecha', 'Atendido por', 'Total', 'Estado'],
            flex: const [3, 2, 3, 2, 2],
            derecha: const {3},
            vacio: 'Este cliente todavía no tiene cotizaciones',
            filas: [
              for (final c in hist)
                [
                  Text(c.numero, style: textoCodigo),
                  Text(fecha(c.fecha), style: textoGris),
                  Text(c.atendidoPor),
                  Text(dinero(c.total), style: textoNegrita),
                  Padding(padding: EdgeInsets.zero, child: Chip2.estado(c.estado)),
                ]
            ],
            onTap: (i) => mostrarDetalleCotizacion(context, hist[i]),
          ),
        ),
      ]);
    }

    return LayoutBuilder(builder: (context, box) {
      final angosto = box.maxWidth < 1000;
      return Stack(children: [
        SingleChildScrollView(
          padding: EdgeInsets.all(angosto ? 14 : 24),
          child: angosto
              ? Column(children: [detalle(), const SizedBox(height: 16), panelLista])
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 400, child: panelLista),
                  const SizedBox(width: 16),
                  Expanded(child: detalle()),
                ]),
        ),
        Positioned(
          right: 24,
          bottom: 24,
          child: FloatingActionButton.extended(
            onPressed: () async {
              final c = await editarCliente(context);
              if (c != null) setState(() => _sel = c.id);
            },
            backgroundColor: Marca.amarillo,
            foregroundColor: Marca.navy,
            icon: const Icon(Icons.person_add_alt),
            label: const Text('Nuevo cliente'),
          ),
        ),
      ]);
    });
  }
}

/// Crear o editar un cliente. Devuelve el cliente guardado.
Future<Cliente?> editarCliente(BuildContext context, {Cliente? cliente}) async {
  final e = context.read<AppEstado>();
  final nombre = TextEditingController(text: cliente?.nombre);
  final tel = TextEditingController(text: cliente?.telefono);
  final correo = TextEditingController(text: cliente?.correo);
  final dir = TextEditingController(text: cliente?.direccion);
  var tipo = cliente?.tipo ?? 'Particular';
  return showDialog<Cliente>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => AlertDialog(
        title: Text(cliente == null ? 'Nuevo cliente' : 'Editar cliente'),
        content: SizedBox(
          width: 420,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: nombre, autofocus: true, decoration: const InputDecoration(labelText: 'Nombre *')),
            const SizedBox(height: 10),
            TextField(controller: tel, decoration: const InputDecoration(labelText: 'Teléfono / WhatsApp')),
            const SizedBox(height: 10),
            TextField(controller: correo, decoration: const InputDecoration(labelText: 'Correo')),
            const SizedBox(height: 10),
            TextField(controller: dir, decoration: const InputDecoration(labelText: 'Dirección')),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: tipo,
              decoration: const InputDecoration(labelText: 'Tipo de cliente'),
              items: [for (final t in ['Particular', 'Constructora', 'Arquitecto', 'Maestro de obra', 'Empresa']) DropdownMenuItem(value: t, child: Text(t))],
              onChanged: (v) => set(() => tipo = v!),
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () async {
              if (nombre.text.trim().isEmpty) return;
              final c = cliente ?? Cliente(id: e.nuevoId(), nombre: '');
              c
                ..nombre = nombre.text.trim()
                ..telefono = tel.text.trim()
                ..correo = correo.text.trim()
                ..direccion = dir.text.trim()
                ..tipo = tipo;
              await e.guardarCliente(c);
              if (ctx.mounted) Navigator.pop(ctx, c);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}
