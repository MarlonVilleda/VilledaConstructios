import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'database.dart';
import 'models/cliente.dart';

import 'utils/cola_sincronizacion.dart';
import 'utils/colores.dart';
import 'utils/responsive.dart';
import 'utils/validaciones.dart';

import 'widgets/boton_guardar.dart';
import 'widgets/titulo_pagina.dart';

class ClienteFormPage extends StatefulWidget {
  final Cliente? cliente;

  const ClienteFormPage({super.key, this.cliente});

  @override
  State<ClienteFormPage> createState() => _ClienteFormPageState();
}

class _ClienteFormPageState extends State<ClienteFormPage> {
  final nombreController = TextEditingController();

  final empresaController = TextEditingController();

  final telefonoController = TextEditingController();

  final correoController = TextEditingController();

  final direccionController = TextEditingController();

  final duiController = TextEditingController();

  final nitController = TextEditingController();

  final nrcController = TextEditingController();

  final giroController = TextEditingController();

  final observacionesController = TextEditingController();

  String tipoCliente = "Consumidor Final";

  bool guardando = false;

  bool editando = false;

  bool get esEmpresa => tipoCliente == "Credito Fiscal";

  void mostrarError(String mensaje) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  void initState() {
    super.initState();

    if (widget.cliente != null) {
      editando = true;

      nombreController.text = widget.cliente!.nombre;

      empresaController.text = widget.cliente!.empresa;

      telefonoController.text = widget.cliente!.telefono;

      correoController.text = widget.cliente!.correo;

      direccionController.text = widget.cliente!.direccion;

      duiController.text = widget.cliente!.dui;

      nitController.text = widget.cliente!.nit;

      nrcController.text = widget.cliente!.nrc;

      giroController.text = widget.cliente!.giro;

      observacionesController.text = widget.cliente!.observaciones;

      tipoCliente = widget.cliente!.tipoCliente;
    }
  }

  Future<void> guardar() async {
    if (nombreController.text.trim().isEmpty) {
      mostrarError("Ingrese el nombre del cliente");

      return;
    }

    if (esEmpresa) {
      if (empresaController.text.trim().isEmpty) {
        mostrarError("Ingrese el nombre de la empresa");
        return;
      }

      final errorNit = Validaciones.validarNit(nitController.text);
      if (errorNit != null) {
        mostrarError(errorNit);
        return;
      }

      final errorNrc = Validaciones.validarNrc(nrcController.text);
      if (errorNrc != null) {
        mostrarError(errorNrc);
        return;
      }

      if (giroController.text.trim().isEmpty) {
        mostrarError(
          "Ingrese el giro o actividad económica (viene en la tarjeta "
          "de IVA del cliente)",
        );
        return;
      }
    } else {
      final errorDui = Validaciones.validarDui(duiController.text);
      if (errorDui != null) {
        mostrarError(errorDui);
        return;
      }
    }

    final errorCorreo = Validaciones.validarCorreo(correoController.text);
    if (errorCorreo != null) {
      mostrarError(errorCorreo);
      return;
    }

    final errorTelefono = Validaciones.validarTelefono(
      telefonoController.text,
    );
    if (errorTelefono != null) {
      mostrarError(errorTelefono);
      return;
    }

    setState(() {
      guardando = true;
    });

    try {
      Cliente cliente = Cliente(
        id: widget.cliente?.id,

        nombre: nombreController.text,

        empresa: empresaController.text,

        tipoCliente: tipoCliente,

        dui: duiController.text,

        nit: nitController.text,

        nrc: nrcController.text,

        giro: giroController.text,

        telefono: telefonoController.text,

        correo: correoController.text,

        direccion: direccionController.text,

        observaciones: observacionesController.text,
      );
      final fueOffline = await ColaSincronizacion.intentarOEncolar(
        operacion: () => editando
            ? DatabaseService.actualizarCliente(cliente.id!, cliente.toMap())
            : DatabaseService.insertarCliente(cliente.toMap()),
        tabla: 'clientes',
        tipo: editando ? 'editar' : 'crear',
        datos: cliente.toMap(),
        id: editando ? cliente.id : null,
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

        title: Text(editando ? "Editar Cliente" : "Nuevo Cliente"),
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
                  titulo: editando ? "Editar Cliente" : "Nuevo Cliente",

                  subtitulo: "Complete la información",
                ),

                const SizedBox(height: 25),

                TextField(
                  controller: nombreController,

                  decoration: InputDecoration(
                    labelText: "Nombre",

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
                      child: DropdownButtonFormField<String>(
                        value: tipoCliente,

                        decoration: InputDecoration(
                          labelText: "Tipo de Cliente",

                          prefixIcon: const Icon(Icons.badge),

                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),

                        items: const [
                          DropdownMenuItem(
                            value: "Consumidor Final",
                            child: Text("Consumidor Final"),
                          ),

                          DropdownMenuItem(
                            value: "Credito Fiscal",
                            child: Text("Crédito Fiscal"),
                          ),
                        ],

                        onChanged: (value) {
                          setState(() {
                            tipoCliente = value!;
                          });
                        },
                      ),
                    ),

                    const SizedBox(width: 20),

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
                  ],
                ),

                const SizedBox(height: 20),

                // Cliente normal (Consumidor Final): solo DUI.
                // Empresa (Crédito Fiscal): razón social + NIT + NRC.
                if (esEmpresa) ...[
                  TextField(
                    controller: empresaController,

                    decoration: InputDecoration(
                      labelText: "Empresa (razón social)",

                      prefixIcon: const Icon(Icons.business),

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
                          controller: nitController,

                          keyboardType: TextInputType.number,

                          inputFormatters: [NitInputFormatter()],

                          decoration: InputDecoration(
                            labelText: "NIT",

                            hintText: "0000-000000-000-0",

                            prefixIcon: const Icon(Icons.credit_card),

                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 20),

                      Expanded(
                        child: TextField(
                          controller: nrcController,

                          keyboardType: TextInputType.number,

                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[0-9-]'),
                            ),
                          ],

                          decoration: InputDecoration(
                            labelText: "NRC",

                            prefixIcon: const Icon(Icons.assignment),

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
                    controller: giroController,
                    decoration: InputDecoration(
                      labelText: "Giro o Actividad Económica",
                      helperText: "Viene en la tarjeta de IVA del cliente",
                      prefixIcon: const Icon(Icons.engineering),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ] else ...[
                  TextField(
                    controller: duiController,

                    keyboardType: TextInputType.number,

                    inputFormatters: [DuiInputFormatter()],

                    decoration: InputDecoration(
                      labelText: "DUI",

                      hintText: "00000000-0",

                      prefixIcon: const Icon(Icons.badge),

                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                TextField(
                  controller: correoController,

                  decoration: InputDecoration(
                    labelText: "Correo",

                    prefixIcon: const Icon(Icons.email),

                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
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

                  maxLines: 4,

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
                              ? "Actualizar Cliente"
                              : "Guardar Cliente",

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

    empresaController.dispose();

    telefonoController.dispose();

    correoController.dispose();

    direccionController.dispose();

    duiController.dispose();

    nitController.dispose();

    nrcController.dispose();

    giroController.dispose();

    observacionesController.dispose();

    super.dispose();
  }
}
