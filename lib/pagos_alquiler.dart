import 'package:flutter/material.dart';

import 'database.dart';

import 'models/alquiler.dart';
import 'models/pago_alquiler.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/titulo_pagina.dart';

class PagosAlquilerPage extends StatefulWidget {
  final Alquiler alquiler;

  const PagosAlquilerPage({super.key, required this.alquiler});

  @override
  State<PagosAlquilerPage> createState() => _PagosAlquilerPageState();
}

class _PagosAlquilerPageState extends State<PagosAlquilerPage> {
  List<PagoAlquiler> pagos = [];

  bool cargando = true;
  bool registrando = false;

  @override
  void initState() {
    super.initState();
    cargarPagos();
  }

  Future<void> cargarPagos() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerPagosPorAlquiler(
        widget.alquiler.id!,
      );

      pagos = datos.map((e) => PagoAlquiler.fromMap(e)).toList();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              "No se pudieron cargar los pagos: $e. Verifica que hayas "
              "corrido supabase_migracion_alquileres.sql.",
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

  double get totalPagado {
    return pagos.fold(0, (suma, pago) => suma + pago.monto);
  }

  Future<void> registrarPagoDelMes() async {
    final fechaController = TextEditingController(
      text: DateTime.now().toIso8601String().substring(0, 10),
    );
    final montoController = TextEditingController(
      text: widget.alquiler.montoMensual.toStringAsFixed(2),
    );
    final observacionesController = TextEditingController();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: const Text("Registrar pago del mes"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: montoController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: "Monto",
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: fechaController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: "Fecha",
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    onTap: () async {
                      final fecha = await showDatePicker(
                        context: dialogContext,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );

                      if (fecha != null) {
                        setDialogState(() {
                          fechaController.text = fecha.toIso8601String()
                              .substring(0, 10);
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 15),
                  TextField(
                    controller: observacionesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: "Observaciones (ej. mes de julio)",
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text("Cancelar"),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text("Registrar"),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmar != true || !mounted) return;

    final monto = double.tryParse(montoController.text) ?? 0;

    if (monto <= 0) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese un monto válido")),
        );
      return;
    }

    setState(() {
      registrando = true;
    });

    try {
      await DatabaseService.registrarPagoAlquiler(
        alquilerId: widget.alquiler.id!,
        proyectoId: widget.alquiler.proyectoId,
        descripcion: "Alquiler: ${widget.alquiler.descripcion}",
        proveedor: widget.alquiler.proveedor,
        monto: monto,
        fecha: fechaController.text,
        observaciones: observacionesController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              "Pago registrado: se descontó del proyecto como gasto",
            ),
          ),
        );

      await cargarPagos();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        registrando = false;
      });
    }
  }

  Future<void> eliminarPago(PagoAlquiler pago) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Pago"),
        content: Text(
          "¿Desea eliminar el pago de \$${pago.monto.toStringAsFixed(2)}? "
          "También se elimina el gasto que generó en el proyecto.",
        ),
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
      await DatabaseService.eliminarPagoAlquiler(pago.id!, pago.gastoId);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Pago eliminado correctamente")),
        );

      await cargarPagos();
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
        title: Text("Pagos de ${widget.alquiler.descripcion}"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: registrando ? null : registrarPagoDelMes,
        backgroundColor: const Color(0xff163A5F),
        icon: registrando
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.add),
        label: const Text("Registrar Pago del Mes"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TituloPagina(
              titulo: "Pagos de ${widget.alquiler.descripcion}",
              subtitulo:
                  "Monto mensual: "
                  "\$${widget.alquiler.montoMensual.toStringAsFixed(2)}"
                  "${widget.alquiler.proveedor.isEmpty ? "" : " · ${widget.alquiler.proveedor}"}",
            ),
            const SizedBox(height: 15),
            Text(
              "Total pagado: \$${totalPagado.toStringAsFixed(2)} "
              "(${pagos.length} pago(s))",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colores.primario,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 20),
            if (cargando)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (pagos.isEmpty)
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox, size: 60, color: Colors.grey),
                      SizedBox(height: 15),
                      Text(
                        "No hay pagos registrados",
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    ],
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
                  child: ListView.separated(
                    padding: const EdgeInsets.all(10),
                    itemCount: pagos.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final pago = pagos[index];

                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xffE3EAF2),
                          child: Icon(
                            Icons.payments,
                            color: Color(0xff163A5F),
                          ),
                        ),
                        title: Text(
                          "\$${pago.monto.toStringAsFixed(2)}",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          pago.observaciones.isEmpty
                              ? pago.fecha
                              : "${pago.fecha} · ${pago.observaciones}",
                        ),
                        trailing: SesionActual.esAdmin
                            ? IconButton(
                                tooltip: "Eliminar",
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () => eliminarPago(pago),
                              )
                            : null,
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
