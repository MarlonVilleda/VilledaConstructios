import 'package:flutter/material.dart';

import '../modelos.dart';
import '../tema.dart';

/// Tarjeta blanca con borde, la base de casi todas las pantallas.
class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, this.titulo, this.accion, required this.child, this.padding, this.bordeSuperior});

  final String? titulo;
  final Widget? accion;
  final Widget child;
  final EdgeInsets? padding;
  final Color? bordeSuperior;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Marca.linea),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: bordeSuperior == null
            ? null
            : BoxDecoration(border: Border(top: BorderSide(color: bordeSuperior!, width: 3))),
        padding: padding ?? const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (titulo != null) ...[
              Row(children: [
                Expanded(child: Text(titulo!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5))),
                ?accion,
              ]),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class Kpi extends StatelessWidget {
  const Kpi({super.key, required this.titulo, required this.valor, this.detalle, this.color = Marca.azul, this.detalleMalo = false});

  final String titulo;
  final String valor;
  final String? detalle;
  final Color color;
  final bool detalleMalo;

  @override
  Widget build(BuildContext context) {
    return Tarjeta(
      bordeSuperior: color,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo, style: const TextStyle(color: Marca.gris, fontSize: 12.5)),
        const SizedBox(height: 6),
        Text(valor, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        if (detalle != null) ...[
          const SizedBox(height: 4),
          Text(detalle!,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: detalleMalo ? Marca.rojo : Marca.verde)),
        ],
      ]),
    );
  }
}

/// Etiqueta redondeada de colores (estados).
class Chip2 extends StatelessWidget {
  const Chip2(this.texto, {super.key, required this.fondo, required this.color});

  final String texto;
  final Color fondo;
  final Color color;

  factory Chip2.estado(EstadoCotizacion e) => switch (e) {
        EstadoCotizacion.pendiente => Chip2(e.nombre, fondo: Marca.ambarClaro, color: Marca.ambar),
        EstadoCotizacion.seguimiento => Chip2(e.nombre, fondo: Marca.azulClaro, color: Marca.azul),
        EstadoCotizacion.vendida => Chip2(e.nombre, fondo: Marca.verdeClaro, color: Marca.verde),
        EstadoCotizacion.noCompro => Chip2(e.nombre, fondo: Marca.rojoClaro, color: Marca.rojo),
      };

  factory Chip2.entrega(EstadoEntrega e) => switch (e) {
        EstadoEntrega.porPreparar => Chip2(e.nombre, fondo: Marca.ambarClaro, color: Marca.ambar),
        EstadoEntrega.listo => Chip2(e.nombre, fondo: Marca.azulClaro, color: Marca.azul),
        EstadoEntrega.enRuta => Chip2(e.nombre, fondo: Marca.azulClaro, color: Marca.azul),
        EstadoEntrega.entregado => Chip2(e.nombre, fondo: Marca.verdeClaro, color: Marca.verde),
      };

  factory Chip2.rol(Rol r) => switch (r) {
        Rol.administrador => Chip2(r.nombre, fondo: Marca.navy, color: Marca.amarillo),
        Rol.ingeniero => Chip2(r.nombre, fondo: Marca.azulClaro, color: Marca.azul),
        Rol.vendedor => Chip2(r.nombre, fondo: Marca.verdeClaro, color: Marca.verde),
        Rol.bodega => Chip2(r.nombre, fondo: Marca.ambarClaro, color: Marca.ambar),
        Rol.repartidor => Chip2(r.nombre, fondo: const Color(0xFFF3E8FF), color: const Color(0xFF7E22CE)),
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(20)),
      child: Text(texto, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
    );
  }
}

/// Botones de filtro tipo "pastilla".
class Filtros<T> extends StatelessWidget {
  const Filtros({super.key, required this.opciones, required this.valor, required this.onCambio});

  final Map<T, String> opciones;
  final T valor;
  final ValueChanged<T> onCambio;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final e in opciones.entries)
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => onCambio(e.key),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
              color: e.key == valor ? Marca.navy : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: e.key == valor ? Marca.navy : Marca.linea),
            ),
            child: Text(e.value,
                style: TextStyle(fontSize: 12.5, color: e.key == valor ? Colors.white : Marca.navy, fontWeight: FontWeight.w500)),
          ),
        ),
    ]);
  }
}

/// Encabezado de tabla.
class Th extends StatelessWidget {
  const Th(this.texto, {super.key, this.derecha = false});
  final String texto;
  final bool derecha;

  @override
  Widget build(BuildContext context) => Text(texto.toUpperCase(),
      textAlign: derecha ? TextAlign.right : TextAlign.left,
      style: const TextStyle(fontSize: 10.5, letterSpacing: 1, color: Marca.gris, fontWeight: FontWeight.w700));
}

/// Tabla simple con columnas de ancho flexible.
class Tabla extends StatelessWidget {
  const Tabla({super.key, required this.columnas, required this.filas, this.flex, this.derecha = const {}, this.onTap, this.vacio = 'Sin registros'});

  final List<String> columnas;
  final List<List<Widget>> filas;
  final List<int>? flex;
  final Set<int> derecha;
  final void Function(int)? onTap;
  final String vacio;

  @override
  Widget build(BuildContext context) {
    Widget fila(List<Widget> celdas, {bool header = false, int? i}) {
      final contenido = Padding(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: header ? 8 : 10),
        child: Row(children: [
          for (var c = 0; c < celdas.length; c++)
            Expanded(
              flex: flex?[c] ?? 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Align(alignment: derecha.contains(c) ? Alignment.centerRight : Alignment.centerLeft, child: celdas[c]),
              ),
            ),
        ]),
      );
      return DecoratedBox(
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Marca.linea))),
        child: (onTap != null && i != null) ? InkWell(onTap: () => onTap!(i), child: contenido) : contenido,
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      fila([for (var c = 0; c < columnas.length; c++) Th(columnas[c], derecha: derecha.contains(c))], header: true),
      if (filas.isEmpty)
        Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(vacio, style: const TextStyle(color: Marca.gris)))),
      for (var i = 0; i < filas.length; i++) fila(filas[i], i: i),
    ]);
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.texto, {super.key, this.size = 34, this.fondo = Marca.amarillo, this.color = Marca.navy});
  final String texto;
  final double size;
  final Color fondo;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: fondo, shape: BoxShape.circle),
        child: Text(texto, style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: size * 0.38)),
      );
}

class Muestra extends StatelessWidget {
  const Muestra(this.color, {super.key, this.size = 40});
  final int color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Marca.linea),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(color), Color.lerp(Color(color), Colors.black, 0.12)!],
          ),
        ),
      );
}

const textoGris = TextStyle(color: Marca.gris, fontSize: 12);
const textoCodigo = TextStyle(color: Marca.azul, fontWeight: FontWeight.w700);
const textoNegrita = TextStyle(fontWeight: FontWeight.w700);

void avisar(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(texto),
    backgroundColor: error ? Marca.rojo : Marca.navy,
    behavior: SnackBarBehavior.floating,
    width: 420,
  ));
}
