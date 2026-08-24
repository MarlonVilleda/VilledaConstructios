import 'package:flutter/material.dart';

import 'database.dart';

import 'utils/colores.dart';
import 'widgets/titulo_pagina.dart';

/// Bitácora de auditoría (solo admin): quién creó, editó o borró cada
/// registro clave del sistema. Requiere haber corrido
/// supabase_migracion_auditoria.sql.
class AuditoriaPage extends StatefulWidget {
  const AuditoriaPage({super.key});

  @override
  State<AuditoriaPage> createState() => _AuditoriaPageState();
}

class _AuditoriaPageState extends State<AuditoriaPage> {
  List<Map<String, dynamic>> eventos = [];

  bool cargando = true;
  String? error;

  @override
  void initState() {
    super.initState();
    cargarEventos();
  }

  Future<void> cargarEventos() async {
    setState(() {
      cargando = true;
      error = null;
    });

    try {
      eventos = await DatabaseService.obtenerAuditoria();
    } catch (e) {
      error =
          "No se pudo cargar la bitácora. ¿Ya corriste "
          "supabase_migracion_auditoria.sql? ($e)";
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Bitácora de Auditoría"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: "Actualizar",
            icon: const Icon(Icons.refresh),
            onPressed: cargarEventos,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const TituloPagina(
              titulo: "Bitácora de Auditoría",
              subtitulo: "Quién creó, editó o borró cada registro clave",
            ),
            const SizedBox(height: 20),
            if (cargando)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (error != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ),
              )
            else if (eventos.isEmpty)
              const Expanded(
                child: Center(
                  child: Text(
                    "Todavía no hay eventos registrados",
                    style: TextStyle(color: Colors.grey),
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
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                          context.colorFondoSuave,
                        ),
                        columns: const [
                          DataColumn(
                            label: Text(
                              "Fecha",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Usuario",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Acción",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Tabla",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Registro",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              "Detalle",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                        rows: eventos.map((evento) {
                          return DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  evento["creado_en"]?.toString().substring(
                                        0,
                                        19,
                                      ) ??
                                      "",
                                ),
                              ),
                              DataCell(Text(evento["usuario"]?.toString() ?? "")),
                              DataCell(Text(evento["accion"]?.toString() ?? "")),
                              DataCell(Text(evento["tabla"]?.toString() ?? "")),
                              DataCell(
                                Text(evento["registro_id"]?.toString() ?? ""),
                              ),
                              DataCell(Text(evento["detalle"]?.toString() ?? "")),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
