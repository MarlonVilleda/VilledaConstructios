import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'database.dart';
import 'storage/subir_logo.dart';
import 'utils/colores.dart';
import 'utils/responsive.dart';
import 'utils/validaciones.dart';

class ConfiguracionPage extends StatefulWidget {
  const ConfiguracionPage({super.key});

  @override
  State<ConfiguracionPage> createState() => _ConfiguracionPageState();
}

class _ConfiguracionPageState extends State<ConfiguracionPage> {
  final empresaController = TextEditingController();
  final propietarioController = TextEditingController();
  final telefonoController = TextEditingController();
  final correoController = TextEditingController();
  final direccionController = TextEditingController();
  final nitController = TextEditingController();
  final nrcController = TextEditingController();

  bool cargando = false;
  bool subiendoLogo = false;

  String logoUrl = "";

  @override
  void initState() {
    super.initState();
    cargarConfiguracion();
  }

  Future<void> cargarConfiguracion() async {
    setState(() {
      cargando = true;
    });

    try {
      final datos = await DatabaseService.obtenerConfiguracion();

      if (datos != null) {
        empresaController.text = datos["empresa"] ?? "";

        propietarioController.text = datos["propietario"] ?? "";

        telefonoController.text = datos["telefono"] ?? "";

        correoController.text = datos["correo"] ?? "";

        direccionController.text = datos["direccion"] ?? "";

        nitController.text = datos["nit"] ?? "";

        nrcController.text = datos["nrc"] ?? "";

        logoUrl = datos["logo"] ?? "";
      }
    } catch (e) {
      debugPrint(e.toString());
    }

    if (mounted) {
      setState(() {
        cargando = false;
      });
    }
  }

  Future<void> guardarConfiguracion() async {
    if (empresaController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Ingrese el nombre de la empresa")),
        );

      return;
    }

    final errorCorreo = Validaciones.validarCorreo(correoController.text);
    if (errorCorreo != null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(errorCorreo)));
      return;
    }

    final errorTelefono = Validaciones.validarTelefono(
      telefonoController.text,
    );
    if (errorTelefono != null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(errorTelefono)));
      return;
    }

    setState(() {
      cargando = true;
    });

    try {
      await DatabaseService.guardarConfiguracion({
        "id": 1,

        "empresa": empresaController.text,

        "propietario": propietarioController.text,

        "telefono": telefonoController.text,

        "correo": correoController.text,

        "direccion": direccionController.text,

        "nit": nitController.text,

        "nrc": nrcController.text,

        "logo": logoUrl,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Configuración guardada correctamente")),
        );
    } catch (e) {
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

  Future<void> subirLogo() async {
    final resultado = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ["png", "jpg", "jpeg"],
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
      subiendoLogo = true;
    });

    try {
      final extension = (archivo.extension ?? "png").toLowerCase();

      final url = await SubirLogo.subir(archivo.bytes as Uint8List, extension);

      await DatabaseService.guardarConfiguracion({
        "id": 1,
        "empresa": empresaController.text,
        "propietario": propietarioController.text,
        "telefono": telefonoController.text,
        "correo": correoController.text,
        "direccion": direccionController.text,
        "nit": nitController.text,
        "nrc": nrcController.text,
        "logo": url,
      });

      if (!mounted) return;

      setState(() {
        logoUrl = url;
      });

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("Logo actualizado correctamente")),
        );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text("No se pudo subir el logo: $e")));
    }

    if (mounted) {
      setState(() {
        subiendoLogo = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Configuración"),
        backgroundColor: const Color(0xff163A5F),
        foregroundColor: Colors.white,
        centerTitle: true,
      ),

      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Container(
                  width: anchoTarjeta(context, 750),
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: context.colorFondoTarjeta,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(blurRadius: 12, color: Colors.black12),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.business,
                            color: Colores.primario,
                            size: 40,
                          ),

                          const SizedBox(width: 15),

                          Text(
                            "Datos de la Empresa",
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: context.colorTextoPrincipal,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),

                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: logoUrl.isEmpty
                                ? Image.asset(
                                    "assets/images/logo.png",
                                    width: 90,
                                    height: 90,
                                    fit: BoxFit.cover,
                                  )
                                : Image.network(
                                    logoUrl,
                                    width: 90,
                                    height: 90,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Image.asset(
                                      "assets/images/logo.png",
                                      width: 90,
                                      height: 90,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                          ),

                          const SizedBox(width: 20),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Logo de la empresa",
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  logoUrl.isEmpty
                                      ? "Usando el logo predeterminado"
                                      : "Logo personalizado activo",
                                  style: TextStyle(
                                    color: context.colorTextoSecundario,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  onPressed: subiendoLogo ? null : subirLogo,
                                  icon: subiendoLogo
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.image),
                                  label: const Text("Cambiar logo"),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),

                      TextField(
                        controller: empresaController,
                        decoration: InputDecoration(
                          labelText: "Nombre de la empresa",
                          prefixIcon: const Icon(Icons.business),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      TextField(
                        controller: propietarioController,
                        decoration: InputDecoration(
                          labelText: "Propietario",
                          prefixIcon: const Icon(Icons.person),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: telefonoController,
                              decoration: InputDecoration(
                                labelText: "Teléfono",
                                prefixIcon: const Icon(Icons.phone),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 15),

                          Expanded(
                            child: TextField(
                              controller: correoController,
                              decoration: InputDecoration(
                                labelText: "Correo",
                                prefixIcon: const Icon(Icons.email),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),
                      TextField(
                        controller: direccionController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: "Dirección",
                          prefixIcon: const Icon(Icons.location_on),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: nitController,
                              decoration: InputDecoration(
                                labelText: "NIT",
                                prefixIcon: const Icon(Icons.badge),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 15),

                          Expanded(
                            child: TextField(
                              controller: nrcController,
                              decoration: InputDecoration(
                                labelText: "NRC",
                                prefixIcon: const Icon(Icons.credit_card),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),

                      const Divider(),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton.icon(
                          onPressed: guardarConfiguracion,
                          icon: const Icon(Icons.save),
                          label: const Text(
                            "Guardar Configuración",
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xff163A5F),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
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
    empresaController.dispose();
    propietarioController.dispose();
    telefonoController.dispose();
    correoController.dispose();
    direccionController.dispose();
    nitController.dispose();
    nrcController.dispose();

    super.dispose();
  }
}
