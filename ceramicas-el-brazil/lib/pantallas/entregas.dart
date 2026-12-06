import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../utils/formato.dart';
import '../widgets/comunes.dart';

class Entregas extends StatefulWidget {
  const Entregas({super.key});

  @override
  State<Entregas> createState() => _EntregasState();
}

class _EntregasState extends State<Entregas> {
  DateTime _dia = DateTime.now();

  bool _mismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final esRepartidor = e.rol == Rol.repartidor;
    final lista = e.entregas
        .where((x) => _mismoDia(x.fecha, _dia))
        .where((x) => esRepartidor ? x.repartidorId == e.usuario!.id : e.visible(x.sucursalId))
        .toList()
      ..sort((a, b) => a.fecha.compareTo(b.fecha));

    Widget tarjeta(Entrega x) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Marca.linea),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text(hora(x.fecha), style: textoNegrita),
              const Spacer(),
              Text(x.cotizacionNumero, style: textoGris),
            ]),
            const SizedBox(height: 4),
            Text(x.clienteNombre, style: textoNegrita),
            Text(x.direccion, style: textoGris),
            if (x.detalle.isNotEmpty) Text(x.detalle, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 4),
            Text('🚚 ${x.camion} · ${e.usuarioPorId(x.repartidorId)?.nombreCompleto ?? 'Sin asignar'} · ${e.sucursal(x.sucursalId).nombreCorto}',
                style: textoGris),
            if (x.estado != EstadoEntrega.entregado) ...[
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => _avanzar(context, x),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  backgroundColor: x.estado == EstadoEntrega.enRuta ? Marca.whatsapp : Marca.azul,
                ),
                child: Text(switch (x.estado) {
                  EstadoEntrega.porPreparar => 'Marcar listo para salir',
                  EstadoEntrega.listo => 'Salió a ruta',
                  EstadoEntrega.enRuta => 'Confirmar entrega',
                  EstadoEntrega.entregado => '',
                }),
              ),
            ] else
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('✓ Entregado y confirmado', style: TextStyle(color: Marca.verde, fontWeight: FontWeight.w600, fontSize: 12)),
              ),
          ]),
        );

    final columnas = [
      for (final s in EstadoEntrega.values)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFEEF2F8), borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text(s.nombre, style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                child: Text('${lista.where((x) => x.estado == s).length}', style: textoNegrita),
              ),
            ]),
            const SizedBox(height: 10),
            for (final x in lista.where((x) => x.estado == s)) tarjeta(x),
            if (!lista.any((x) => x.estado == s)) const Padding(padding: EdgeInsets.all(8), child: Text('—', style: textoGris)),
          ]),
        ),
    ];

    return LayoutBuilder(builder: (context, box) {
      final angosto = box.maxWidth < 900;
      return SingleChildScrollView(
        padding: EdgeInsets.all(angosto ? 14 : 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            IconButton.outlined(onPressed: () => setState(() => _dia = _dia.subtract(const Duration(days: 1))), icon: const Icon(Icons.chevron_left)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: Marca.navy, borderRadius: BorderRadius.circular(20)),
              child: Text(_mismoDia(_dia, DateTime.now()) ? 'Hoy · ${fechaLarga(_dia)}' : fechaLarga(_dia),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
            ),
            IconButton.outlined(onPressed: () => setState(() => _dia = _dia.add(const Duration(days: 1))), icon: const Icon(Icons.chevron_right)),
            const SizedBox(width: 12),
            if (!esRepartidor)
              ElevatedButton.icon(
                onPressed: () => _programar(context),
                style: ElevatedButton.styleFrom(backgroundColor: Marca.amarillo, foregroundColor: Marca.navy),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Programar entrega'),
              ),
          ]),
          const SizedBox(height: 16),
          if (angosto)
            Column(children: [for (final c in columnas) Padding(padding: const EdgeInsets.only(bottom: 12), child: c)])
          else
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < columnas.length; i++) ...[
                if (i > 0) const SizedBox(width: 14),
                Expanded(child: columnas[i]),
              ],
            ]),
        ]),
      );
    });
  }

  Future<void> _avanzar(BuildContext context, Entrega x) async {
    final e = context.read<AppEstado>();
    if (x.estado == EstadoEntrega.enRuta) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirmar entrega'),
          content: const Text(
              'En la app del celular aquí se toma la foto del producto entregado y la firma del cliente.\n\n¿Confirmar que se entregó?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmar')),
          ],
        ),
      );
      if (ok != true) return;
    }
    x.estado = EstadoEntrega.values[x.estado.index + 1];
    await e.guardarEntrega(x);
  }

  Future<void> _programar(BuildContext context) async {
    final e = context.read<AppEstado>();
    final vendidas = e.cotizaciones
        .where((c) => e.visible(c.sucursalId) && c.estado == EstadoCotizacion.vendida)
        .toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
    final repartidores = e.usuarios.where((u) => u.rol == Rol.repartidor).toList();
    Cotizacion? cot = vendidas.isEmpty ? null : vendidas.first;
    Usuario? rep = repartidores.isEmpty ? null : repartidores.first;
    final dir = TextEditingController(text: cot == null ? '' : e.cliente(cot.clienteId)?.direccion);
    final camion = TextEditingController(text: 'Camión 1');
    var horaSel = const TimeOfDay(hour: 14, minute: 0);
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('Programar entrega'),
          content: SizedBox(
            width: 460,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<Cotizacion>(
                value: cot,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Cotización vendida'),
                items: [for (final c in vendidas) DropdownMenuItem(value: c, child: Text('${c.numero} · ${c.clienteNombre} · ${dinero(c.total)}'))],
                onChanged: (v) => set(() {
                  cot = v;
                  dir.text = e.cliente(v!.clienteId)?.direccion ?? '';
                }),
              ),
              const SizedBox(height: 10),
              TextField(controller: dir, decoration: const InputDecoration(labelText: 'Dirección de entrega')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: camion, decoration: const InputDecoration(labelText: 'Camión'))),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final t = await showTimePicker(context: ctx, initialTime: horaSel);
                      if (t != null) set(() => horaSel = t);
                    },
                    icon: const Icon(Icons.schedule, size: 18),
                    label: Text(horaSel.format(ctx)),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              DropdownButtonFormField<Usuario>(
                value: rep,
                decoration: const InputDecoration(labelText: 'Repartidor'),
                items: [for (final r in repartidores) DropdownMenuItem(value: r, child: Text(r.nombreCompleto))],
                onChanged: (v) => set(() => rep = v),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (cot == null) return;
                final c = cot!;
                await e.guardarEntrega(Entrega(
                  id: e.nuevoId(),
                  cotizacionNumero: c.numero,
                  clienteNombre: c.clienteNombre,
                  direccion: dir.text.trim(),
                  detalle: c.lineas.map((l) => l.cajas != null ? '${l.cajas} cj ${l.codigo}' : '${numeroEntero(l.cantidad)} ${l.codigo}').join(' · '),
                  fecha: DateTime(_dia.year, _dia.month, _dia.day, horaSel.hour, horaSel.minute),
                  camion: camion.text.trim(),
                  repartidorId: rep?.id ?? '',
                  sucursalId: c.sucursalId,
                ));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Programar'),
            ),
          ],
        ),
      ),
    );
  }
}
