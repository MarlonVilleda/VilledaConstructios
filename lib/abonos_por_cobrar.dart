import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database.dart';

import 'models/abono_por_cobrar.dart';
import 'models/por_cobrar.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/titulo_pagina.dart';

class AbonosPorCobrarPage extends StatefulWidget {
  final PorCobrar cuenta;

  const AbonosPorCobrarPage({super.key, required this.cuenta});

  @override
  State<AbonosPorCobrarPage> createState() => _AbonosPorCobrarPageState();
}

class _AbonosPorCobrarPageState extends State<AbonosPorCobrarPage> {
  late PorCobrar cuenta;
  List<AbonoPorCobrar> abonos = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cuenta = widget.cuenta;
    cargarAbonos();
  }

  Future<void> cargarAbonos() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerAbonosPorCuenta(cuenta.id!);

      abonos = datos.map((e) => AbonoPorCobrar.fromMap(e)).toList();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              "No se pudieron cargar los cobros: $e. Verifica que hayas "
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

  double get totalCobrado {
    return abonos.fold(0, (suma, abono) => suma + abono.monto);
  }

  double get saldoPendiente => cuenta.monto - totalCobrado;

  /// Después de registrar/eliminar un cobro, mantiene el estado
  /// coherente con el saldo: "Pagado" cuando llega a cero, "Parcial"
  /// si ya se cobró algo pero no todo, y "Pendiente" si no se ha
  /// cobrado nada.
  Future<void> sincronizarEstado() async {
    String nuevoEstado;

    if (saldoPendiente <= 0) {
      nuevoEstado = "Pagado";
    } else if (totalCobrado > 0) {
      nuevoEstado = "Parcial";
    } else {
      nuevoEstado = "Pendiente";
    }

    if (nuevoEstado == cuenta.estado) return;

    try {
      await DatabaseService.actualizarPorCobrar(cuenta.id!, {
        "estado": nuevoEstado,
      });

      if (mounted) {
        setState(() {
          cuenta.estado = nuevoEstado;
        });
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> registrarCobro() async {
    final resultado = await showDialog<AbonoPorCobrar>(
      context: context,
      builder: (_) => _DialogoRegistrarCobro(
        cuentaId: cuenta.id!,
        saldoSugerido: saldoPendiente,
      ),
    );

    if (resultado == null) return;

    try {
      await DatabaseService.insertarAbonoPorCobrar(resultado.toMap());

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Cobro registrado correctamente")),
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

  Future<void> eliminarCobro(AbonoPorCobrar abono) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Cobro"),
        content: Text(
          "¿Desea eliminar el cobro de \$${abono.monto.toStringAsFixed(2)}?",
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
      await DatabaseService.eliminarAbonoPorCobrar(abono.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Cobro eliminado correctamente")),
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
        title: Text("Cobros de ${cuenta.deudor}"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: registrarCobro,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Registrar Cobro"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TituloPagina(
              titulo: "Cobros de ${cuenta.deudor}",
              subtitulo:
                  "Total: \$${cuenta.monto.toStringAsFixed(2)}"
                  "${cuenta.concepto.isEmpty ? "" : " · ${cuenta.concepto}"}",
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Text(
                  "Cobrado: \$${totalCobrado.toStringAsFixed(2)}",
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
                    color: saldoPendiente > 0 ? Colores.alerta : Colores.exito,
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
                        "No hay cobros registrados",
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
                                onPressed: () => eliminarCobro(abono),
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

class _DialogoRegistrarCobro extends StatefulWidget {
  final int cuentaId;
  final double saldoSugerido;

  const _DialogoRegistrarCobro({
    required this.cuentaId,
    required this.saldoSugerido,
  });

  @override
  State<_DialogoRegistrarCobro> createState() =>
      _DialogoRegistrarCobroState();
}

class _DialogoRegistrarCobroState extends State<_DialogoRegistrarCobro> {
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
      title: const Text("Registrar Cobro"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: montoController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.deny(RegExp(r'-')),
              ],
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

            if (widget.saldoSugerido > 0 && monto > widget.saldoSugerido) {
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      "El cobro no puede ser mayor al saldo pendiente "
                      "(\$${widget.saldoSugerido.toStringAsFixed(2)})",
                    ),
                  ),
                );
              return;
            }

            Navigator.pop(
              context,
              AbonoPorCobrar(
                cuentaId: widget.cuentaId,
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
