import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import 'database.dart';
import 'models/gasto.dart';
import 'models/proyecto.dart';

import 'storage/subir_imagen.dart';
import 'utils/cache_local.dart';
import 'utils/cola_sincronizacion.dart';
import 'utils/colores.dart';
import 'utils/responsive.dart';

import 'widgets/boton_guardar.dart';
import 'widgets/titulo_pagina.dart';

class GastoFormPage extends StatefulWidget {
  final Gasto? gasto;

  const GastoFormPage({super.key, this.gasto});

  @override
  State<GastoFormPage> createState() => _GastoFormPageState();
}

class _GastoFormPageState extends State<GastoFormPage> {
  final categoriaController = TextEditingController();
  final descripcionController = TextEditingController();
  final facturaController = TextEditingController();
  final montoController = TextEditingController();
  final fechaController = TextEditingController();
  final observacionesController = TextEditingController();

  Proyecto? proyectoSeleccionado;

  List<Proyecto> proyectos = [];
  List<Map<String, dynamic>> proveedores = [];
  String? proveedorSeleccionado;

  List<String> get nombresProveedores {
    final nombres = proveedores.map((p) => p["nombre"].toString()).toList();

    if (proveedorSeleccionado != null &&
        !nombres.contains(proveedorSeleccionado)) {
      nombres.insert(0, proveedorSeleccionado!);
    }

    return nombres;
  }

  bool guardando = false;
  bool editando = false;
  bool cargando = true;

  String comprobanteUrl = "";
  Uint8List? comprobantePreview;
  bool subiendoComprobante = false;

  @override
  void initState() {
    super.initState();
    cargarProyectos();
    cargarProveedores();

    if (widget.gasto != null) {
      editando = true;

      categoriaController.text = widget.gasto!.categoria;
      descripcionController.text = widget.gasto!.descripcion;
      if (widget.gasto!.proveedor.isNotEmpty) {
        proveedorSeleccionado = widget.gasto!.proveedor;
      }
      facturaController.text = widget.gasto!.factura;
      montoController.text = widget.gasto!.monto.toString();
      fechaController.text = widget.gasto!.fecha;
      observacionesController.text = widget.gasto!.observaciones;
      comprobanteUrl = widget.gasto!.imagen;
    } else {
      fechaController.text = DateTime.now().toIso8601String().substring(0, 10);
    }
  }

  Future<void> cargarProyectos() async {
    try {
      final datos = await DatabaseService.obtenerProyectos();
      await CacheLocal.guardar('proyectos', datos);

      proyectos = datos.map((e) => Proyecto.fromMap(e)).toList();

      if (widget.gasto?.proyectoId != null) {
        try {
          proyectoSeleccionado = proyectos.firstWhere(
            (p) => p.id == widget.gasto!.proyectoId,
          );
        } catch (_) {}
      }
    } catch (e) {
      debugPrint(e.toString());

      // Sin conexión: se usa la última lista de proyectos guardada
      // en este dispositivo, para poder seguir registrando gastos.
      final cache = await CacheLocal.leer('proyectos');
      if (cache != null) {
        proyectos = cache.map((e) => Proyecto.fromMap(e)).toList();
      }
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  Future<void> cargarProveedores() async {
    try {
      final datos = await DatabaseService.obtenerProveedores();
      await CacheLocal.guardar('proveedores', datos);

      if (mounted) {
        setState(() {
          proveedores = datos;
        });
      }
    } catch (e) {
      debugPrint(e.toString());

      final cache = await CacheLocal.leer('proveedores');
      if (cache != null && mounted) {
        setState(() {
          proveedores = cache;
        });
      }
    }
  }

  Future<void> agregarProveedor() async {
    final controller = TextEditingController();

    final nombre = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Nuevo Proveedor"),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: "Nombre"),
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
      await DatabaseService.insertarProveedor(nombre);

      final datos = await DatabaseService.obtenerProveedores();

      if (!mounted) return;

      setState(() {
        proveedores = datos;
        proveedorSeleccionado = nombre;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text("No se pudo agregar el proveedor: $e")),
        );
    }
  }

  Future<void> guardar() async {
    if (descripcionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese una descripción del gasto")),
        );
      return;
    }

    if ((double.tryParse(montoController.text) ?? 0) <= 0) {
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
      final gasto = Gasto(
        id: widget.gasto?.id,
        proyectoId: proyectoSeleccionado?.id,
        categoria: categoriaController.text.trim(),
        descripcion: descripcionController.text.trim(),
        proveedor: proveedorSeleccionado ?? "",
        factura: facturaController.text.trim(),
        monto: double.tryParse(montoController.text) ?? 0,
        imagen: comprobanteUrl,
        fecha: fechaController.text,
        observaciones: observacionesController.text.trim(),
      );

      final fueOffline = await ColaSincronizacion.intentarOEncolar(
        operacion: () => editando
            ? DatabaseService.actualizarGasto(gasto.id!, gasto.toMap())
            : DatabaseService.insertarGasto(gasto.toMap()),
        tabla: 'gastos',
        tipo: editando ? 'editar' : 'crear',
        datos: gasto.toMap(),
        id: editando ? gasto.id : null,
      );

      if (!mounted) return;

      if (fueOffline) {
        // No se pudo contactar al servidor: el gasto no se pierde,
        // se guardó en este dispositivo y se sube automáticamente en
        // cuanto haya señal.
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                "Sin conexión: el gasto se guardó en este dispositivo y "
                "se subirá automáticamente cuando haya señal",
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

  //=========================================
  // COMPROBANTE (imagen o PDF convertido a imagen)
  //=========================================

  Future<void> seleccionarComprobante() async {
    final resultado = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ["png", "jpg", "jpeg", "pdf"],
      withData: true,
    );

    if (resultado == null || resultado.files.isEmpty) return;

    final archivo = resultado.files.first;

    if (archivo.bytes == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("No se pudo leer el archivo")),
        );
      return;
    }

    setState(() {
      subiendoComprobante = true;
    });

    try {
      final extension = (archivo.extension ?? "").toLowerCase();
      final esPdf = extension == "pdf";

      Uint8List bytesImagen;
      String extensionFinal;
      String contentType;

      if (esPdf) {
        // Convierte la primera página del PDF (ej. el recibo que envía
        // la ferretería por correo) en una imagen PNG.
        final paginas = Printing.raster(archivo.bytes!, pages: [0], dpi: 150);
        final primeraPagina = await paginas.first;
        bytesImagen = await primeraPagina.toPng();
        extensionFinal = "png";
        contentType = "image/png";
      } else {
        bytesImagen = archivo.bytes!;
        extensionFinal = extension.isEmpty ? "jpg" : extension;
        contentType = extensionFinal == "png" ? "image/png" : "image/jpeg";
      }

      final url = await SubirImagen.subir(
        bytesImagen,
        "gasto.$extensionFinal",
        contentType: contentType,
      );

      if (!mounted) return;

      setState(() {
        comprobanteUrl = url;
        comprobantePreview = bytesImagen;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text("No se pudo subir el comprobante: $e")),
        );
    }

    if (mounted) {
      setState(() {
        subiendoComprobante = false;
      });
    }
  }

