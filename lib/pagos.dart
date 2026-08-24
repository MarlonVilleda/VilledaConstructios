import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import 'database.dart';

import 'models/empleado.dart';
import 'models/pago.dart';

import 'pdf/pdf_boleta_pago.dart';
import 'whatsap/enviar_boleta.dart';

import 'utils/cache_local.dart';
import 'utils/cola_sincronizacion.dart';
import 'utils/sesion_actual.dart';

import 'widgets/titulo_pagina.dart';

class PagosEmpleadoPage extends StatefulWidget {
  final Empleado empleado;

  const PagosEmpleadoPage({super.key, required this.empleado});

  @override
  State<PagosEmpleadoPage> createState() => _PagosEmpleadoPageState();
}

class _PagosEmpleadoPageState extends State<PagosEmpleadoPage> {
  List<Pago> pagos = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarPagos();
  }

  Future<void> cargarPagos() async {
    setState(() {
      cargando = true;
    });

    final claveCache = 'pagos_${widget.empleado.id}';

    try {
      final datos = await DatabaseService.obtenerPagos(widget.empleado.id!);
      await CacheLocal.guardar(claveCache, datos);

      pagos = datos.map((e) => Pago.fromMap(e)).toList();
    } catch (e) {
      final cache = await CacheLocal.leer(claveCache);

      if (cache != null) {
        pagos = cache.map((e) => Pago.fromMap(e)).toList();
      } else if (mounted) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  double get totalPagado {
    return pagos.fold(0, (suma, pago) => suma + pago.total);
  }

  Future<void> registrarPago() async {
    final resultado = await showDialog<Pago>(
      context: context,
      builder: (_) => _DialogoRegistrarPago(empleado: widget.empleado),
    );

    if (resultado == null) return;

    try {
      final fueOffline = await ColaSincronizacion.intentarOEncolar(
        operacion: () => DatabaseService.insertarPago(resultado.toMap()),
        tabla: 'pagos',
        tipo: 'crear',
        datos: resultado.toMap(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              fueOffline
                  ? "Sin conexión: el pago se guardó en este dispositivo "
                        "y se subirá cuando haya señal"
                  : "Pago registrado correctamente",
            ),
          ),
        );

      cargarPagos();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> editarPago(Pago pago) async {
    final resultado = await showDialog<Pago>(
      context: context,
      builder: (_) => _DialogoRegistrarPago(
        empleado: widget.empleado,
        pago: pago,
      ),
    );

    if (resultado == null) return;

    try {
      final fueOffline = await ColaSincronizacion.intentarOEncolar(
        operacion: () =>
            DatabaseService.actualizarPago(pago.id!, resultado.toMap()),
        tabla: 'pagos',
        tipo: 'editar',
        datos: resultado.toMap(),
        id: pago.id,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              fueOffline
                  ? "Sin conexión: se guardó en este dispositivo y se "
                        "subirá cuando haya señal"
                  : "Pago actualizado correctamente",
            ),
          ),
        );

      cargarPagos();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> eliminarPago(Pago pago) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Pago"),
        content: const Text("¿Desea eliminar este pago?"),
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
      await DatabaseService.eliminarPago(pago.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Pago eliminado correctamente")),
        );

      cargarPagos();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> generarBoleta(Pago pago) async {
    try {
      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final bytes = await PdfBoletaPago.generar(
        pago: pago,
        empleado: widget.empleado,
        configuracion: configuracion,
      );

      if (!mounted) return;

      await Printing.layoutPdf(
        onLayout: (formato) async => bytes,
        name: "Boleta_${widget.empleado.nombre}_${pago.fechaPago}.pdf",
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> enviarBoletaPorWhatsApp(Pago pago) async {
    final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

    if (!mounted) return;

    await enviarBoletaWhatsApp(
      context,
      empleado: widget.empleado,
      pago: pago,
      configuracion: configuracion,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Pagos de ${widget.empleado.nombre}"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: registrarPago,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Registrar Pago"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TituloPagina(
              titulo: "Pagos de ${widget.empleado.nombre}",
              subtitulo:
                  "${widget.empleado.cargo} · "
                  "Pago por día: \$${widget.empleado.pagoDia.toStringAsFixed(2)}",
            ),
            const SizedBox(height: 15),
            Text(
              "Total pagado: \$${totalPagado.toStringAsFixed(2)}",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xff163A5F),
                fontSize: 18,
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
                    side: const BorderSide(color: Color(0xffE2E8F0)),
                  ),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(10),
                    itemCount: pagos.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, index) {
                      final pago = pagos[index];

                      return ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xffE3EAF2),
                          child: Icon(Icons.payments, color: Color(0xff163A5F)),
                        ),
                        title: Text(
                          pago.semana.isEmpty
                              ? "Pago del ${pago.fechaPago}"
                              : pago.semana,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          "${pago.fechaPago} · ${pago.diasTrabajados} día(s) "
                          "x \$${pago.pagoDia.toStringAsFixed(2)}",
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "\$${pago.total.toStringAsFixed(2)}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                                fontSize: 16,
                              ),
                            ),
                            IconButton(
                              tooltip: "Editar",
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.blueGrey,
                              ),
                              onPressed: () => editarPago(pago),
                            ),
                            IconButton(
                              tooltip: "Boleta PDF",
                              icon: const Icon(
                                Icons.picture_as_pdf,
                                color: Colors.deepOrange,
                              ),
                              onPressed: () => generarBoleta(pago),
                            ),
                            IconButton(
                              tooltip: "Enviar por WhatsApp",
                              icon: const Icon(
                                Icons.chat,
                                color: Colors.green,
                              ),
                              onPressed: () => enviarBoletaPorWhatsApp(pago),
                            ),
                            if (SesionActual.esAdmin)
                              IconButton(
                                tooltip: "Eliminar",
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () => eliminarPago(pago),
                              ),
                          ],
                        ),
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

class _DialogoRegistrarPago extends StatefulWidget {
  final Empleado empleado;
  final Pago? pago;

  const _DialogoRegistrarPago({required this.empleado, this.pago});

  @override
  State<_DialogoRegistrarPago> createState() => _DialogoRegistrarPagoState();
}

class _DialogoRegistrarPagoState extends State<_DialogoRegistrarPago> {
  final semanaController = TextEditingController();
  final fechaController = TextEditingController();
  final diasController = TextEditingController(text: "6");
  final pagoDiaController = TextEditingController();
  final totalController = TextEditingController();
  final observacionesController = TextEditingController();

  bool get editando => widget.pago != null;

  double get total => double.tryParse(totalController.text) ?? 0;

  void calcularTotal() {
    final dias = int.tryParse(diasController.text) ?? 0;
    final pagoDia = double.tryParse(pagoDiaController.text) ?? 0;
    totalController.text = (dias * pagoDia).toStringAsFixed(2);
  }

  @override
  void initState() {
    super.initState();

    final pago = widget.pago;

    if (pago != null) {
      semanaController.text = pago.semana;
      fechaController.text = pago.fechaPago;
      diasController.text = pago.diasTrabajados.toString();
      pagoDiaController.text = pago.pagoDia.toString();
      totalController.text = pago.total.toStringAsFixed(2);
      observacionesController.text = pago.observaciones;
    } else {
      fechaController.text = DateTime.now().toIso8601String().substring(
        0,
        10,
      );
      pagoDiaController.text = widget.empleado.pagoDia.toString();

      calcularTotal();
    }

    semanaController.addListener(() => setState(() {}));
    diasController.addListener(() => setState(() {}));
    pagoDiaController.addListener(() => setState(() {}));
    totalController.addListener(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(editando ? "Editar Pago" : "Registrar Pago"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: semanaController,
              decoration: const InputDecoration(
                labelText: "Semana",
                hintText: "Ej. Semana del 1 al 6 de agosto",
              ),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: fechaController,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: "Fecha de pago",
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
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: diasController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: "Días trabajados",
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: TextField(
                    controller: pagoDiaController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: "Pago por día",
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            TextField(
              controller: observacionesController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: "Observaciones"),
            ),
            const SizedBox(height: 15),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: totalController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff163A5F),
                    ),
                    decoration: const InputDecoration(
                      labelText: "Monto a pagar",
                      prefixIcon: Icon(Icons.attach_money),
                      helperText:
                          "Días × pago por día; cámbialo si hay un extra",
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  tooltip: "Calcular (días × pago por día)",
                  icon: const Icon(Icons.calculate),
                  onPressed: calcularTotal,
                ),
              ],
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
            if (total <= 0) {
              ScaffoldMessenger.of(context)
                ..clearSnackBars()
                ..showSnackBar(
                  const SnackBar(content: Text("Ingrese un monto a pagar")),
                );
              return;
            }

            Navigator.pop(
              context,
              Pago(
                id: widget.pago?.id,
                empleadoId: widget.empleado.id!,
                semana: semanaController.text.trim(),
                fechaPago: fechaController.text,
                diasTrabajados: int.tryParse(diasController.text) ?? 0,
                pagoDia: double.tryParse(pagoDiaController.text) ?? 0,
                total: total,
                observaciones: observacionesController.text.trim(),
              ),
            );
          },
          icon: const Icon(Icons.save),
          label: Text(editando ? "Actualizar" : "Guardar"),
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
    semanaController.dispose();
    fechaController.dispose();
    diasController.dispose();
    pagoDiaController.dispose();
    totalController.dispose();
    observacionesController.dispose();
    super.dispose();
  }
}
