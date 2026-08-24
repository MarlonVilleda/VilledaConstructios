import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database.dart';
import 'models/empleado.dart';

import 'utils/cola_sincronizacion.dart';
import 'utils/colores.dart';
import 'utils/responsive.dart';
import 'utils/validaciones.dart';

import 'widgets/boton_guardar.dart';
import 'widgets/titulo_pagina.dart';

class EmpleadoFormPage extends StatefulWidget {
  final Empleado? empleado;

  const EmpleadoFormPage({super.key, this.empleado});

  @override
  State<EmpleadoFormPage> createState() => _EmpleadoFormPageState();
}

class _EmpleadoFormPageState extends State<EmpleadoFormPage> {
  final nombreController = TextEditingController();
  final duiController = TextEditingController();
  final telefonoController = TextEditingController();
  final direccionController = TextEditingController();
  final cargoController = TextEditingController();
  final pagoDiaController = TextEditingController();
  final fechaIngresoController = TextEditingController();
  final observacionesController = TextEditingController();

  bool activo = true;
  bool guardando = false;
  bool editando = false;

  @override
  void initState() {
    super.initState();

    if (widget.empleado != null) {
      editando = true;

      nombreController.text = widget.empleado!.nombre;
      duiController.text = widget.empleado!.dui;
      telefonoController.text = widget.empleado!.telefono;
      direccionController.text = widget.empleado!.direccion;
      cargoController.text = widget.empleado!.cargo;
      pagoDiaController.text = widget.empleado!.pagoDia.toString();
      fechaIngresoController.text = widget.empleado!.fechaIngreso;
      observacionesController.text = widget.empleado!.observaciones;
      activo = widget.empleado!.activo;
    } else {
      fechaIngresoController.text = DateTime.now().toIso8601String().substring(
        0,
        10,
      );
    }
  }

  Future<void> guardar() async {
    if (nombreController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese el nombre del empleado")),
        );
      return;
    }

    // El DUI es opcional: hay empleados de los que aún no se tiene
    // el documento. Si se ingresa, se valida el formato.
    final errorDui = Validaciones.validarDui(
      duiController.text,
      requerido: false,
    );

    if (errorDui != null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(errorDui)));
      return;
    }

    if ((double.tryParse(pagoDiaController.text) ?? 0) < 0) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("El pago por día no puede ser negativo")),
        );
      return;
    }

    setState(() {
      guardando = true;
    });

    try {
      final empleado = Empleado(
        id: widget.empleado?.id,
        nombre: nombreController.text.trim(),
        dui: duiController.text.trim(),
        telefono: telefonoController.text.trim(),
        direccion: direccionController.text.trim(),
        cargo: cargoController.text.trim(),
        pagoDia: double.tryParse(pagoDiaController.text) ?? 0,
        fechaIngreso: fechaIngresoController.text,
        activo: activo,
        observaciones: observacionesController.text.trim(),
      );

      final fueOffline = await ColaSincronizacion.intentarOEncolar(
        operacion: () => editando
            ? DatabaseService.actualizarEmpleado(
                empleado.id!,
                empleado.toMap(),
              )
            : DatabaseService.insertarEmpleado(empleado.toMap()),
        tabla: 'empleados',
        tipo: editando ? 'editar' : 'crear',
        datos: empleado.toMap(),
        id: editando ? empleado.id : null,
      );

      if (!mounted) return;

      if (fueOffline) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                "Sin conexión: se guardó en este dispositivo y se "
                "subirá automáticamente cuando haya señal",
              ),
            ),
          );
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
        title: Text(editando ? "Editar Empleado" : "Nuevo Empleado"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Container(
            width: anchoTarjeta(context, 800),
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
                  titulo: editando ? "Editar Empleado" : "Nuevo Empleado",
                  subtitulo: "Complete la información",
                ),

                const SizedBox(height: 25),

                TextField(
                  controller: nombreController,
                  decoration: InputDecoration(
                    labelText: "Nombre completo",
                    prefixIcon: const Icon(Icons.person),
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
                        controller: cargoController,
                        decoration: InputDecoration(
                          labelText: "Cargo",
                          prefixIcon: const Icon(Icons.engineering),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: TextField(
                        controller: duiController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [DuiInputFormatter()],
                        decoration: InputDecoration(
                          labelText: "DUI (opcional)",
                          hintText: "00000000-0",
                          prefixIcon: const Icon(Icons.badge),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: telefonoController,
                        decoration: InputDecoration(
                          labelText: "Teléfono",
                          prefixIcon: const Icon(Icons.phone),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: TextField(
                        controller: pagoDiaController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'-')),
                        ],
                        decoration: InputDecoration(
                          labelText: "Pago por Día",
                          prefixIcon: const Icon(Icons.attach_money),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: fechaIngresoController,
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: "Fecha de Ingreso",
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
                            fechaIngresoController.text = fecha
                                .toIso8601String()
                                .substring(0, 10);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: SwitchListTile(
                        title: const Text("Activo"),
                        value: activo,
                        onChanged: (value) {
                          setState(() {
                            activo = value;
                          });
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                TextField(
                  controller: direccionController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: "Dirección",
                    prefixIcon: const Icon(Icons.location_on),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                TextField(
                  controller: observacionesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: "Observaciones",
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
                              ? "Actualizar Empleado"
                              : "Guardar Empleado",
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
    nombreController.dispose();
    duiController.dispose();
    telefonoController.dispose();
    direccionController.dispose();
    cargoController.dispose();
    pagoDiaController.dispose();
    fechaIngresoController.dispose();
    observacionesController.dispose();
    super.dispose();
  }
}
