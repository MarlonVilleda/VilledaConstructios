import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../widgets/comunes.dart';

class Configuracion extends StatefulWidget {
  const Configuracion({super.key});

  @override
  State<Configuracion> createState() => _ConfiguracionState();
}

class _ConfiguracionState extends State<Configuracion> {
  late final AppEstado e = context.read<AppEstado>();
  late final _nombre = TextEditingController(text: e.empresa.nombre);
  late final _lema = TextEditingController(text: e.empresa.lema);
  late final _correo = TextEditingController(text: e.empresa.correo);
  late final _nota1 = TextEditingController(text: e.empresa.nota1);
  late final _nota2 = TextEditingController(text: e.empresa.nota2);
  late final _desp = TextEditingController(text: e.empresa.desperdicio.toStringAsFixed(0));
  late final _minimo = TextEditingController(text: e.empresa.minimoCajas.toString());
  late final Map<String, List<TextEditingController>> _suc = {
    for (final s in e.sucursales)
      s.id: [
        TextEditingController(text: s.nombre),
        TextEditingController(text: s.telefono),
        TextEditingController(text: s.whatsapp),
        TextEditingController(text: s.direccion),
        TextEditingController(text: s.prefijo),
        TextEditingController(text: s.siguienteNumero.toString()),
      ]
  };

  Future<void> _guardar() async {
    e.empresa
      ..nombre = _nombre.text.trim()
      ..lema = _lema.text.trim()
      ..correo = _correo.text.trim()
      ..nota1 = _nota1.text.trim()
      ..nota2 = _nota2.text.trim()
      ..desperdicio = double.tryParse(_desp.text) ?? e.empresa.desperdicio
      ..minimoCajas = int.tryParse(_minimo.text) ?? e.empresa.minimoCajas;
    for (final s in e.sucursales) {
      final c = _suc[s.id]!;
      s
        ..nombre = c[0].text.trim()
        ..telefono = c[1].text.trim()
        ..whatsapp = c[2].text.trim()
        ..direccion = c[3].text.trim()
        ..prefijo = c[4].text.trim().toUpperCase()
        ..siguienteNumero = int.tryParse(c[5].text) ?? s.siguienteNumero;
    }
    await e.guardarConfiguracion();
    if (mounted) avisar(context, 'Configuración guardada');
  }

  Widget _campo(TextEditingController c, String l, {int lineas = 1}) =>
      Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(controller: c, maxLines: lineas, decoration: InputDecoration(labelText: l)));

  @override
  Widget build(BuildContext context) {
    final empresa = Tarjeta(
      titulo: 'Datos de la empresa',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(border: Border.all(color: Marca.linea), borderRadius: BorderRadius.circular(10)),
            child: Image.asset('assets/logo.png', height: 52),
          ),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: () => avisar(context, 'Cambiar el logo se habilita al conectar la base de datos'),
            child: const Text('Cambiar logo'),
          ),
        ]),
        const SizedBox(height: 16),
        _campo(_nombre, 'Nombre'),
        _campo(_lema, 'Lema'),
        _campo(_correo, 'Correo'),
      ]),
    );

    final pdf = Tarjeta(
      titulo: 'Cotización (PDF)',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _campo(_nota1, 'Nota 1 (pie de la cotización)'),
        _campo(_nota2, 'Nota 2 (pie de la cotización)'),
        Row(children: [
          Expanded(child: _campo(_desp, 'Desperdicio por defecto en la calculadora (%)')),
          const SizedBox(width: 10),
          Expanded(child: _campo(_minimo, 'Aviso de existencias bajas (menos de)')),
        ]),
      ]),
    );

    final sucursales = Tarjeta(
      titulo: 'Sucursales y numeración',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final Sucursal s in e.sucursales) ...[
          Text(s.nombre, style: const TextStyle(fontWeight: FontWeight.w700, color: Marca.azul)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(flex: 3, child: _campo(_suc[s.id]![0], 'Nombre')),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: _campo(_suc[s.id]![1], 'Teléfono fijo')),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: _campo(_suc[s.id]![2], 'WhatsApp')),
          ]),
          Row(children: [
            Expanded(flex: 4, child: _campo(_suc[s.id]![3], 'Dirección (opcional)')),
            const SizedBox(width: 10),
            Expanded(flex: 1, child: _campo(_suc[s.id]![4], 'Prefijo')),
            const SizedBox(width: 10),
            Expanded(flex: 2, child: _campo(_suc[s.id]![5], 'Siguiente número')),
          ]),
          const Divider(height: 20),
        ],
      ]),
    );

    return LayoutBuilder(builder: (context, box) {
      final ancho = box.maxWidth > 1100;
      return SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (ancho)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Column(children: [empresa, const SizedBox(height: 16), pdf])),
              const SizedBox(width: 16),
              Expanded(child: sucursales),
            ])
          else ...[
            empresa,
            const SizedBox(height: 16),
            pdf,
            const SizedBox(height: 16),
            sucursales,
          ],
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: _guardar,
              style: ElevatedButton.styleFrom(backgroundColor: Marca.amarillo, foregroundColor: Marca.navy),
              icon: const Icon(Icons.check),
              label: const Text('Guardar cambios'),
            ),
          ),
        ]),
      );
    });
  }
}
