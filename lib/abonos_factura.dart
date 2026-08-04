import 'package:flutter/material.dart';

import 'database.dart';

import 'models/abono_factura.dart';
import 'models/factura.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/titulo_pagina.dart';

class AbonosFacturaPage extends StatefulWidget {
  final Factura factura;

  const AbonosFacturaPage({super.key, required this.factura});

  @override
  State<AbonosFacturaPage> createState() => _AbonosFacturaPageState();
}

class _AbonosFacturaPageState extends State<AbonosFacturaPage> {
  late Factura factura;
  List<AbonoFactura> abonos = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    factura = widget.factura;
    cargarAbonos();
  }

  Future<void> cargarAbonos() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerAbonosPorFactura(
        factura.id!,
      );

      abonos = datos.map((e) => AbonoFactura.fromMap(e)).toList();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              "No se pudieron cargar los abonos: $e. Verifica que la "
              "tabla 'abonos_factura' exista en Supabase.",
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

  double get totalAbonado {
    return abonos.fold(0, (suma, abono) => suma + abono.monto);
  }

  double get saldoPendiente => factura.total - totalAbonado;

  /// Después de registrar/eliminar un abono, mantiene el estado de la
  /// factura coherente con el saldo: "Pagada" cuando el saldo llega a
  /// cero, y de vuelta a "Pendiente" si un abono borrado la reabre.
  Future<void> sincronizarEstado() async {
    String nuevoEstado = factura.estado;

    if (saldoPendiente <= 0 && factura.estado != "Anulada") {
      nuevoEstado = "Pagada";
    } else if (saldoPendiente > 0 && factura.estado == "Pagada") {
      nuevoEstado = "Pendiente";
    }

    if (nuevoEstado == factura.estado) return;

    try {
      await DatabaseService.actualizarFactura(factura.id!, {
        "estado": nuevoEstado,
      });

      if (mounted) {
        setState(() {
          factura.estado = nuevoEstado;
        });
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> registrarAbono() async {
    final resultado = await showDialog<AbonoFactura>(
      context: context,
      builder: (_) => _DialogoRegistrarAbono(
        facturaId: factura.id!,
        saldoSugerido: saldoPendiente,
      ),
    );

    if (resultado == null) return;

    try {
      await DatabaseService.insertarAbono(resultado.toMap());

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Abono registrado correctamente")),
        );

      await cargarAbonos();
      await sincronizarEstado();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> eliminarAbono(AbonoFactura abono) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Abono"),
        content: Text(
          "¿Desea eliminar el abono de \$${abono.monto.toStringAsFixed(2)}?",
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
      await DatabaseService.eliminarAbono(abono.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Abono eliminado correctamente")),
        );

      await cargarAbonos();
      await sincronizarEstado();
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
        title: Text("Abonos de la Factura ${factura.numero}"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: registrarAbono,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Registrar Abono"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TituloPagina(
              titulo: "Abonos de la Factura ${factura.numero}",
              subtitulo: "Total de la factura: \$${factura.total.toStringAsFixed(2)}",
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Text(
                  "Abonado: \$${totalAbonado.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colores.exito,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 20),
                Text(
                  "Saldo pendiente: \$${saldoPendiente.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: saldoPendiente > 0
                        ? Colores.alerta
                        : Colores.exito,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (cargando)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (abonos.isEmpty)
              const Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox, size: 60, color: Colors.grey),
                      SizedBox(height: 15),
                      Text(
                        "No hay abonos registrados",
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
                    itemCount: abonos.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final abono = abonos[index];

                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xffE3EAF2),
                          child: Icon(
                            Icons.payments,
                            color: Color(0xff163A5F),
                          ),
                        ),
                        title: Text(
                          "\$${abono.monto.toStringAsFixed(2)}",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          abono.observaciones.isEmpty
                              ? abono.fecha
                              : "${abono.fecha} · ${abono.observaciones}",
                        ),
                        trailing: SesionActual.esAdmin
                            ? IconButton(
                                tooltip: "Eliminar",
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () => eliminarAbono(abono),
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

class _DialogoRegistrarAbono extends StatefulWidget {
  final int facturaId;
  final double saldoSugerido;

  const _DialogoRegistrarAbono({
    required this.facturaId,
    required this.saldoSugerido,
  });

  @override
  State<_DialogoRegistrarAbono> createState() =>
      _DialogoRegistrarAbonoState();
}

class _DialogoRegistrarAbonoState extends State<_DialogoRegistrarAbono> {
  final montoController = TextEditingController();
  final fechaController = TextEditingController();
  final observacionesController = TextEditingController();

  @override
  void initState() {
    super.initState();

    fechaController.text = DateTime.now().toIso8601String().substring(0, 10);

    if (widget.saldoSugerido > 0) {
      montoController.text = widget.saldoSugerido.toStringAsFixed(2);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Registrar Abono"),
      content: SingleChildScrollView(
        child: Column(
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
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );

                if (fecha != null) {
                  fechaController.text = fecha.toIso8601String().substring(
                    0,
                    10,
                  );
                }
              },
            ),
            const SizedBox(height: 15),
            TextField(
              controller: observacionesController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: "Observaciones"),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancelar"),
        ),
        ElevatedButton.icon(
          onPressed: () {
            final monto = double.tryParse(montoController.text) ?? 0;

            if (monto <= 0) {
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  const SnackBar(content: Text("Ingrese un monto válido")),
                );
              return;
            }

            Navigator.pop(
              context,
              AbonoFactura(
                facturaId: widget.facturaId,
                monto: monto,
                fecha: fechaController.text,
                observaciones: observacionesController.text.trim(),
              ),
            );
          },
          icon: const Icon(Icons.save),
          label: const Text("Guardar"),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xff163A5F),
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    montoController.dispose();
    fechaController.dispose();
    observacionesController.dispose();
    super.dispose();
  }
}
