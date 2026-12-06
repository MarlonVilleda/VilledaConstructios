import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../estado.dart';
import '../modelos.dart';
import '../pdf/cotizacion_pdf.dart';
import '../tema.dart';
import '../utils/formato.dart';
import '../widgets/comunes.dart';

class Cotizaciones extends StatefulWidget {
  const Cotizaciones({super.key});

  @override
  State<Cotizaciones> createState() => _CotizacionesState();
}

class _CotizacionesState extends State<Cotizaciones> {
  EstadoCotizacion? _estado;
  String? _sucursal;
  String? _vendedor;
  String _buscar = '';
  int _pagina = 0;
  static const _porPagina = 12;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final u = e.usuario!;
    final base = e.cotizaciones
        .where((c) => e.visible(c.sucursalId, filtro: _sucursal))
        .where((c) => u.rol != Rol.vendedor || c.usuarioId == u.id)
        .where((c) => _vendedor == null || c.usuarioId == _vendedor)
        .where((c) => _buscar.isEmpty || c.numero.toLowerCase().contains(_buscar) || c.clienteNombre.toLowerCase().contains(_buscar))
        .toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
    final lista = base.where((c) => _estado == null || c.estado == _estado).toList();
    final paginas = (lista.length / _porPagina).ceil().clamp(1, 999);
    final pagina = _pagina.clamp(0, paginas - 1);
    final visibles = lista.skip(pagina * _porPagina).take(_porPagina).toList();
    int cuenta(EstadoCotizacion? s) => base.where((c) => s == null || c.estado == s).length;

    final vendedores = e.usuarios.where((x) => x.rol == Rol.vendedor || base.any((c) => c.usuarioId == x.id)).toList();

    return LayoutBuilder(builder: (context, box) {
      final angosto = box.maxWidth < 900;
      return SingleChildScrollView(
        padding: EdgeInsets.all(angosto ? 14 : 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(spacing: 12, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Filtros<EstadoCotizacion?>(
              opciones: {
                null: 'Todas  ${cuenta(null)}',
                for (final s in EstadoCotizacion.values) s: '${s.nombre}  ${cuenta(s)}',
              },
              valor: _estado,
              onCambio: (v) => setState(() {
                _estado = v;
                _pagina = 0;
              }),
            ),
            SizedBox(
              width: 230,
              child: TextField(
                decoration: const InputDecoration(hintText: 'Buscar No. o cliente', prefixIcon: Icon(Icons.search, size: 18)),
                onChanged: (v) => setState(() {
                  _buscar = v.trim().toLowerCase();
                  _pagina = 0;
                }),
              ),
            ),
            if (e.veTodasLasSucursales)
              _Desplegable<String?>(
                valor: _sucursal,
                opciones: {null: 'Todas las sucursales', for (final s in e.sucursales) s.id: s.nombre},
                onCambio: (v) => setState(() => _sucursal = v),
              ),
            if (u.rol != Rol.vendedor)
              _Desplegable<String?>(
                valor: _vendedor,
                opciones: {null: 'Todos los vendedores', for (final v in vendedores) v.id: v.nombreCompleto},
                onCambio: (v) => setState(() => _vendedor = v),
              ),
          ]),
          const SizedBox(height: 14),
          Tarjeta(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Tabla(
                columnas: angosto
                    ? const ['No.', 'Cliente', 'Total', 'Estado']
                    : const ['No.', 'Fecha', 'Cliente', 'Atendido por', 'Total', 'Estado', 'Acciones'],
                flex: angosto ? const [3, 4, 3, 3] : const [3, 2, 4, 3, 2, 3, 4],
                derecha: angosto ? const {2} : const {4},
                vacio: 'No hay cotizaciones con este filtro',
                filas: [
                  for (final c in visibles)
                    angosto
                        ? [
                            Text(c.numero, style: textoCodigo),
                            Text(c.clienteNombre, overflow: TextOverflow.ellipsis),
                            Text(dinero(c.total), style: textoNegrita),
                            Padding(padding: EdgeInsets.zero, child: Chip2.estado(c.estado)),
                          ]
                        : [
                            Text(c.numero, style: textoCodigo),
                            Text(fecha(c.fecha), style: textoGris),
                            Text(c.clienteNombre, overflow: TextOverflow.ellipsis),
                            Text(c.atendidoPor, overflow: TextOverflow.ellipsis),
                            Text(dinero(c.total), style: textoNegrita),
                            Padding(padding: EdgeInsets.zero, child: Chip2.estado(c.estado)),
                            _Acciones(c),
                          ],
                ],
                onTap: (i) => mostrarDetalleCotizacion(context, visibles[i]),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Text('Mostrando ${visibles.length} de ${lista.length}', style: textoGris),
                const Spacer(),
                IconButton(onPressed: pagina > 0 ? () => setState(() => _pagina = pagina - 1) : null, icon: const Icon(Icons.chevron_left)),
                Text('${pagina + 1} / $paginas', style: textoGris),
                IconButton(onPressed: pagina < paginas - 1 ? () => setState(() => _pagina = pagina + 1) : null, icon: const Icon(Icons.chevron_right)),
              ]),
            ]),
          ),
        ]),
      );
    });
  }
}

