import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../estado.dart';
import '../modelos.dart';
import '../tema.dart';
import '../widgets/comunes.dart';
import 'catalogo.dart';
import 'clientes.dart';
import 'configuracion.dart';
import 'cotizaciones.dart';
import 'entregas.dart';
import 'inicio.dart';
import 'inventario.dart';
import 'nueva_cotizacion.dart';
import 'reportes.dart';
import 'roturas.dart';
import 'usuarios.dart';

class _ItemMenu {
  const _ItemMenu(this.seccion, this.titulo, this.icono, this.grupo);
  final Seccion seccion;
  final String titulo;
  final IconData icono;
  final String grupo;
}

const _menu = [
  _ItemMenu(Seccion.inicio, 'Inicio', Icons.home_outlined, 'VENTAS'),
  _ItemMenu(Seccion.cotizaciones, 'Cotizaciones', Icons.request_quote_outlined, 'VENTAS'),
  _ItemMenu(Seccion.clientes, 'Clientes', Icons.people_outline, 'VENTAS'),
  _ItemMenu(Seccion.catalogo, 'Catálogo', Icons.grid_view_outlined, 'PRODUCTOS'),
  _ItemMenu(Seccion.inventario, 'Inventario', Icons.inventory_2_outlined, 'PRODUCTOS'),
  _ItemMenu(Seccion.entregas, 'Entregas', Icons.local_shipping_outlined, 'OPERACIÓN'),
  _ItemMenu(Seccion.roturas, 'Roturas', Icons.report_problem_outlined, 'OPERACIÓN'),
  _ItemMenu(Seccion.reportes, 'Reportes', Icons.bar_chart_outlined, 'ADMINISTRACIÓN'),
  _ItemMenu(Seccion.usuarios, 'Usuarios', Icons.manage_accounts_outlined, 'ADMINISTRACIÓN'),
  _ItemMenu(Seccion.configuracion, 'Configuración', Icons.settings_outlined, 'ADMINISTRACIÓN'),
];

/// Navegación entre secciones, accesible desde cualquier pantalla.
class Navegacion extends InheritedWidget {
  const Navegacion({super.key, required this.ir, required this.nuevaCotizacion, required super.child});

  final void Function(Seccion) ir;
  final VoidCallback nuevaCotizacion;

  static Navegacion of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<Navegacion>()!;

  @override
  bool updateShouldNotify(Navegacion oldWidget) => false;
}

