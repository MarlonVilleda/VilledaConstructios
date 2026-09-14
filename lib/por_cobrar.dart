import 'package:flutter/material.dart';

import 'abonos_por_cobrar.dart';
import 'cuenta_por_cobrar_form.dart';
import 'database.dart';

import 'models/abono_por_cobrar.dart';
import 'models/por_cobrar.dart';
import 'models/proyecto.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/titulo_pagina.dart';

class PorCobrarPage extends StatefulWidget {
  const PorCobrarPage({super.key});

  @override
  State<PorCobrarPage> createState() => _PorCobrarPageState();
}

class _PorCobrarPageState extends State<PorCobrarPage> {
  final buscarController = TextEditingController();

  List<PorCobrar> cuentas = [];
  List<PorCobrar> cuentasFiltradas = [];
  List<Proyecto> proyectos = [];
  Map<int, double> cobradoPorCuenta = {};

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarCuentas();
  }

  Future<void> cargarCuentas() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerPorCobrar();
      final proyectosDatos = await DatabaseService.obtenerProyectos();

      cuentas = datos.map((e) => PorCobrar.fromMap(e)).toList();
      proyectos = proyectosDatos.map((e) => Proyecto.fromMap(e)).toList();
      aplicarFiltro();

      try {
        final abonosDB = await DatabaseService.obtenerAbonosPorCobrar();

        cobradoPorCuenta = {};
        for (final e in abonosDB) {
          final abono = AbonoPorCobrar.fromMap(e);
          cobradoPorCuenta[abono.cuentaId] =
              (cobradoPorCuenta[abono.cuentaId] ?? 0) + abono.monto;
        }
      } catch (e) {
        debugPrint(e.toString());
        cobradoPorCuenta = {};
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              "No se pudo cargar Por Cobrar: $e. Verifica que hayas "
              "corrido supabase_migracion_por_cobrar.sql.",
            ),
          ),
        );
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  void aplicarFiltro([String? texto]) {
    final busqueda = (texto ?? buscarController.text).toLowerCase();

    setState(() {
      cuentasFiltradas = cuentas.where((cuenta) {
        return busqueda.isEmpty ||
            cuenta.deudor.toLowerCase().contains(busqueda) ||
            cuenta.concepto.toLowerCase().contains(busqueda) ||
            nombreProyecto(cuenta.proyectoId).toLowerCase().contains(
              busqueda,
            );
      }).toList();
    });
  }

  String nombreProyecto(int? proyectoId) {
    if (proyectoId == null) return "Sin proyecto";

    try {
      return proyectos.firstWhere((p) => p.id == proyectoId).nombre;
    } catch (_) {
      return "Sin proyecto";
    }
  }

  double saldo(PorCobrar cuenta) {
    final cobrado = cobradoPorCuenta[cuenta.id] ?? 0.0;
    return cuenta.monto - cobrado;
  }

  double get totalPorCobrar {
    return cuentasFiltradas
        .where((c) => c.estado != "Pagado")
        .fold(0.0, (suma, c) => suma + saldo(c));
  }

  Future<void> nuevaCuenta() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CuentaPorCobrarFormPage()),
    );

    if (resultado == true) cargarCuentas();
  }

  Future<void> editarCuenta(PorCobrar cuenta) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CuentaPorCobrarFormPage(cuenta: cuenta),
      ),
    );

    if (resultado == true) cargarCuentas();
  }

  Future<void> verCobros(PorCobrar cuenta) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AbonosPorCobrarPage(cuenta: cuenta)),
    );

    cargarCuentas();
  }

  Future<void> eliminarCuenta(PorCobrar cuenta) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar"),
        content: Text("¿Desea eliminar lo que debe ${cuenta.deudor}?"),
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
      await DatabaseService.eliminarPorCobrar(cuenta.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text("Eliminado correctamente")));

      cargarCuentas();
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
        title: const Text("Por Cobrar"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevaCuenta,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Nuevo"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Por Cobrar",
              subtitulo:
                  "Dinero que te deben clientes u otros — anticipos, "
                  "entregas o saldos, sin necesidad de crear una factura",
            ),
            const SizedBox(height: 20),
            Buscador(
              controller: buscarController,
              hint: "Buscar por quién debe...",
              onChanged: aplicarFiltro,
            ),
            const SizedBox(height: 15),
            Text(
              "Total pendiente por cobrar: \$${totalPorCobrar.toStringAsFixed(2)}",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: totalPorCobrar > 0 ? Colores.alerta : Colores.exito,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 15),
            if (cargando)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (cuentasFiltradas.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    "No hay nada registrado",
                    style: TextStyle(
                      fontSize: 18,
                      color: context.colorTextoSecundario,
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                    side: BorderSide(color: context.colorBorde),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          context.colorFondoSuave,
                        ),
                        columns: const [
                          DataColumn(label: Text("Deudor")),
                          DataColumn(label: Text("Proyecto")),
                          DataColumn(label: Text("Fecha")),
                          DataColumn(label: Text("Monto")),
                          DataColumn(label: Text("Saldo")),
                          DataColumn(label: Text("Estado")),
                          DataColumn(label: Text("Acciones")),
                        ],
                        rows: cuentasFiltradas.map((cuenta) {
                          final saldoCuenta = saldo(cuenta);

                          Color colorEstado;
                          if (cuenta.estado == "Pagado") {
                            colorEstado = Colores.exito;
                          } else if (cuenta.estado == "Parcial") {
                            colorEstado = Colores.violeta;
                          } else {
                            colorEstado = Colores.alerta;
                          }

                          return DataRow(
                            cells: [
                              DataCell(
                                Text(cuenta.deudor),
                                onTap: () => editarCuenta(cuenta),
                              ),
                              DataCell(
                                Text(nombreProyecto(cuenta.proyectoId)),
                              ),
                              DataCell(Text(cuenta.fecha)),
                              DataCell(
                                Text("\$${cuenta.monto.toStringAsFixed(2)}"),
                              ),
                              DataCell(
                                Text(
                                  "\$${saldoCuenta.toStringAsFixed(2)}",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: saldoCuenta > 0
                                        ? Colores.alerta
                                        : Colores.exito,
                                  ),
                                ),
                              ),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colorEstado.withValues(alpha: .15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    cuenta.estado,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: colorEstado,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: "Cobros",
                                      icon: const Icon(
                                        Icons.savings,
                                        color: Colors.green,
                                      ),
                                      onPressed: () => verCobros(cuenta),
                                    ),
                                    IconButton(
                                      tooltip: "Editar",
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blue,
                                      ),
                                      onPressed: () => editarCuenta(cuenta),
                                    ),
                                    if (SesionActual.esAdmin)
                                      IconButton(
                                        tooltip: "Eliminar",
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () =>
                                            eliminarCuenta(cuenta),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    buscarController.dispose();
    super.dispose();
  }
}
