import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database.dart';
import 'models/alquiler.dart';
import 'models/proyecto.dart';

import 'utils/colores.dart';
import 'utils/responsive.dart';

import 'widgets/boton_guardar.dart';
import 'widgets/titulo_pagina.dart';

class AlquilerFormPage extends StatefulWidget {
  final Alquiler? alquiler;

  const AlquilerFormPage({super.key, this.alquiler});

  @override
  State<AlquilerFormPage> createState() => _AlquilerFormPageState();
}

class _AlquilerFormPageState extends State<AlquilerFormPage> {
  final descripcionController = TextEditingController();
  final proveedorController = TextEditingController();
  final montoController = TextEditingController();
  final diaPagoController = TextEditingController();
  final fechaController = TextEditingController();

  List<Proyecto> proyectos = [];
  Proyecto? proyectoSeleccionado;

  bool activo = true;
  bool guardando = false;
  bool editando = false;
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarProyectos();

    if (widget.alquiler != null) {
      editando = true;

      descripcionController.text = widget.alquiler!.descripcion;
      proveedorController.text = widget.alquiler!.proveedor;
      montoController.text = widget.alquiler!.montoMensual.toString();
      if (widget.alquiler!.diaPago != null) {
        diaPagoController.text = widget.alquiler!.diaPago.toString();
      }
      fechaController.text = widget.alquiler!.fechaInicio;
      activo = widget.alquiler!.activo;
    } else {
      fechaController.text = DateTime.now().toIso8601String().substring(0, 10);
    }
  }

  Future<void> cargarProyectos() async {
    try {
      final datos = await DatabaseService.obtenerProyectos();
      proyectos = datos.map((e) => Proyecto.fromMap(e)).toList();

      if (widget.alquiler?.proyectoId != null) {
        try {
          proyectoSeleccionado = proyectos.firstWhere(
            (p) => p.id == widget.alquiler!.proyectoId,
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
    if (descripcionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese una descripción")),
        );
      return;
    }

    final monto = double.tryParse(montoController.text) ?? 0;

    if (monto <= 0) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese un monto mensual mayor a 0")),
        );
      return;
    }

    setState(() {
      guardando = true;
    });

    try {
      final alquiler = Alquiler(
        id: widget.alquiler?.id,
        proyectoId: proyectoSeleccionado!.id,
        descripcion: descripcionController.text.trim(),
        proveedor: proveedorController.text.trim(),
        montoMensual: monto,
        diaPago: int.tryParse(diaPagoController.text),
        fechaInicio: fechaController.text,
        activo: activo,
      );

      if (editando) {
        await DatabaseService.actualizarAlquiler(
          alquiler.id!,
          alquiler.toMap(),
        );
      } else {
        await DatabaseService.insertarAlquiler(alquiler.toMap());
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        title: Text(editando ? "Editar Alquiler" : "Nuevo Alquiler"),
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
                        titulo: editando ? "Editar Alquiler" : "Nuevo Alquiler",
                        subtitulo:
                            "Se descuenta del proyecto cada vez que "
                            "registres el pago de un mes",
                      ),

                      const SizedBox(height: 25),

                      DropdownButtonFormField<Proyecto>(
                        initialValue: proyectoSeleccionado,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: "Proyecto (opcional)",
                          helperText:
                              "Si no lo asocias a un proyecto, el pago se "
                              "registra igual como gasto general",
                          prefixIcon: const Icon(Icons.home_work),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<Proyecto>(
                            value: null,
                            child: Text("Sin proyecto (gasto general)"),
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

                      TextField(
                        controller: descripcionController,
                        decoration: InputDecoration(
                          labelText: "Descripción (ej. Andamios, Terreno...)",
                          prefixIcon: const Icon(Icons.description),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      TextField(
                        controller: proveedorController,
                        decoration: InputDecoration(
                          labelText: "Proveedor (opcional)",
                          prefixIcon: const Icon(Icons.store),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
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
                                labelText: "Monto mensual",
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
                              controller: diaPagoController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: InputDecoration(
                                labelText: "Día de pago (1-31, opcional)",
                                prefixIcon: const Icon(Icons.event_repeat),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      TextField(
                        controller: fechaController,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: "Fecha de inicio",
                          prefixIcon: const Icon(Icons.calendar_today),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onTap: () async {
                          final fecha = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );

                          if (fecha != null) {
                            fechaController.text = fecha
                                .toIso8601String()
                                .substring(0, 10);
                          }
                        },
                      ),

                      const SizedBox(height: 10),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text("Alquiler activo"),
                        subtitle: const Text(
                          "Desactívalo cuando ya no lo estés rentando",
                        ),
                        value: activo,
                        onChanged: (value) {
                          setState(() {
                            activo = value;
                          });
                        },
                      ),

                      const SizedBox(height: 20),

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
                                    ? "Actualizar Alquiler"
                                    : "Guardar Alquiler",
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
    descripcionController.dispose();
    proveedorController.dispose();
    montoController.dispose();
    diaPagoController.dispose();
    fechaController.dispose();
    super.dispose();
  }
}