class _Desplegable<T> extends StatelessWidget {
  const _Desplegable({required this.valor, required this.opciones, required this.onCambio});
  final T valor;
  final Map<T, String> opciones;
  final ValueChanged<T> onCambio;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Marca.linea)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: valor,
            isDense: true,
            style: const TextStyle(fontSize: 12.5, color: Marca.navy),
            items: [for (final e in opciones.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
            onChanged: (v) => onCambio(v as T),
          ),
        ),
      );
}

class _Acciones extends StatelessWidget {
  const _Acciones(this.c);
  final Cotizacion c;

  @override
  Widget build(BuildContext context) {
    Widget b(IconData i, String t, VoidCallback f, {Color color = Marca.navy}) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: OutlinedButton.icon(
            onPressed: f,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              minimumSize: Size.zero,
              side: const BorderSide(color: Marca.linea),
              foregroundColor: color,
              textStyle: const TextStyle(fontSize: 12),
            ),
            icon: Icon(i, size: 15),
            label: Text(t),
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      b(Icons.picture_as_pdf_outlined, 'PDF', () => verPdf(context, c)),
      b(Icons.chat_outlined, 'WhatsApp', () => enviarWhatsApp(context, c), color: Marca.whatsapp),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Acciones compartidas
// ---------------------------------------------------------------------------

Future<void> verPdf(BuildContext context, Cotizacion c) async {
  final e = context.read<AppEstado>();
  final suc = e.sucursal(c.sucursalId);
  await showDialog(
    context: context,
    builder: (_) => Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: SizedBox(
        width: 900,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
            child: Row(children: [
              Text('Cotización ${c.numero}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const Spacer(),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ]),
          ),
          Expanded(
            child: PdfPreview(
              build: (_) => generarCotizacionPdf(c: c, empresa: e.empresa, sucursal: suc),
              pdfFileName: '${c.numero}.pdf',
              canChangeOrientation: false,
              canChangePageFormat: false,
              canDebug: false,
              allowSharing: true,
              allowPrinting: true,
            ),
          ),
        ]),
      ),
    ),
  );
}

Future<void> enviarWhatsApp(BuildContext context, Cotizacion c) async {
  final e = context.read<AppEstado>();
  final suc = e.sucursal(c.sucursalId);
  final digitos = c.clienteTelefono.replaceAll(RegExp(r'[^0-9]'), '');
  final numero = digitos.length == 8 ? '503$digitos' : digitos;
  final texto = 'Hola ${c.clienteNombre}, le saludamos de ${e.empresa.nombre} (${suc.nombre}). '
      'Le compartimos su cotización ${c.numero} por un total de ${dinero(c.total)} (IVA incluido). '
      'Quedamos a sus órdenes. Atentamente, ${c.atendidoPor}.';
  final url = Uri.parse('https://wa.me/$numero?text=${Uri.encodeComponent(texto)}');
  final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) avisar(context, 'No se pudo abrir WhatsApp', error: true);
}

Future<void> mostrarDetalleCotizacion(BuildContext context, Cotizacion c) async {
  await showDialog(context: context, builder: (_) => _DetalleCotizacion(c));
}

class _DetalleCotizacion extends StatelessWidget {
  const _DetalleCotizacion(this.c);
  final Cotizacion c;

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AppEstado>();
    final suc = e.sucursal(c.sucursalId);
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Text(c.numero, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Marca.azul)),
              const SizedBox(width: 12),
              Chip2.estado(c.estado),
              const Spacer(),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ]),
            const SizedBox(height: 4),
            Text('${fecha(c.fecha)} ${hora(c.fecha)} · ${suc.nombre} · Atendido por ${c.atendidoPor}', style: textoGris),
            const SizedBox(height: 4),
            Text('Cliente: ${c.clienteNombre}${c.clienteTelefono.isEmpty ? '' : ' · ${c.clienteTelefono}'}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Tabla(
                  columnas: const ['Código', 'Producto', 'Cantidad', 'Precio', 'Total'],
                  flex: const [2, 7, 3, 2, 2],
                  derecha: const {2, 3, 4},
                  filas: [
                    for (final l in c.lineas)
                      [
                        Text(l.codigo, style: textoCodigo),
                        Text(l.descripcion + (l.lote == null ? '' : ' · Lote ${l.lote}'), overflow: TextOverflow.ellipsis),
                        Text(l.cajas != null ? '${l.cajas} cj · ${num2(l.cantidad)} m²' : '${numeroEntero(l.cantidad)} ${l.unidad.plural}'),
                        Text(dinero(l.precio)),
                        Text(dinero(l.total), style: textoNegrita),
                      ]
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Text(montoEnLetras(c.total), style: textoGris)),
              const Text('Total  ', style: TextStyle(fontWeight: FontWeight.w700)),
              Text(dinero(c.total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Marca.azul)),
            ]),
            const Divider(height: 28),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              const Text('Cambiar estado:', style: textoGris),
              for (final s in EstadoCotizacion.values)
                ChoiceChip(
                  label: Text(s.nombre),
                  selected: c.estado == s,
                  onSelected: (_) => e.cambiarEstado(c, s),
                ),
            ]),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              OutlinedButton.icon(
                onPressed: () => verPdf(context, c),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('Ver PDF'),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: () => enviarWhatsApp(context, c),
                style: ElevatedButton.styleFrom(backgroundColor: Marca.whatsapp),
                icon: const Icon(Icons.chat_outlined, size: 18),
                label: const Text('Enviar por WhatsApp'),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}
