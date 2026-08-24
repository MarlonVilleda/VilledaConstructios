import 'package:flutter/material.dart';

import 'database.dart';
import 'models/empleado.dart';
import 'models/pago.dart';
import 'empleado_form.dart';
import 'pagos.dart';
import 'reports/reporte_nomina.dart';

import 'utils/cache_local.dart';
import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/resumen_gasto_semanal.dart';
import 'widgets/titulo_pagina.dart';

class EmpleadosPage extends StatefulWidget {
  const EmpleadosPage({super.key});

  @override
  State<EmpleadosPage> createState() => _EmpleadosPageState();
}

class _EmpleadosPageState extends State<EmpleadosPage> {
  final buscarController = TextEditingController();

  List<Empleado> empleados = [];
  List<Empleado> empleadosFiltrados = [];

  bool cargando = true;

  // Historial semanal de pagos mostrado a un lado (panel lateral) al
  // seleccionar un empleado, sin tener que salir de esta pantalla.
  Empleado? empleadoSeleccionado;
  List<Pago> pagosSeleccionado = [];
  bool cargandoPagosSeleccionado = false;

  @override
  void initState() {
    super.initState();
    cargarEmpleados();
  }

  Future<void> cargarEmpleados() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerEmpleados();
      await CacheLocal.guardar('empleados', datos);

