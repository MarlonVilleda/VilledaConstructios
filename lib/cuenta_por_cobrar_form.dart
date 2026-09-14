import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database.dart';
import 'models/por_cobrar.dart';
import 'models/proyecto.dart';

import 'utils/colores.dart';
import 'utils/responsive.dart';

import 'widgets/boton_guardar.dart';
import 'widgets/titulo_pagina.dart';

class CuentaPorCobrarFormPage extends StatefulWidget {
  final PorCobrar? cuenta;

  const CuentaPorCobrarFormPage({super.key, this.cuenta});

  @override
  State<CuentaPorCobrarFormPage> createState() =>
      _CuentaPorCobrarFormPageState();
}

class _CuentaPorCobrarFormPageState extends State<CuentaPorCobrarFormPage> {
  final deudorController = TextEditingController();
  final conceptoController = TextEditingController();
  final montoController = TextEditingController();
  final fechaController = TextEditingController();
  final vencimientoController = TextEditingController();

  List<Proyecto> proyectos = [];
  Proyecto? proyectoSeleccionado;

  bool guardando = false;
  bool editando = false;
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarProyectos();

    if (widget.cuenta != null) {
      editando = true;

      deudorController.text = widget.cuenta!.deudor;
      conceptoController.text = widget.cuenta!.concepto;
      montoController.text = widget.cuenta!.monto.toString();
      fechaController.text = widget.cuenta!.fecha;
      vencimientoController.text = widget.cuenta!.vencimiento;
    } else {
      fechaController.text = DateTime.now().toIso8601String().substring(0, 10);
    }
  }

  Future<void> cargarProyectos() async {
    try {
      final datos = await DatabaseService.obtenerProyectos();
      proyectos = datos.map((e) => Proyecto.fromMap(e)).toList();

      if (widget.cuenta?.proyectoId != null) {
        try {
          proyectoSeleccionado = proyectos.firstWhere(
            (p) => p.id == widget.cuenta!.proyectoId,
          );
        } catch (_) {}
      }
    } catch (e) {
      debugPrint(e.toString());
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  Future<void> guardar() async {
    if (deudorController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese quién debe este dinero")),
        );
      return;
    }

    final monto = double.tryParse(montoController.text) ?? 0;

    if (monto <= 0) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese un monto mayor a 0")),
        );
      return;
    }

    setState(() {
      guardando = true;
    });

    try {
      final cuenta = PorCobrar(
        id: widget.cuenta?.id,
        proyectoId: proyectoSeleccionado?.id,
        deudor: deudorController.text.trim(),
        concepto: conceptoController.text.trim(),
        monto: monto,
        fecha: fechaController.text,
        vencimiento: vencimientoController.text,
        estado: widget.cuenta?.estado ?? "Pendiente",
      );

      if (editando) {
        await DatabaseService.actualizarPorCobrar(cuenta.id!, cuenta.toMap());
      } else {
        await DatabaseService.insertarPorCobrar(cuenta.toMap());
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        guardando = false;
      });
    }
  }

  Future<void> seleccionarFecha(TextEditingController controlador) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (fecha != null) {
      controlador.text = fecha.toIso8601String().substring(0, 10);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        title: Text(editando ? "Editar Por Cobrar" : "Nuevo Por Cobrar"),
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Container(
                  width: anchoTarjeta(context, 700),
                  padding: const EdgeInsets.all(25),
                  decoration: BoxDecoration(
                    color: context.colorFondoTarjeta,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: const [
                      BoxShadow(blurRadius: 10, color: Colors.black12),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TituloPagina(
                        titulo: editando
                            ? "Editar Por Cobrar"
                            : "Nuevo Por Cobrar",
                        subtitulo:
                            "Dinero que te deben (anticipos, entregas, "
                            "saldos) sin necesidad de crear una factura",
                      ),

                      const SizedBox(height: 25),

                      TextField(
                        controller: deudorController,
                        decoration: InputDecoration(
                          labelText: "¿Quién debe este dinero?",
                          prefixIcon: const Icon(Icons.person),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      DropdownButtonFormField<Proyecto>(
                        initialValue: proyectoSeleccionado,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: "Proyecto (opcional)",
                          prefixIcon: const Icon(Icons.home_work),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<Proyecto>(
                            value: null,
                            child: Text("Sin proyecto"),
                          ),
                          ...proyectos.map((proyecto) {
                            return DropdownMenuItem(
                              value: proyecto,
                              child: Text(
                                proyecto.nombre,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          setState(() {
                            proyectoSeleccionado = value;
                          });
                        },
                      ),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: montoController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.deny(
                                  RegExp(r'-'),
                                ),
                              ],
                              decoration: InputDecoration(
                                labelText: "Monto total",
                                prefixIcon: const Icon(Icons.attach_money),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: TextField(
                              controller: fechaController,
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: "Fecha",
                                prefixIcon: const Icon(Icons.calendar_today),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onTap: () => seleccionarFecha(fechaController),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      TextField(
                        controller: vencimientoController,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: "Vencimiento (opcional)",
                          prefixIcon: const Icon(Icons.event),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onTap: () => seleccionarFecha(vencimientoController),
                      ),

                      const SizedBox(height: 20),

                      TextField(
                        controller: conceptoController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: "Concepto (opcional)",
                          prefixIcon: const Icon(Icons.description),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 30),

                      if (guardando)
                        const Center(child: CircularProgressIndicator())
                      else
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                icon: const Icon(Icons.close),
                                label: const Text("Cancelar"),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 50),
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: BotonGuardar(
                                texto: editando
                                    ? "Actualizar"
                                    : "Guardar",
                                onPressed: guardar,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    deudorController.dispose();
    conceptoController.dispose();
    montoController.dispose();
    fechaController.dispose();
    vencimientoController.dispose();
    super.dispose();
  }
}
