import 'package:flutter/material.dart';

import 'abonos_deuda.dart';
import 'database.dart';
import 'deuda_form.dart';

import 'models/abono_deuda.dart';
import 'models/deuda.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/titulo_pagina.dart';

class DeudasPage extends StatefulWidget {
  const DeudasPage({super.key});

  @override
  State<DeudasPage> createState() => _DeudasPageState();
}

class _DeudasPageState extends State<DeudasPage> {
  final buscarController = TextEditingController();

  List<Deuda> deudas = [];
  List<Deuda> deudasFiltradas = [];
  Map<int, double> abonadoPorDeuda = {};

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarDeudas();
  }

  Future<void> cargarDeudas() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerDeudas();

      deudas = datos.map((e) => Deuda.fromMap(e)).toList();
      aplicarFiltro();

      try {
        final abonosDB = await DatabaseService.obtenerAbonosDeuda();

        abonadoPorDeuda = {};
        for (final e in abonosDB) {
          final abono = AbonoDeuda.fromMap(e);
          abonadoPorDeuda[abono.deudaId] =
              (abonadoPorDeuda[abono.deudaId] ?? 0) + abono.monto;
        }
      } catch (e) {
        debugPrint(e.toString());
        abonadoPorDeuda = {};
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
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
      deudasFiltradas = deudas.where((deuda) {
        return busqueda.isEmpty ||
            deuda.acreedor.toLowerCase().contains(busqueda) ||
            deuda.descripcion.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  double saldo(Deuda deuda) {
    final abonado = abonadoPorDeuda[deuda.id] ?? 0.0;
    return deuda.monto - abonado;
  }

  double get totalPorPagar {
    return deudasFiltradas
        .where((d) => d.estado != "Pagada")
        .fold(0.0, (suma, d) => suma + saldo(d));
  }

  Future<void> nuevaDeuda() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const DeudaFormPage()),
    );

    if (resultado == true) cargarDeudas();
  }

  Future<void> editarDeuda(Deuda deuda) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DeudaFormPage(deuda: deuda)),
    );

    if (resultado == true) cargarDeudas();
  }

  Future<void> verAbonos(Deuda deuda) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AbonosDeudaPage(deuda: deuda)),
    );

    cargarDeudas();
  }

  Future<void> eliminarDeuda(Deuda deuda) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Deuda"),
        content: Text("¿Desea eliminar la deuda con ${deuda.acreedor}?"),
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
      await DatabaseService.eliminarDeuda(deuda.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Deuda eliminada correctamente")),
        );

      cargarDeudas();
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
        title: const Text("Deudas"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevaDeuda,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Nueva Deuda"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Deudas",
              subtitulo: "Cuentas por pagar a proveedores u otros acreedores",
            ),
            const SizedBox(height: 20),
            Buscador(
              controller: buscarController,
              hint: "Buscar por acreedor...",
              onChanged: aplicarFiltro,
            ),
            const SizedBox(height: 15),
            Text(
              "Total pendiente por pagar: \$${totalPorPagar.toStringAsFixed(2)}",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: totalPorPagar > 0 ? Colores.alerta : Colores.exito,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 15),
            if (cargando)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (deudasFiltradas.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    "No hay deudas registradas",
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
                          DataColumn(label: Text("Acreedor")),
                          DataColumn(label: Text("Fecha")),
                          DataColumn(label: Text("Monto")),
                          DataColumn(label: Text("Saldo")),
                          DataColumn(label: Text("Estado")),
                          DataColumn(label: Text("Acciones")),
                        ],
                        rows: deudasFiltradas.map((deuda) {
                          final saldoDeuda = saldo(deuda);

                          return DataRow(
                            cells: [
                              DataCell(
                                Text(deuda.acreedor),
                                onTap: () => editarDeuda(deuda),
                              ),
                              DataCell(Text(deuda.fecha)),
                              DataCell(
                                Text("\$${deuda.monto.toStringAsFixed(2)}"),
                              ),
                              DataCell(
                                Text(
                                  "\$${saldoDeuda.toStringAsFixed(2)}",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: saldoDeuda > 0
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
                                    color:
                                        (deuda.estado == "Pagada"
                                                ? Colores.exito
                                                : Colores.alerta)
                                            .withValues(alpha: .15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    deuda.estado,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: deuda.estado == "Pagada"
                                          ? Colores.exito
                                          : Colores.alerta,
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      tooltip: "Abonos",
                                      icon: const Icon(
                                        Icons.savings,
                                        color: Colors.green,
                                      ),
                                      onPressed: () => verAbonos(deuda),
                                    ),
                                    IconButton(
                                      tooltip: "Editar",
                                      icon: const Icon(
                                        Icons.edit,
                                        color: Colors.blue,
                                      ),
                                      onPressed: () => editarDeuda(deuda),
                                    ),
                                    if (SesionActual.esAdmin)
                                      IconButton(
                                        tooltip: "Eliminar",
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        onPressed: () => eliminarDeuda(deuda),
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
