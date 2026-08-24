import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../utils/colores.dart';
import '../utils/guardar_archivo.dart';
import '../utils/responsive.dart';
import '../widgets/titulo_pagina.dart';

import 'backup.dart';
import 'respaldo_automatico.dart';
import 'restore.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  bool generandoRespaldo = false;
  bool restaurando = false;
  bool descargandoUltimo = false;

  String? ultimoRespaldoTexto;
  bool hayRespaldoEnStorage = false;

  @override
  void initState() {
    super.initState();
    cargarUltimoRespaldo();
  }

  /// Lee directamente el bucket "respaldos" en Supabase Storage (no
  /// solo la fecha guardada en configuracion), para mostrar siempre
  /// el estado real: el archivo más reciente que exista ahí, y nada
  /// más aunque hubiera varios.
  Future<void> cargarUltimoRespaldo() async {
    final info = await RespaldoAutomatico.obtenerInfoUltimoRespaldo();

    if (!mounted) return;

    if (info == null) {
      setState(() {
        ultimoRespaldoTexto = "Todavía no hay un respaldo en Storage";
        hayRespaldoEnStorage = false;
      });
      return;
    }

    final fechaTexto = info.updatedAt ?? info.createdAt;
    final fecha = fechaTexto == null ? null : DateTime.tryParse(fechaTexto);

    setState(() {
      hayRespaldoEnStorage = true;
      ultimoRespaldoTexto = fecha == null
          ? "Último respaldo: ${info.name}"
          : "Último respaldo: ${info.name} · "
                "${fecha.toLocal().toString().substring(0, 16)}";
    });
  }

  Future<void> descargarUltimoDeStorage() async {
    setState(() {
      descargandoUltimo = true;
    });

    try {
      final bytes = await RespaldoAutomatico.descargarUltimoRespaldo();

      if (!mounted) return;

      if (bytes == null) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text("No se encontró ningún respaldo en Storage"),
            ),
          );
      } else {
        final guardado = await guardarArchivo(
          bytes: bytes,
          nombreArchivo: RespaldoAutomatico.nombreArchivo,
          extensiones: ["json"],
          dialogTitle: "Guardar último respaldo",
        );

        if (!mounted) return;

        if (guardado) {
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              const SnackBar(content: Text("Respaldo descargado")),
            );
        }
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        descargandoUltimo = false;
      });
    }
  }

  Future<void> generarRespaldo() async {
    setState(() {
      generandoRespaldo = true;
    });

    try {
      final bytes = await Backup.generarBytes();

      final fecha = DateTime.now().toIso8601String().substring(0, 10);

      final guardado = await guardarArchivo(
        bytes: bytes,
        nombreArchivo: "respaldo_villeda_$fecha.json",
        extensiones: ["json"],
        dialogTitle: "Guardar respaldo",
      );

      if (!mounted) return;

      if (!guardado) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(const SnackBar(content: Text("Respaldo cancelado")));
      } else {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(content: Text("Respaldo generado correctamente")),
          );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(content: Text("Error al generar el respaldo: $e")),
        );
    }

    if (mounted) {
      setState(() {
        generandoRespaldo = false;
      });
    }
  }

  Future<void> restaurarRespaldo() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Restaurar Respaldo"),
        content: const Text(
          "Esto agregará (o actualizará, si coincide el ID) los registros "
          "del archivo de respaldo en la base de datos actual. No se "
          "borra ningún registro existente.\n\n"
          "¿Desea continuar?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancelar"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text("Restaurar"),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    final resultado = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ["json"],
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
      restaurando = true;
    });

    try {
      final respaldo = Restore.parsear(archivo.bytes!);

      await Restore.restaurar(respaldo);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Respaldo restaurado correctamente")),
        );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text("Error al restaurar: $e")));
    }

    if (mounted) {
      setState(() {
        restaurando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Respaldo y Restauración"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: SingleChildScrollView(
            child: Container(
              width: anchoTarjeta(context, 650),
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
                  const TituloPagina(
                    titulo: "Respaldo y Restauración",
                    subtitulo:
                        "Guarda una copia de toda la información o "
                        "restaura un respaldo anterior",
                  ),

                  const SizedBox(height: 25),

                  if (ultimoRespaldoTexto != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule,
                            color: Color(0xff163A5F),
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ultimoRespaldoTexto!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          if (hayRespaldoEnStorage)
                            TextButton.icon(
                              onPressed: descargandoUltimo
                                  ? null
                                  : descargarUltimoDeStorage,
                              icon: descargandoUltimo
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.download, size: 18),
                              label: const Text("Descargar"),
                            ),
                        ],
                      ),
                    ),

                  Card(
                    color: Colors.blue.shade50,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.backup, color: Color(0xff163A5F)),
                              SizedBox(width: 10),
                              Text(
                                "Generar Respaldo",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Descarga un archivo .json con toda la "
                            "información del sistema (clientes, "
                            "productos, empleados, proyectos, gastos, "
                            "cotizaciones, facturas y pagos).",
                            style: TextStyle(color: Colors.black87),
                          ),
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: generandoRespaldo
                                  ? null
                                  : generarRespaldo,
                              icon: generandoRespaldo
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.download),
                              label: const Text("Generar y Descargar"),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Card(
                    color: Colors.orange.shade50,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.restore, color: Colors.orange),
                              SizedBox(width: 10),
                              Text(
                                "Restaurar Respaldo",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Selecciona un archivo .json generado "
                            "anteriormente. Los registros del respaldo "
                            "se agregan o actualizan; no se borra nada "
                            "de lo que ya existe.",
                            style: TextStyle(color: Colors.black87),
                          ),
                          const SizedBox(height: 15),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: restaurando ? null : restaurarRespaldo,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                foregroundColor: Colors.white,
                              ),
                              icon: restaurando
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.upload_file),
                              label: const Text("Seleccionar y Restaurar"),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
