import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../utils/colores.dart';
import '../utils/guardar_archivo.dart';
import '../widgets/titulo_pagina.dart';

import 'backup.dart';
import 'restore.dart';

class BackupPage extends StatefulWidget {
  const BackupPage({super.key});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  bool generandoRespaldo = false;
  bool restaurando = false;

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
              width: 650,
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
