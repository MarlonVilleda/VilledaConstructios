import 'package:flutter/material.dart';

import 'database.dart';
import 'models/empleado.dart';
import 'empleado_form.dart';
import 'pagos.dart';

import 'utils/colores.dart';
import 'utils/sesion_actual.dart';

import 'widgets/buscador.dart';
import 'widgets/resumen_gasto_semanal.dart';
import 'widgets/titulo_pagina.dart';

class EmpleadosPage extends StatefulWidget {
  const EmpleadosPage({super.key});

  @override
  State<EmpleadosPage> createState() => _EmpleadosPageState();
}

class _EmpleadosPageState extends State<EmpleadosPage> {
  final buscarController = TextEditingController();

  List<Empleado> empleados = [];
  List<Empleado> empleadosFiltrados = [];

  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarEmpleados();
  }

  Future<void> cargarEmpleados() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerEmpleados();

      empleados = datos.map((e) => Empleado.fromMap(e)).toList();
      empleadosFiltrados = List.from(empleados);
    } catch (e) {
      debugPrint(e.toString());

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  void buscarEmpleado(String texto) {
    if (texto.trim().isEmpty) {
      setState(() {
        empleadosFiltrados = List.from(empleados);
      });
      return;
    }

    final busqueda = texto.toLowerCase();

    setState(() {
      empleadosFiltrados = empleados.where((empleado) {
        return empleado.nombre.toLowerCase().contains(busqueda) ||
            empleado.cargo.toLowerCase().contains(busqueda) ||
            empleado.dui.toLowerCase().contains(busqueda);
      }).toList();
    });
  }

  Future<void> nuevoEmpleado() async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EmpleadoFormPage()),
    );

    if (resultado == true) {
      cargarEmpleados();
    }
  }

  Future<void> editarEmpleado(Empleado empleado) async {
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EmpleadoFormPage(empleado: empleado)),
    );

    if (resultado == true) {
      cargarEmpleados();
    }
  }

  Future<void> eliminarEmpleado(Empleado empleado) async {
    final eliminar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar Empleado"),
        content: Text("¿Desea eliminar a ${empleado.nombre}?"),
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
      await DatabaseService.eliminarEmpleado(empleado.id!);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Empleado eliminado correctamente")),
        );

      cargarEmpleados();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Empleados"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: nuevoEmpleado,
        backgroundColor: const Color(0xff163A5F),
        icon: const Icon(Icons.add),
        label: const Text("Nuevo Empleado"),
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const TituloPagina(
                    titulo: "Empleados",
                    subtitulo: "Administración de personal",
                  ),
                  const SizedBox(height: 20),
                  const ResumenGastoSemanal(),
                  const SizedBox(height: 20),
                  Buscador(
                    controller: buscarController,
                    hint: "Buscar empleado...",
                    onChanged: buscarEmpleado,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "${empleadosFiltrados.length} empleado(s)",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: context.colorTextoSecundario,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (empleadosFiltrados.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(30),
                        child: Center(
                          child: Text(
                            "No hay empleados registrados",
                            style: TextStyle(
                              color: context.colorTextoSecundario,
                            ),
                          ),
                        ),
                      ),
                    )
                  else
                    Card(
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: empleadosFiltrados.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: context.colorBorde),
                        itemBuilder: (context, index) {
                          final empleado = empleadosFiltrados[index];
                          return _FilaEmpleado(
                            empleado: empleado,
                            onEditar: () => editarEmpleado(empleado),
                            onEliminar: () => eliminarEmpleado(empleado),
                            onPagos: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      PagosEmpleadoPage(empleado: empleado),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 90),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    buscarController.dispose();
    super.dispose();
  }
}

class _FilaEmpleado extends StatelessWidget {
  final Empleado empleado;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;
  final VoidCallback onPagos;

  const _FilaEmpleado({
    required this.empleado,
    required this.onEditar,
    required this.onEliminar,
    required this.onPagos,
  });

  String get _iniciales {
    final partes = empleado.nombre.trim().split(RegExp(r'\s+'));
    if (partes.isEmpty || partes.first.isEmpty) return "?";
    final primera = partes.first[0];
    final segunda = partes.length > 1 && partes[1].isNotEmpty
        ? partes[1][0]
        : "";
    return (primera + segunda).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onEditar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xff163A5F),
              child: Text(
                _iniciales,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    empleado.nombre,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: context.colorTextoPrincipal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    empleado.cargo.isEmpty ? "Sin cargo" : empleado.cargo,
                    style: TextStyle(
                      color: context.colorTextoSecundario,
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (MediaQuery.of(context).size.width > 700)
              Expanded(
                flex: 2,
                child: Text(
                  empleado.telefono.isEmpty ? "—" : empleado.telefono,
                  style: TextStyle(color: context.colorTextoSecundario),
                ),
              ),
            Expanded(
              flex: 2,
              child: Text(
                "\$${empleado.pagoDia.toStringAsFixed(2)} / día",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: context.colorTextoPrincipal,
                ),
              ),
            ),
            SizedBox(
              width: 90,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    empleado.activo ? Icons.check_circle : Icons.cancel,
                    color: empleado.activo
                        ? const Color(0xff22C55E)
                        : const Color(0xffEF4444),
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    empleado.activo ? "Activo" : "Inactivo",
                    style: TextStyle(
                      fontSize: 11,
                      color: empleado.activo
                          ? const Color(0xff22C55E)
                          : const Color(0xffEF4444),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: "Pagos",
                  icon: const Icon(
                    Icons.payments,
                    color: Color(0xff22C55E),
                    size: 20,
                  ),
                  onPressed: onPagos,
                ),
                IconButton(
                  tooltip: "Editar",
                  icon: const Icon(
                    Icons.edit,
                    color: Color(0xff2563EB),
                    size: 20,
                  ),
                  onPressed: onEditar,
                ),
                if (SesionActual.esAdmin)
                  IconButton(
                    tooltip: "Eliminar",
                    icon: const Icon(
                      Icons.delete,
                      color: Color(0xffEF4444),
                      size: 20,
                    ),
                    onPressed: onEliminar,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
