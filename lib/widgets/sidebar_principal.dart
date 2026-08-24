import 'package:flutter/material.dart';

import '../utils/sesion_actual.dart';
import '../utils/tema_controlador.dart';

import 'centro_notificaciones.dart';

class _ItemMenu {
  final IconData icono;
  final String etiqueta;
  final VoidCallback onTap;

  _ItemMenu({required this.icono, required this.etiqueta, required this.onTap});
}

class _SeccionMenu {
  final String titulo;
  final List<_ItemMenu> items;

  _SeccionMenu({required this.titulo, required this.items});
}

/// Menú lateral fijo (siempre visible), agrupado por secciones, que
/// reemplaza el Drawer deslizable del dashboard.
class SidebarPrincipal extends StatelessWidget {
  final String logoUrl;
  final VoidCallback onDashboard;
  final VoidCallback onClientes;
  final VoidCallback onProductos;
  final VoidCallback onEmpleados;
  final VoidCallback onProyectos;
  final VoidCallback onGastos;
  final VoidCallback onDeudas;
  final VoidCallback onCotizaciones;
  final VoidCallback onFacturas;
  final VoidCallback onReportes;
  final VoidCallback onRespaldo;
  final VoidCallback onConfiguracion;
  final VoidCallback onUsuarios;
  final VoidCallback onAuditoria;
  final VoidCallback onCerrarSesion;

  const SidebarPrincipal({
    super.key,
    required this.logoUrl,
    required this.onDashboard,
    required this.onClientes,
    required this.onProductos,
    required this.onEmpleados,
    required this.onProyectos,
    required this.onGastos,
    required this.onDeudas,
    required this.onCotizaciones,
    required this.onFacturas,
    required this.onReportes,
    required this.onRespaldo,
    required this.onConfiguracion,
    required this.onUsuarios,
    required this.onAuditoria,
    required this.onCerrarSesion,
  });

  @override
  Widget build(BuildContext context) {
    final secciones = [
      _SeccionMenu(
        titulo: "Principal",
        items: [
          _ItemMenu(
            icono: Icons.dashboard,
            etiqueta: "Dashboard",
            onTap: onDashboard,
          ),
          _ItemMenu(
            icono: Icons.home_work,
            etiqueta: "Proyectos",
            onTap: onProyectos,
          ),
          _ItemMenu(
            icono: Icons.people,
            etiqueta: "Clientes",
            onTap: onClientes,
          ),
          _ItemMenu(
            icono: Icons.description,
            etiqueta: "Cotizaciones",
            onTap: onCotizaciones,
          ),
        ],
      ),
      _SeccionMenu(
        titulo: "Finanzas",
        items: [
          _ItemMenu(
            icono: Icons.receipt_long,
            etiqueta: "Facturas",
            onTap: onFacturas,
          ),
          _ItemMenu(
            icono: Icons.attach_money,
            etiqueta: "Gastos",
            onTap: onGastos,
          ),
          _ItemMenu(
            icono: Icons.money_off,
            etiqueta: "Deudas",
            onTap: onDeudas,
          ),
          _ItemMenu(
            icono: Icons.inventory_2,
            etiqueta: "Productos",
            onTap: onProductos,
          ),
        ],
      ),
      _SeccionMenu(
        titulo: "Recursos Humanos",
        items: [
          _ItemMenu(
            icono: Icons.engineering,
            etiqueta: "Empleados",
            onTap: onEmpleados,
          ),
        ],
      ),
      _SeccionMenu(
        titulo: "Reportes & Admin",
        items: [
          _ItemMenu(
            icono: Icons.bar_chart,
            etiqueta: "Reportes",
            onTap: onReportes,
          ),
          if (SesionActual.esAdmin) ...[
            _ItemMenu(
              icono: Icons.backup,
              etiqueta: "Respaldo",
              onTap: onRespaldo,
            ),
            _ItemMenu(
              icono: Icons.settings,
              etiqueta: "Configuración",
              onTap: onConfiguracion,
            ),
            _ItemMenu(
              icono: Icons.manage_accounts,
              etiqueta: "Usuarios",
              onTap: onUsuarios,
            ),
            _ItemMenu(
              icono: Icons.history_edu,
              etiqueta: "Auditoría",
              onTap: onAuditoria,
            ),
          ],
        ],
      ),
    ];

    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final colorFondo = esOscuro ? const Color(0xff1E293B) : Colors.white;
    final colorBorde = esOscuro
        ? const Color(0xff334155)
        : const Color(0xffE2E8F0);
    final colorTextoPrincipal = esOscuro
        ? Colors.white
        : const Color(0xff0F172A);
    final colorTextoSecundario = esOscuro
        ? const Color(0xff94A3B8)
        : const Color(0xff64748B);
    final colorTituloSeccion = esOscuro
        ? const Color(0xff475569)
        : const Color(0xffCBD5E1);

    return Container(
      width: 240,
      height: double.infinity,
      decoration: BoxDecoration(
        color: colorFondo,
        border: Border(right: BorderSide(color: colorBorde)),
      ),
      child: Column(
        children: [
          // Logo
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colorBorde)),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: logoUrl.isEmpty
                      ? Image.asset(
                          "assets/images/logo.png",
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                        )
                      : Image.network(
                          logoUrl,
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Image.asset(
                            "assets/images/logo.png",
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "VILLEDA",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: colorTextoSecundario,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        "Constructions",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: colorTextoPrincipal,
                        ),
                      ),
                    ],
                  ),
                ),
                CentroNotificaciones(colorIcono: colorTextoSecundario),
                IconButton(
                  tooltip: esOscuro ? "Modo claro" : "Modo oscuro",
                  onPressed: TemaControlador.alternar,
                  icon: Icon(
                    esOscuro ? Icons.light_mode : Icons.dark_mode,
                    size: 18,
                    color: colorTextoSecundario,
                  ),
                ),
              ],
            ),
          ),

          // Nav
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              children: [
                for (final seccion in secciones) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
                    child: Text(
                      seccion.titulo.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: colorTituloSeccion,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  for (final item in seccion.items)
                    _BotonMenu(
                      icono: item.icono,
                      etiqueta: item.etiqueta,
                      onTap: item.onTap,
                      esOscuro: esOscuro,
                    ),
                ],
              ],
            ),
          ),

          // Cerrar sesión
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colorBorde)),
            ),
            child: _BotonMenu(
              icono: Icons.logout,
              etiqueta: "Cerrar sesión",
              onTap: onCerrarSesion,
              esOscuro: esOscuro,
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonMenu extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final VoidCallback onTap;
  final bool esOscuro;

  const _BotonMenu({
    required this.icono,
    required this.etiqueta,
    required this.onTap,
    required this.esOscuro,
  });

  @override
  Widget build(BuildContext context) {
    final colorIcono = esOscuro
        ? const Color(0xff94A3B8)
        : const Color(0xff64748B);
    final colorTexto = esOscuro
        ? const Color(0xffE2E8F0)
        : const Color(0xff334155);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            children: [
              Icon(icono, size: 18, color: colorIcono),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  etiqueta,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: colorTexto,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