      empleados = datos.map((e) => Empleado.fromMap(e)).toList();
      empleadosFiltrados = List.from(empleados);
    } catch (e) {
      debugPrint(e.toString());

      final cache = await CacheLocal.leer('empleados');

      if (cache != null) {
        empleados = cache.map((e) => Empleado.fromMap(e)).toList();
        empleadosFiltrados = List.from(empleados);
      } else if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  void buscarEmpleado(String texto) {
    if (texto.trim().isEmpty) {
      setState(() {
        empleadosFiltrados = List.from(empleados);
      });
      return;
    }

    final busqueda = texto.toLowerCase();

    setState(() {
      empleadosFiltrados = empleados.where((empleado) {
        return empleado.nombre.toLowerCase().contains(busqueda) ||
            empleado.cargo.toLowerCase().contains(busqueda) ||
            empleado.dui.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  Future<void> seleccionarEmpleado(Empleado empleado) async {
    setState(() {
      empleadoSeleccionado = empleado;
      cargandoPagosSeleccionado = true;
    });

    final claveCache = 'pagos_${empleado.id}';

    try {
      final datos = await DatabaseService.obtenerPagos(empleado.id!);
      await CacheLocal.guardar(claveCache, datos);

      pagosSeleccionado = datos.map((e) => Pago.fromMap(e)).toList();
    } catch (e) {
      final cache = await CacheLocal.leer(claveCache);

      if (cache != null) {
        pagosSeleccionado = cache.map((e) => Pago.fromMap(e)).toList();
      } else if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }

    if (mounted) {
      setState(() {
        cargandoPagosSeleccionado = false;
      });
    }
  }

  /// Agrupa los pagos del empleado seleccionado por semana (o por
  /// fecha si no se escribió una semana), del más reciente al más
  /// antiguo, para mostrarlos como un historial simple.
  List<MapEntry<String, double>> get historialSemanalSeleccionado {
    final totalesPorSemana = <String, double>{};

    for (final pago in pagosSeleccionado) {
      final etiqueta = pago.semana.isEmpty ? pago.fechaPago : pago.semana;
      totalesPorSemana[etiqueta] = (totalesPorSemana[etiqueta] ?? 0) + pago.total;
    }

    return totalesPorSemana.entries.toList();
  }

  Future<void> nuevoEmpleado() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EmpleadoFormPage()),
    );

    if (resultado == true) {
      cargarEmpleados();
    }
  }

  Future<void> editarEmpleado(Empleado empleado) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EmpleadoFormPage(empleado: empleado)),
    );

    if (resultado == true) {
      cargarEmpleados();
    }
  }

  Future<void> eliminarEmpleado(Empleado empleado) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Empleado"),
        content: Text("¿Desea eliminar a ${empleado.nombre}?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text("Eliminar"),
          ),
        ],
      ),
    );

    if (eliminar != true) return;

    try {
      await DatabaseService.eliminarEmpleado(empleado.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Empleado eliminado correctamente")),
        );

      cargarEmpleados();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Empleados"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: "Reporte de Nómina",
            icon: const Icon(Icons.payments),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReporteNominaPage()),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevoEmpleado,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Nuevo Empleado"),
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _listaEmpleados(context)),
                if (empleadoSeleccionado != null &&
                    MediaQuery.of(context).size.width > 900)
                  _PanelHistorialSemanal(
                    empleado: empleadoSeleccionado!,
                    cargando: cargandoPagosSeleccionado,
                    historial: historialSemanalSeleccionado,
                    onCerrar: () {
                      setState(() {
                        empleadoSeleccionado = null;
                      });
                    },
                    onVerTodos: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PagosEmpleadoPage(
                            empleado: empleadoSeleccionado!,
                          ),
                        ),
                      ).then((_) => seleccionarEmpleado(empleadoSeleccionado!));
                    },
                  ),
              ],
            ),
    );
  }

  Widget _listaEmpleados(BuildContext context) {
    return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TituloPagina(
                    titulo: "Empleados",
                    subtitulo: "Administración de personal",
                  ),
                  const SizedBox(height: 20),
                  const ResumenGastoSemanal(),
                  const SizedBox(height: 20),
                  Buscador(
                    controller: buscarController,
                    hint: "Buscar empleado...",
                    onChanged: buscarEmpleado,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "${empleadosFiltrados.length} empleado(s)",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: context.colorTextoSecundario,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (empleadosFiltrados.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(30),
                        child: Center(
                          child: Text(
                            "No hay empleados registrados",
                            style: TextStyle(
                              color: context.colorTextoSecundario,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: empleadosFiltrados.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: context.colorBorde),
                        itemBuilder: (context, index) {
                          final empleado = empleadosFiltrados[index];
                          return _FilaEmpleado(
                            empleado: empleado,
                            onEditar: () => editarEmpleado(empleado),
                            onEliminar: () => eliminarEmpleado(empleado),
                            onHistorial: () => seleccionarEmpleado(empleado),
                            onPagos: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PagosEmpleadoPage(empleado: empleado),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 90),
                ],
              ),
            );
  }

  @override
  void dispose() {
    buscarController.dispose();
    super.dispose();
  }
}

class _FilaEmpleado extends StatelessWidget {
  final Empleado empleado;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;
  final VoidCallback onPagos;
  final VoidCallback onHistorial;

  const _FilaEmpleado({
    required this.empleado,
    required this.onEditar,
    required this.onEliminar,
    required this.onPagos,
    required this.onHistorial,
  });

  String get _iniciales {
    final partes = empleado.nombre.trim().split(RegExp(r'\s+'));
    if (partes.isEmpty || partes.first.isEmpty) return "?";
    final primera = partes.first[0];
    final segunda = partes.length > 1 && partes[1].isNotEmpty
        ? partes[1][0]
        : "";
    return (primera + segunda).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEditar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xff163A5F),
              child: Text(
                _iniciales,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    empleado.nombre,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: context.colorTextoPrincipal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    empleado.cargo.isEmpty ? "Sin cargo" : empleado.cargo,
                    style: TextStyle(
                      color: context.colorTextoSecundario,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (MediaQuery.of(context).size.width > 700)
              Expanded(
                flex: 2,
                child: Text(
                  empleado.telefono.isEmpty ? "—" : empleado.telefono,
                  style: TextStyle(color: context.colorTextoSecundario),
                ),
              ),
            Expanded(
              flex: 2,
              child: Text(
                "\$${empleado.pagoDia.toStringAsFixed(2)} / día",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: context.colorTextoPrincipal,
                ),
              ),
            ),
            SizedBox(
              width: 90,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    empleado.activo ? Icons.check_circle : Icons.cancel,
                    color: empleado.activo
                        ? const Color(0xff22C55E)
                        : const Color(0xffEF4444),
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    empleado.activo ? "Activo" : "Inactivo",
                    style: TextStyle(
                      fontSize: 11,
                      color: empleado.activo
                          ? const Color(0xff22C55E)
                          : const Color(0xffEF4444),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: "Historial semanal",
                  icon: const Icon(
                    Icons.history,
                    color: Colores.violeta,
                    size: 20,
                  ),
                  onPressed: onHistorial,
                ),
                IconButton(
                  tooltip: "Pagos",
                  icon: const Icon(
                    Icons.payments,
                    color: Color(0xff22C55E),
                    size: 20,
                  ),
                  onPressed: onPagos,
                ),
                IconButton(
                  tooltip: "Editar",
                  icon: const Icon(
                    Icons.edit,
                    color: Color(0xff2563EB),
                    size: 20,
                  ),
                  onPressed: onEditar,
                ),
                if (SesionActual.esAdmin)
                  IconButton(
                    tooltip: "Eliminar",
                    icon: const Icon(
                      Icons.delete,
                      color: Color(0xffEF4444),
                      size: 20,
                    ),
                    onPressed: onEliminar,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Panel lateral con el historial semanal de pagos del empleado
/// seleccionado, para verlo sin salir de la pantalla de Empleados.
class _PanelHistorialSemanal extends StatelessWidget {
  final Empleado empleado;
  final bool cargando;
  final List<MapEntry<String, double>> historial;
  final VoidCallback onCerrar;
  final VoidCallback onVerTodos;

  const _PanelHistorialSemanal({
    required this.empleado,
    required this.cargando,
    required this.historial,
    required this.onCerrar,
    required this.onVerTodos,
  });

  double get totalHistorial =>
      historial.fold(0, (suma, entrada) => suma + entrada.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: context.colorFondoTarjeta,
        border: Border(left: BorderSide(color: context.colorBorde)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Historial semanal",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: context.colorTextoPrincipal,
                        ),
                      ),
                      Text(
                        empleado.nombre,
                        style: TextStyle(
                          color: context.colorTextoSecundario,
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: "Cerrar",
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: onCerrar,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: cargando
                ? const Center(child: CircularProgressIndicator())
                : historial.isEmpty
                ? Center(
                    child: Text(
                      "Sin pagos registrados",
                      style: TextStyle(color: context.colorTextoSecundario),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: historial.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final entrada = historial[index];

                      return ListTile(
                        dense: true,
                        title: Text(
                          entrada.key,
                          style: const TextStyle(fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(
                          "\$${entrada.value.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xff22C55E),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  "Total: \$${totalHistorial.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: context.colorTextoPrincipal,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onVerTodos,
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text("Ver todos los pagos"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