  void quitarComprobante() {
    setState(() {
      comprobanteUrl = "";
      comprobantePreview = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        title: Text(editando ? "Editar Gasto" : "Nuevo Gasto"),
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
                        titulo: editando ? "Editar Gasto" : "Nuevo Gasto",
                        subtitulo: "Complete la información",
                      ),

                      const SizedBox(height: 25),

                      DropdownButtonFormField<Proyecto>(
                        value: proyectoSeleccionado,
                        decoration: InputDecoration(
                          labelText: "Proyecto",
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
                              child: Text(proyecto.nombre),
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
                              controller: categoriaController,
                              decoration: InputDecoration(
                                labelText: "Categoría",
                                prefixIcon: const Icon(Icons.category),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 20),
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
                                labelText: "Monto",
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

                      TextField(
                        controller: descripcionController,
                        decoration: InputDecoration(
                          labelText: "Descripción",
                          prefixIcon: const Icon(Icons.description),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    initialValue: proveedorSeleccionado,
                                    decoration: InputDecoration(
                                      labelText: "Proveedor",
                                      prefixIcon: const Icon(Icons.store),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(
                                          10,
                                        ),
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
                                        proveedorSeleccionado = value;
                                      });
                                    },
                                  ),
                                ),
                                IconButton(
                                  tooltip: "Agregar proveedor",
                                  onPressed: agregarProveedor,
                                  icon: const Icon(Icons.add_circle),
                                  color: Colores.primario,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: TextField(
                              controller: facturaController,
                              decoration: InputDecoration(
                                labelText: "No. Factura",
                                prefixIcon: const Icon(Icons.receipt),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      Text(
                        "Comprobante",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: context.colorTextoSecundario,
                        ),
                      ),

                      const SizedBox(height: 8),

                      if (subiendoComprobante)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 12),
                              Text("Subiendo comprobante..."),
                            ],
                          ),
                        )
                      else if (comprobanteUrl.isEmpty)
                        OutlinedButton.icon(
                          onPressed: seleccionarComprobante,
                          icon: const Icon(Icons.attach_file),
                          label: const Text(
                            "Adjuntar imagen o PDF de la factura",
                          ),
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: comprobantePreview != null
                                  ? Image.memory(
                                      comprobantePreview!,
                                      width: 90,
                                      height: 90,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.network(
                                      comprobanteUrl,
                                      width: 90,
                                      height: 90,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 90,
                                        height: 90,
                                        color: context.colorFondoSuave,
                                        child: const Icon(
                                          Icons.broken_image,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 15),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: seleccionarComprobante,
                                  icon: const Icon(Icons.swap_horiz),
                                  label: const Text("Cambiar"),
                                ),
                                TextButton.icon(
                                  onPressed: quitarComprobante,
                                  icon: const Icon(
                                    Icons.delete,
                                    color: Colors.red,
                                  ),
                                  label: const Text(
                                    "Quitar",
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                      const SizedBox(height: 20),

                      TextField(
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

                      const SizedBox(height: 20),

                      TextField(
                        controller: observacionesController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: "Observaciones",
                          prefixIcon: const Icon(Icons.notes),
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
                                    ? "Actualizar Gasto"
                                    : "Guardar Gasto",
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
    categoriaController.dispose();
    descripcionController.dispose();
    facturaController.dispose();
    montoController.dispose();
    fechaController.dispose();
    observacionesController.dispose();
    super.dispose();
  }
}
