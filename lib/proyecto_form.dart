import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database.dart';
import 'models/cliente.dart';
import 'models/proyecto.dart';
import 'utils/cache_local.dart';
import 'utils/cola_sincronizacion.dart';
import 'utils/colores.dart';
import 'utils/responsive.dart';

import 'widgets/boton_guardar.dart';
import 'widgets/titulo_pagina.dart';

class ProyectoFormPage extends StatefulWidget {
  final Proyecto? proyecto;

  const ProyectoFormPage({super.key, this.proyecto});

  @override
  State<ProyectoFormPage> createState() => _ProyectoFormPageState();
}

class _ProyectoFormPageState extends State<ProyectoFormPage> {
  final nombreController = TextEditingController();
  final presupuestoController = TextEditingController();
  final fechaInicioController = TextEditingController();
  final fechaFinalController = TextEditingController();
  final observacionesController = TextEditingController();

  Cliente? clienteSeleccionado;

  String estado = "En Proceso";

  List<Cliente> clientes = [];

  bool guardando = false;
  bool editando = false;
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarClientes();

    if (widget.proyecto != null) {
      editando = true;

      nombreController.text = widget.proyecto!.nombre;
      presupuestoController.text = widget.proyecto!.presupuesto.toString();
      fechaInicioController.text = widget.proyecto!.fechaInicio;
      fechaFinalController.text = widget.proyecto!.fechaFinal;
      observacionesController.text = widget.proyecto!.observaciones;
      estado = widget.proyecto!.estado;
    } else {
      fechaInicioController.text = DateTime.now().toIso8601String().substring(
        0,
        10,
      );
    }
  }

  Future<void> cargarClientes() async {
    try {
      final datos = await DatabaseService.obtenerClientes();
      await CacheLocal.guardar('clientes', datos);

      clientes = datos.map((e) => Cliente.fromMap(e)).toList();
    } catch (e) {
      debugPrint(e.toString());

      // Sin conexión: se usa la última lista de clientes guardada en
      // este dispositivo, para poder seguir registrando proyectos.
      final cache = await CacheLocal.leer('clientes');
      if (cache != null) {
        clientes = cache.map((e) => Cliente.fromMap(e)).toList();
      }
    }

    if (widget.proyecto?.clienteId != null) {
      try {
        clienteSeleccionado = clientes.firstWhere(
          (c) => c.id == widget.proyecto!.clienteId,
        );
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  Future<void> guardar() async {
    if (nombreController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese el nombre del proyecto")),
        );
      return;
    }

    if ((double.tryParse(presupuestoController.text) ?? 0) < 0) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("El presupuesto no puede ser negativo")),
        );
      return;
    }

    setState(() {
      guardando = true;
    });

    try {
      final proyecto = Proyecto(
        id: widget.proyecto?.id,
        clienteId: clienteSeleccionado?.id,
        nombre: nombreController.text.trim(),
        presupuesto: double.tryParse(presupuestoController.text) ?? 0,
        fechaInicio: fechaInicioController.text,
        fechaFinal: fechaFinalController.text,
        estado: estado,
        observaciones: observacionesController.text.trim(),
      );

      final fueOffline = await ColaSincronizacion.intentarOEncolar(
        operacion: () => editando
            ? DatabaseService.actualizarProyecto(
                proyecto.id!,
                proyecto.toMap(),
              )
            : DatabaseService.insertarProyecto(proyecto.toMap()),
        tabla: 'proyectos',
        tipo: editando ? 'editar' : 'crear',
        datos: proyecto.toMap(),
        id: editando ? proyecto.id : null,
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

  Future<void> seleccionarFecha(TextEditingController controller) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (fecha != null) {
      controller.text = fecha.toIso8601String().substring(0, 10);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        title: Text(editando ? "Editar Proyecto" : "Nuevo Proyecto"),
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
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
                        titulo: editando ? "Editar Proyecto" : "Nuevo Proyecto",
                        subtitulo: "Complete la información",
                      ),

                      const SizedBox(height: 25),

                      TextField(
                        controller: nombreController,
                        decoration: InputDecoration(
                          labelText: "Nombre del Proyecto",
                          prefixIcon: const Icon(Icons.home_work),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      DropdownButtonFormField<Cliente>(
                        value: clienteSeleccionado,
                        decoration: InputDecoration(
                          labelText: "Cliente",
                          prefixIcon: const Icon(Icons.person),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        items: clientes.map((cliente) {
                          return DropdownMenuItem(
                            value: cliente,
                            child: Text(cliente.nombre),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            clienteSeleccionado = value;
                          });
                        },
                      ),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: presupuestoController,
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
                                labelText: "Presupuesto",
                                prefixIcon: const Icon(Icons.attach_money),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: estado,
                              decoration: InputDecoration(
                                labelText: "Estado",
                                prefixIcon: const Icon(Icons.flag),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: "En Proceso",
                                  child: Text("En Proceso"),
                                ),
                                DropdownMenuItem(
                                  value: "Finalizado",
                                  child: Text("Finalizado"),
                                ),
                                DropdownMenuItem(
                                  value: "Cancelado",
                                  child: Text("Cancelado"),
                                ),
                              ],
                              onChanged: (value) {
                                setState(() {
                                  estado = value!;
                                });
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: fechaInicioController,
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: "Fecha de Inicio",
                                prefixIcon: const Icon(Icons.calendar_today),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onTap: () =>
                                  seleccionarFecha(fechaInicioController),
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: TextField(
                              controller: fechaFinalController,
                              readOnly: true,
                              decoration: InputDecoration(
                                labelText: "Fecha Final (estimada)",
                                prefixIcon: const Icon(Icons.event_available),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onTap: () =>
                                  seleccionarFecha(fechaFinalController),
                            ),
                          ),
                        ],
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
                                    ? "Actualizar Proyecto"
                                    : "Guardar Proyecto",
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
    presupuestoController.dispose();
    fechaInicioController.dispose();
    fechaFinalController.dispose();
    observacionesController.dispose();
    super.dispose();
  }
}
