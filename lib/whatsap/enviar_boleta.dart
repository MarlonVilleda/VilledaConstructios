import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/empleado.dart';
import '../models/pago.dart';
import '../pdf/pdf_boleta_pago.dart';

/// Genera la boleta de pago en PDF y abre el panel de compartir del
/// sistema (con el PDF ya adjunto) para enviarla por WhatsApp al
/// empleado. WhatsApp no permite adjuntar archivos automáticamente solo
/// con un enlace, así que el usuario elige WhatsApp en el panel y solo
/// selecciona el contacto y presiona enviar.
Future<void> enviarBoletaWhatsApp(
  BuildContext context, {
  required Empleado empleado,
  required Pago pago,
  required Map<String, dynamic> configuracion,
}) async {
  try {
    final bytes = await PdfBoletaPago.generar(
      pago: pago,
      empleado: empleado,
      configuracion: configuracion,
    );

    final directorio = await Directory.systemTemp.createTemp("boleta_pago");
    final nombreArchivo = "Boleta_${empleado.nombre}_${pago.fechaPago}.pdf"
        .replaceAll(" ", "_");
    final archivo = File("${directorio.path}/$nombreArchivo");
    await archivo.writeAsBytes(bytes);

    final telefono = empleado.telefono.trim();
    final mensaje = telefono.isEmpty
        ? "Boleta de pago de ${empleado.nombre}. Selecciona WhatsApp para enviarla."
        : "Boleta de pago de ${empleado.nombre} (tel. $telefono). "
              "Selecciona WhatsApp para enviarla.";

    if (!context.mounted) return;

    await Share.shareXFiles(
      [XFile(archivo.path)],
      subject: nombreArchivo,
      text: mensaje,
    );
  } catch (e) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(content: Text("No se pudo compartir la boleta: $e")),
      );
  }
}