/// Estructura principal: menú lateral + barra superior + contenido.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  Seccion? _actual;
  bool _nueva = false;

  void _ir(Seccion s) => setState(() {
        _actual = s;
        _nueva = false;
      });

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<AppEstado>();
    final permitidas = estado.seccionesPermitidas;
    final actual = (_actual != null && permitidas.contains(_actual)) ? _actual! : permitidas.first;
    final ancho = MediaQuery.sizeOf(context).width;
    final movil = ancho < 900;
    final item = _menu.firstWhere((m) => m.seccion == actual);

    final contenido = _nueva
        ? NuevaCotizacion(onTerminar: () => setState(() => _nueva = false))
        : switch (actual) {
            Seccion.inicio => const Inicio(),
            Seccion.cotizaciones => const Cotizaciones(),
            Seccion.clientes => const Clientes(),
            Seccion.catalogo => const Catalogo(),
            Seccion.inventario => const Inventario(),
            Seccion.entregas => const Entregas(),
            Seccion.roturas => const Roturas(),
            Seccion.reportes => const Reportes(),
            Seccion.usuarios => const Usuarios(),
            Seccion.configuracion => const Configuracion(),
          };

    final puedeCotizar = permitidas.contains(Seccion.cotizaciones);
    final barra = _BarraSuperior(
      titulo: _nueva ? 'Nueva cotización' : item.titulo,
      ruta: _nueva ? 'Cotizaciones › Nueva' : item.grupo[0] + item.grupo.substring(1).toLowerCase(),
      movil: movil,
      accion: _nueva
          ? OutlinedButton(onPressed: () => setState(() => _nueva = false), child: const Text('Cancelar'))
          : (puedeCotizar && (actual == Seccion.inicio || actual == Seccion.cotizaciones))
              ? ElevatedButton.icon(
                  onPressed: () => setState(() => _nueva = true),
                  style: ElevatedButton.styleFrom(backgroundColor: Marca.amarillo, foregroundColor: Marca.navy),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(movil ? 'Cotizar' : 'Nueva cotización'),
                )
              : null,
    );

    final menu = _MenuLateral(
      actual: _nueva ? Seccion.cotizaciones : actual,
      permitidas: permitidas,
      onTap: (s) {
        _ir(s);
        if (movil) Navigator.of(context).maybePop();
      },
    );

    return Navegacion(
      ir: _ir,
      nuevaCotizacion: () => setState(() => _nueva = true),
      child: Scaffold(
        drawer: movil ? Drawer(width: 260, backgroundColor: Marca.navy, child: menu) : null,
        body: Row(children: [
          if (!movil) SizedBox(width: 240, child: menu),
          Expanded(
            child: Column(children: [
              barra,
              Expanded(child: KeyedSubtree(key: ValueKey('$actual$_nueva'), child: contenido)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _BarraSuperior extends StatelessWidget {
  const _BarraSuperior({required this.titulo, required this.ruta, required this.movil, this.accion});

  final String titulo;
  final String ruta;
  final bool movil;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<AppEstado>();
    final bajas = estado.productos.where((p) => estado.existenciaBaja(p.id, sucursalId: estado.veTodasLasSucursales ? null : estado.usuario!.sucursalId)).length;
    return Container(
      height: 64,
      padding: EdgeInsets.symmetric(horizontal: movil ? 8 : 26),
      decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Marca.linea))),
      child: Row(children: [
        if (movil)
          Builder(builder: (c) => IconButton(icon: const Icon(Icons.menu), onPressed: () => Scaffold.of(c).openDrawer())),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ruta, style: const TextStyle(color: Marca.gris, fontSize: 12)),
            Text(titulo, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
          ]),
        ),
        if (!movil) ...[
          SizedBox(
            width: 320,
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Buscar cliente, producto o cotización…',
                prefixIcon: Icon(Icons.search, size: 20),
                fillColor: Marca.fondo,
              ),
              onSubmitted: (q) => _buscar(context, q),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Tooltip(
          message: bajas == 0 ? 'Sin avisos' : '$bajas productos con existencias bajas',
          child: Stack(children: [
            IconButton(
              onPressed: () => avisar(context, bajas == 0 ? 'Sin avisos por ahora' : '$bajas productos con existencias bajas. Revisa Inventario.'),
              icon: const Icon(Icons.notifications_none),
            ),
            if (bajas > 0)
              const Positioned(right: 10, top: 10, child: CircleAvatar(radius: 4, backgroundColor: Color(0xFFE11D48))),
          ]),
        ),
        if (accion != null) ...[const SizedBox(width: 8), accion!],
      ]),
    );
  }

  void _buscar(BuildContext context, String q) {
    final estado = context.read<AppEstado>();
    final t = q.trim().toLowerCase();
    if (t.isEmpty) return;
    final cots = estado.cotizaciones
        .where((c) => estado.visible(c.sucursalId) && (c.numero.toLowerCase().contains(t) || c.clienteNombre.toLowerCase().contains(t)))
        .toList();
    final prods = estado.productos.where((p) => p.nombre.toLowerCase().contains(t) || p.codigo.contains(t)).toList();
    final clis = estado.clientes.where((c) => c.nombre.toLowerCase().contains(t) || c.telefono.contains(t)).toList();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Resultados para "$q"'),
        content: SizedBox(
          width: 520,
          child: ListView(shrinkWrap: true, children: [
            if (cots.isEmpty && prods.isEmpty && clis.isEmpty) const Text('No se encontró nada.'),
            if (clis.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Th('Clientes')),
            for (final c in clis) ListTile(dense: true, leading: const Icon(Icons.person_outline), title: Text(c.nombre), subtitle: Text(c.telefono)),
            if (cots.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Th('Cotizaciones')),
            for (final c in cots.take(10))
              ListTile(dense: true, leading: const Icon(Icons.request_quote_outlined), title: Text('${c.numero} · ${c.clienteNombre}'), trailing: Chip2.estado(c.estado)),
            if (prods.isNotEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Th('Productos')),
            for (final p in prods.take(10))
              ListTile(dense: true, leading: Muestra(p.colorMuestra, size: 28), title: Text(p.nombre), subtitle: Text('Código ${p.codigo}')),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar'))],
      ),
    );
  }
}

class _MenuLateral extends StatelessWidget {
  const _MenuLateral({required this.actual, required this.permitidas, required this.onTap});

  final Seccion actual;
  final List<Seccion> permitidas;
  final ValueChanged<Seccion> onTap;

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<AppEstado>();
    final u = estado.usuario!;
    final cotPendientes = estado.cotizaciones
        .where((c) => estado.visible(c.sucursalId) && c.estado == EstadoCotizacion.pendiente && (estado.rol != Rol.vendedor || c.usuarioId == u.id))
        .length;
    final hoy = DateTime.now();
    final entregasHoy = estado.entregas
        .where((e) => estado.visible(e.sucursalId) && e.estado != EstadoEntrega.entregado && e.fecha.day == hoy.day && e.fecha.month == hoy.month)
        .length;

    final widgets = <Widget>[];
    String? grupo;
    for (final m in _menu.where((m) => permitidas.contains(m.seccion))) {
      if (m.grupo != grupo) {
        grupo = m.grupo;
        widgets.add(Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 6),
          child: Text(grupo, style: const TextStyle(color: Marca.menuSeccion, fontSize: 10.5, letterSpacing: 2, fontWeight: FontWeight.w700)),
        ));
      }
      final on = m.seccion == actual;
      final badge = m.seccion == Seccion.cotizaciones ? cotPendientes : m.seccion == Seccion.entregas ? entregasHoy : 0;
      widgets.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Material(
          color: on ? Marca.azul : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => onTap(m.seccion),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: on
                  ? BoxDecoration(borderRadius: BorderRadius.circular(8), border: const Border(left: BorderSide(color: Marca.amarillo, width: 3)))
                  : null,
              child: Row(children: [
                Icon(m.icono, size: 19, color: on ? Colors.white : Marca.menuTexto),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(m.titulo,
                      style: TextStyle(color: on ? Colors.white : Marca.menuTexto, fontSize: 14, fontWeight: on ? FontWeight.w600 : FontWeight.w400)),
                ),
                if (badge > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(color: Marca.amarillo, borderRadius: BorderRadius.circular(10)),
                    child: Text('$badge', style: const TextStyle(color: Marca.navy, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
              ]),
            ),
          ),
        ),
      ));
    }

    final sucursalTxt = estado.veTodasLasSucursales && u.rol == Rol.administrador ? 'Todas las sucursales' : estado.miSucursal.nombre;

    return Container(
      color: Marca.navy,
      padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 18),
          child: Image.asset('assets/logo-blanco.png', height: 50, fit: BoxFit.contain, alignment: Alignment.centerLeft),
        ),
        const Divider(color: Color(0xFF22324F), height: 1),
        Expanded(child: ListView(padding: EdgeInsets.zero, children: widgets)),
        const Divider(color: Color(0xFF22324F), height: 1),
        const SizedBox(height: 12),
        Row(children: [
          Avatar(u.iniciales),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u.nombreCompleto, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13), overflow: TextOverflow.ellipsis),
              Text('${u.rol.nombre} · $sucursalTxt',
                  style: const TextStyle(color: Marca.menuTexto, fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
            ]),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => context.read<AppEstado>().cerrarSesion(),
            icon: const Icon(Icons.logout, color: Marca.menuTexto, size: 20),
          ),
        ]),
      ]),
    );
  }
}
