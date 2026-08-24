import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database.dart';
import 'models/deuda.dart';

import 'utils/colores.dart';
import 'utils/responsive.dart';

import 'widgets/boton_guardar.dart';
import 'widgets/titulo_pagina.dart';

class DeudaFormPage extends StatefulWidget {
  final Deuda? deuda;

  const DeudaFormPage({super.key, this.deuda});

  @override
  State<DeudaFormPage> createState() => _DeudaFormPageState();
}

class _DeudaFormPageState extends State<DeudaFormPage> {
  final montoController = TextEditingController();
  final fechaController = TextEditingController();
  final descripcionController = TextEditingController();

  List<Map<String, dynamic>> proveedores = [];
  String? acreedorSeleccionado;

  bool guardando = false;
  bool editando = false;

  List<String> get nombresProveedores {
    final nombres = proveedores.map((p) => p["nombre"].toString()).toList();

    if (acreedorSeleccionado != null &&
        !nombres.contains(acreedorSeleccionado)) {
      nombres.insert(0, acreedorSeleccionado!);
    }

    return nombres;
  }

  @override
  void initState() {
    super.initState();
    cargarProveedores();

    if (widget.deuda != null) {
      editando = true;

      if (widget.deuda!.acreedor.isNotEmpty) {
        acreedorSeleccionado = widget.deuda!.acreedor;
      }
      montoController.text = widget.deuda!.monto.toString();
      fechaController.text = widget.deuda!.fecha;
      descripcionController.text = widget.deuda!.descripcion;
    } else {
      fechaController.text = DateTime.now().toIso8601String().substring(0, 10);
    }
  }

  Future<void> cargarProveedores() async {
    try {
      final datos = await DatabaseService.obtenerProveedores();

      if (mounted) {
        setState(() {
          proveedores = datos;
        });
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  Future<void> agregarAcreedor() async {
    final controller = TextEditingController();

    final nombre = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Nuevo Acreedor"),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: "Nombre de la empresa o persona",
          ),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text("Agregar"),
          ),
        ],
      ),
    );

    controller.dispose();

    if (nombre == null || nombre.isEmpty) return;

    try {
      // Se reutiliza la misma tabla "proveedores" de Gastos, ya que un
      // acreedor casi siempre es también un proveedor.
      await DatabaseService.insertarProveedor(nombre);

      final datos = await DatabaseService.obtenerProveedores();

      if (!mounted) return;

      setState(() {
        proveedores = datos;
        acreedorSeleccionado = nombre;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text("No se pudo agregar el acreedor: $e")),
        );
    }
  }

  Future<void> guardar() async {
    if (acreedorSeleccionado == null || acreedorSeleccionado!.isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Seleccione o agregue un acreedor")),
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
      final deuda = Deuda(
        id: widget.deuda?.id,
        acreedor: acreedorSeleccionado!,
        descripcion: descripcionController.text.trim(),
        monto: monto,
        fecha: fechaController.text,
        estado: widget.deuda?.estado ?? "Pendiente",
      );

      if (editando) {
        await DatabaseService.actualizarDeuda(deuda.id!, deuda.toMap());
      } else {
        await DatabaseService.insertarDeuda(deuda.toMap());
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
        title: Text(editando ? "Editar Deuda" : "Nueva Deuda"),
      ),
      body: SingleChildScrollView(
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
                  titulo: editando ? "Editar Deuda" : "Nueva Deuda",
                  subtitulo: "Complete la información",
                ),

                const SizedBox(height: 25),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: acreedorSeleccionado,
                        decoration: InputDecoration(
                          labelText: "Acreedor (empresa o persona)",
                          prefixIcon: const Icon(Icons.storefront),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        hint: const Text("Seleccione"),
                        items: nombresProveedores.map((nombre) {
                          return DropdownMenuItem(
                            value: nombre,
                            child: Text(nombre),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            acreedorSeleccionado = value;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: "Agregar acreedor",
                      onPressed: agregarAcreedor,
                      icon: const Icon(Icons.add_circle),
                      color: Colores.primario,
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: montoController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.deny(RegExp(r'-')),
                        ],
                        decoration: InputDecoration(
                          labelText: "Monto de la deuda",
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
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                TextField(
                  controller: descripcionController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: "Descripción (opcional)",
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
                              ? "Actualizar Deuda"
                              : "Guardar Deuda",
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
    montoController.dispose();
    fechaController.dispose();
    descripcionController.dispose();
    super.dispose();
  }
}
