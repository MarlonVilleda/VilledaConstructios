import 'dart:async';

import 'package:flutter/material.dart';

import 'configuracion.dart';
import 'auditoria.dart';
import 'busqueda_global.dart';
import 'clientes.dart';
import 'productos.dart';
import 'empleados.dart';
import 'proyectos.dart';
import 'gastos.dart';
import 'deudas.dart';
import 'alquileres.dart';
import 'por_cobrar.dart';
import 'cotizaciones.dart';
import 'facturas.dart';
import 'database.dart';
import 'reports/reportes_page.dart';
import 'backup/backup_page.dart';
import 'backup/respaldo_automatico.dart';
import 'gestion_usuarios.dart';
import 'login.dart';
import 'utils/cola_sincronizacion.dart';
import 'utils/inactividad_controlador.dart';
import 'utils/sesion_actual.dart';
import 'utils/tema_controlador.dart';
import 'widgets/centro_notificaciones.dart';
import 'widgets/grafica_ingresos_gastos.dart';
import 'widgets/sidebar_principal.dart';
import 'widgets/tarjeta_balance_proyectos.dart';
import 'widgets/tarjeta_iva.dart';
import 'widgets/tarjeta_stock_bajo.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  /// Debajo de este ancho, el menú lateral fijo (240px) ya no cabe
  /// junto al contenido (celular, tablet en vertical) y pasa a ser un
  /// Drawer deslizable en vez de estar siempre visible.
  static const double _anchoMovil = 900;

  bool cargando = true;

  Timer? _temporizadorSincronizacion;

  int clientes = 0;
  int productos = 0;
  int empleados = 0;
  int proyectos = 0;
  int cotizaciones = 0;
  int facturas = 0;

  double ingresos = 0;
  double gastos = 0;
  double utilidad = 0;

  List<Map<String, dynamic>> movimientos = [];

  String logoUrl = "";

  @override
  void initState() {
    super.initState();
    cargarDashboard();

    // Respaldo automático: se ejecuta solo (mejor esfuerzo, sin
    // bloquear la carga del dashboard) y solo para admin, ya que
    // Respaldo es una sección de administrador.
    if (SesionActual.esAdmin) {
      RespaldoAutomatico.ejecutarSiCorresponde();
    }

    // Modo offline: intenta subir lo que haya quedado pendiente (por
    // ejemplo, gastos registrados sin conexión) cada vez que se abre
    // el dashboard, y de ahí en adelante cada cierto tiempo mientras
    // la app siga abierta.
    WidgetsBinding.instance.addObserver(this);
    ColaSincronizacion.actualizarContador();
    ColaSincronizacion.sincronizar();
    _temporizadorSincronizacion = Timer.periodic(
      const Duration(seconds: 30),
      (_) => ColaSincronizacion.sincronizar(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ColaSincronizacion.sincronizar();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _temporizadorSincronizacion?.cancel();
    super.dispose();
  }

  Future<void> cargarDashboard() async {
    setState(() {
      cargando = true;
    });

    try {
      final configuracion = await DatabaseService.obtenerConfiguracion();
      logoUrl = (configuracion?["logo"] ?? "").toString();

      clientes = await DatabaseService.contar("clientes");

      productos = await DatabaseService.contar("productos");

      empleados = await DatabaseService.contar("empleados");

      proyectos = await DatabaseService.contar("proyectos");

      cotizaciones = await DatabaseService.contar("cotizaciones");

      facturas = await DatabaseService.contar("facturas");

      ingresos = await DatabaseService.sumar("facturas", "total");

      gastos = await DatabaseService.sumar("gastos", "monto");

      utilidad = ingresos - gastos;

      movimientos = await DatabaseService.obtenerFacturas();
    } catch (e) {
      debugPrint(e.toString());
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  void abrirPagina(Widget pagina) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => pagina)).then((
      _,
    ) {
      cargarDashboard();
    });
  }

  void cerrarSesion() {
    InactividadControlador.detener();

    SesionActual.usuario = "";
    SesionActual.rol = "empleado";
    SesionActual.modoOffline = false;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final esOscuro = Theme.of(context).brightness == Brightness.dark;
    final anchoPantalla = MediaQuery.of(context).size.width;
    final esMovil = anchoPantalla < _anchoMovil;

    final sidebar = SidebarPrincipal(
      logoUrl: logoUrl,
      onDashboard: () {
        if (esMovil) Navigator.pop(context);
      },
      onClientes: () => abrirPagina(const ClientesPage()),
      onProductos: () => abrirPagina(const ProductosPage()),
      onEmpleados: () => abrirPagina(const EmpleadosPage()),
      onProyectos: () => abrirPagina(const ProyectosPage()),
      onGastos: () => abrirPagina(const GastosPage()),
      onDeudas: () => abrirPagina(const DeudasPage()),
      onAlquileres: () => abrirPagina(const AlquileresPage()),
      onPorCobrar: () => abrirPagina(const PorCobrarPage()),
      onCotizaciones: () => abrirPagina(const CotizacionesPage()),
      onFacturas: () => abrirPagina(const FacturasPage()),
      onReportes: () => abrirPagina(const ReportesPage()),
      onRespaldo: () => abrirPagina(const BackupPage()),
      onConfiguracion: () => abrirPagina(const ConfiguracionPage()),
      onUsuarios: () => abrirPagina(const GestionUsuariosPage()),
      onAuditoria: () => abrirPagina(const AuditoriaPage()),
      onCerrarSesion: cerrarSesion,
    );

    final columnaContenido = Column(
      children: [
        // Barra superior (antes AppBar).
        Container(
          height: 64,
          padding: EdgeInsets.symmetric(horizontal: esMovil ? 10 : 24),
          decoration: BoxDecoration(
            color: esOscuro ? const Color(0xff1E293B) : Colors.white,
            border: Border(
              bottom: BorderSide(
                color: esOscuro
                    ? const Color(0xff334155)
                    : const Color(0xffE2E8F0),
              ),
            ),
          ),
          child: Row(
            children: [
              if (esMovil)
                IconButton(
                  tooltip: "Menú",
                  icon: Icon(
                    Icons.menu,
                    color: esOscuro
                        ? const Color(0xff94A3B8)
                        : const Color(0xff64748B),
                  ),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                )
              else
                const SizedBox(width: 14),
              if (!esMovil)
                Text(
                  "VilledaConstructions ERP",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: esOscuro ? Colors.white : const Color(0xff0F172A),
                  ),
                ),
              if (SesionActual.modoOffline) ...[
                        const SizedBox(width: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.cloud_off,
                                size: 14,
                                color: Colors.orange,
                              ),
                              SizedBox(width: 5),
                              Text(
                                "Modo sin conexión",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(width: 14),
                      ValueListenableBuilder<int>(
                        valueListenable: ColaSincronizacion.pendientes,
                        builder: (context, pendientes, _) {
                          if (pendientes == 0) return const SizedBox.shrink();

                          return InkWell(
                            onTap: () async {
                              await ColaSincronizacion.sincronizar();
                              await ColaSincronizacion.actualizarContador();
                              cargarDashboard();
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.sync,
                                    size: 14,
                                    color: Colors.blue,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    "$pendientes pendiente(s)",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const Spacer(),
                      CentroNotificaciones(
                        colorIcono: esOscuro
                            ? const Color(0xff94A3B8)
                            : const Color(0xff64748B),
                      ),
                      IconButton(
                        tooltip: "Búsqueda Global",
                        icon: Icon(
                          Icons.search,
                          color: esOscuro
                              ? const Color(0xff94A3B8)
                              : const Color(0xff64748B),
                        ),
                        onPressed: () =>
                            abrirPagina(const BusquedaGlobalPage()),
                      ),
                      IconButton(
                        tooltip: "Actualizar",
                        icon: Icon(
                          Icons.refresh,
                          color: esOscuro
                              ? const Color(0xff94A3B8)
                              : const Color(0xff64748B),
                        ),
                        onPressed: cargarDashboard,
                      ),
                      IconButton(
                        tooltip: esOscuro ? "Modo claro" : "Modo oscuro",
                        onPressed: TemaControlador.alternar,
                        icon: Icon(
                          esOscuro ? Icons.light_mode : Icons.dark_mode,
                          color: esOscuro
                              ? const Color(0xff94A3B8)
                              : const Color(0xff64748B),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: cargando
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                          onRefresh: cargarDashboard,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),

                            padding: const EdgeInsets.all(20),

                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,

                              children: [
                                const Text(
                                  "Bienvenido Marlon 👋",

                                  style: TextStyle(
                                    fontSize: 30,

                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 5),

                                const Text(
                                  "Resumen general de VilledaConstructions",

                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 16,
                                  ),
                                ),

                                const SizedBox(height: 30),

                                Wrap(
                                  spacing: 20,

                                  runSpacing: 20,

                                  children: [
                                    _card(
                                      "Clientes",

                                      clientes.toString(),

                                      Icons.people,

                                      Colors.blue,
                                    ),

                                    _card(
                                      "Productos",

                                      productos.toString(),

                                      Icons.inventory,

                                      Colors.orange,
                                    ),

                                    _card(
                                      "Empleados",

                                      empleados.toString(),

                                      Icons.engineering,

                                      Colors.teal,
                                    ),

                                    _card(
                                      "Proyectos",

                                      proyectos.toString(),

                                      Icons.home_work,

                                      Colors.purple,
                                    ),

                                    _card(
                                      "Cotizaciones",

                                      cotizaciones.toString(),

                                      Icons.description,

                                      Colors.green,
                                    ),

                                    _card(
                                      "Facturas",

                                      facturas.toString(),

                                      Icons.receipt_long,

                                      Colors.red,
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 35),

                                const Text(
                                  "Resumen Financiero",

                                  style: TextStyle(
                                    fontSize: 24,

                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 20),

                                Wrap(
                                  spacing: 20,

                                  runSpacing: 20,

                                  children: [
                                    SizedBox(
                                      width: 260,

                                      child: _moneyCard(
                                        "Ingresos",

                                        "\$${ingresos.toStringAsFixed(2)}",

                                        Colors.green,
                                      ),
                                    ),

                                    SizedBox(
                                      width: 260,

                                      child: _moneyCard(
                                        "Gastos",

                                        "\$${gastos.toStringAsFixed(2)}",

                                        Colors.red,
                                      ),
                                    ),

                                    SizedBox(
                                      width: 260,

                                      child: _moneyCard(
                                        "Utilidad",

                                        "\$${utilidad.toStringAsFixed(2)}",

                                        utilidad >= 0
                                            ? Colors.blue
                                            : Colors.red,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 35),

                                const GraficaIngresosGastos(),

                                const SizedBox(height: 20),

                                const TarjetaBalanceProyectos(),

                                const SizedBox(height: 20),

                                const TarjetaIva(),

                                const SizedBox(height: 20),

                                const TarjetaStockBajo(),

                                const SizedBox(height: 35),
                                const Text(
                                  "Últimos Movimientos",

                                  style: TextStyle(
                                    fontSize: 24,

                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 20),

                                Card(
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                    side: const BorderSide(
                                      color: Color(0xffE2E8F0),
                                    ),
                                  ),

                                  child: Padding(
                                    padding: const EdgeInsets.all(20),

                                    child: Column(
                                      children: [
                                        if (movimientos.isEmpty)
                                          SizedBox(
                                            height: 180,

                                            child: Center(
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,

                                                children: const [
                                                  Icon(
                                                    Icons.inbox,

                                                    size: 60,

                                                    color: Colors.grey,
                                                  ),

                                                  SizedBox(height: 15),

                                                  Text(
                                                    "No existen movimientos",

                                                    style: TextStyle(
                                                      fontSize: 18,

                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          )
                                        else
                                          ListView.separated(
                                            shrinkWrap: true,

                                            physics:
                                                const NeverScrollableScrollPhysics(),

                                            itemCount: movimientos.length > 8
                                                ? 8
                                                : movimientos.length,

                                            separatorBuilder: (_, __) =>
                                                const Divider(),

                                            itemBuilder: (context, index) {
                                              final factura =
                                                  movimientos[index];

                                              return ListTile(
                                                leading: CircleAvatar(
                                                  backgroundColor:
                                                      Colors.green.shade100,

                                                  child: const Icon(
                                                    Icons.receipt_long,

                                                    color: Colors.green,
                                                  ),
                                                ),

                                                title: Text(
                                                  factura["numero"]
                                                          ?.toString() ??
                                                      "Factura",

                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),

                                                subtitle: Text(
                                                  factura["fecha"]
                                                          ?.toString() ??
                                                      "",
                                                ),

                                                trailing: Text(
                                                  "\$${(factura["total"] ?? 0).toString()}",

                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,

                                                    color: Colors.green,

                                                    fontSize: 16,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 30),

                                const Text(
                                  "Accesos Rápidos",

                                  style: TextStyle(
                                    fontSize: 24,

                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 20),

                                Wrap(
                                  spacing: 15,

                                  runSpacing: 15,

                                  children: [
                                    FilledButton.icon(
                                      onPressed: () {
                                        abrirPagina(const ClientesPage());
                                      },

                                      icon: const Icon(Icons.people),

                                      label: const Text("Clientes"),
                                    ),

                                    FilledButton.icon(
                                      onPressed: () {
                                        abrirPagina(const ProductosPage());
                                      },

                                      icon: const Icon(Icons.inventory),

                                      label: const Text("Productos"),
                                    ),

                                    FilledButton.icon(
                                      onPressed: () {
                                        abrirPagina(const CotizacionesPage());
                                      },

                                      icon: const Icon(Icons.description),

                                      label: const Text("Cotizaciones"),
                                    ),

                                    FilledButton.icon(
                                      onPressed: () {
                                        abrirPagina(const FacturasPage());
                                      },

                                      icon: const Icon(Icons.receipt_long),

                                      label: const Text("Facturas"),
                                    ),

                                    FilledButton.icon(
                                      onPressed: () {
                                        abrirPagina(const ReportesPage());
                                      },

                                      icon: const Icon(Icons.bar_chart),

                                      label: const Text("Reportes"),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 30),
                                const Divider(height: 40),

                                Card(
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(15),
                                    side: const BorderSide(
                                      color: Color(0xffE2E8F0),
                                    ),
                                  ),

                                  child: Padding(
                                    padding: const EdgeInsets.all(20),

                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,

                                      children: [
                                        const Text(
                                          "Estado del Sistema",

                                          style: TextStyle(
                                            fontSize: 22,

                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),

                                        const SizedBox(height: 20),

                                        Row(
                                          children: [
                                            Expanded(
                                              child: ListTile(
                                                leading: const CircleAvatar(
                                                  backgroundColor: Colors.green,

                                                  child: Icon(
                                                    Icons.cloud_done,

                                                    color: Colors.white,
                                                  ),
                                                ),

                                                title: const Text("Supabase"),

                                                subtitle: const Text(
                                                  "Conectado",
                                                ),
                                              ),
                                            ),

                                            Expanded(
                                              child: ListTile(
                                                leading: const CircleAvatar(
                                                  backgroundColor: Colors.blue,

                                                  child: Icon(
                                                    Icons.storage,

                                                    color: Colors.white,
                                                  ),
                                                ),

                                                title: const Text(
                                                  "Base de Datos",
                                                ),

                                                subtitle: const Text(
                                                  "Operativa",
                                                ),
                                              ),
                                            ),

                                            Expanded(
                                              child: ListTile(
                                                onTap: () {
                                                  abrirPagina(
                                                    const BackupPage(),
                                                  );
                                                },

                                                leading: const CircleAvatar(
                                                  backgroundColor:
                                                      Colors.orange,

                                                  child: Icon(
                                                    Icons.backup,

                                                    color: Colors.white,
                                                  ),
                                                ),

                                                title: const Text("Respaldo"),

                                                subtitle: const Text(
                                                  "Disponible",
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 30),

                                Center(
                                  child: Text(
                                    "VilledaConstructions ERP v1.0",

                                    style: TextStyle(
                                      color: Colors.grey.shade600,

                                      fontSize: 14,
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ),
                ),
      ],
    );

    return Scaffold(
      key: _scaffoldKey,
      drawer: esMovil ? Drawer(child: sidebar) : null,
      body: esMovil
          ? columnaContenido
          : Row(
              children: [
                sidebar,
                Expanded(child: columnaContenido),
              ],
            ),
    );
  }

  //=========================================
  // TARJETA DASHBOARD
  //=========================================

  Widget _card(String titulo, String cantidad, IconData icono, Color color) {
    return SizedBox(
      width: 190,

      child: Card(
        elevation: 4,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),

        child: InkWell(
          borderRadius: BorderRadius.circular(18),

          onTap: () {},

          child: Padding(
            padding: const EdgeInsets.all(20),

            child: Column(
              children: [
                CircleAvatar(
                  radius: 30,

                  backgroundColor: color.withValues(alpha: 0.15),

                  child: Icon(icono, size: 34, color: color),
                ),

                const SizedBox(height: 15),

                Text(
                  cantidad,

                  style: const TextStyle(
                    fontSize: 30,

                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  titulo,

                  textAlign: TextAlign.center,

                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  //=========================================
  // TARJETA FINANCIERA
  //=========================================

  Widget _moneyCard(String titulo, String monto, Color color) {
    return Card(
      elevation: 4,

      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),

      child: Padding(
        padding: const EdgeInsets.all(22),

        child: Column(
          children: [
            CircleAvatar(
              radius: 28,

              backgroundColor: color.withValues(alpha: .15),

              child: Icon(Icons.attach_money, color: color, size: 30),
            ),

            const SizedBox(height: 15),

            Text(titulo, style: const TextStyle(fontSize: 18)),

            const SizedBox(height: 8),

            Text(
              monto,

              style: TextStyle(
                fontSize: 28,

                fontWeight: FontWeight.bold,

                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
