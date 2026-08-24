import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/empleado.dart';
import '../models/pago.dart';
import '../pdf/pdf_boleta_pago.dart';
import '../utils/mensajes.dart';

/// Comparte la boleta de pago en PDF con el asunto y mensaje formal de
/// correo, para que el usuario elija su aplicación de correo en el
/// panel de compartir del sistema (con el PDF ya adjunto). Un enlace
/// tipo "mailto:" no puede llevar archivos adjuntos, por eso se usa el
/// mismo panel de compartir que WhatsApp — ahí también aparecen las
/// apps de correo instaladas, y sí adjuntan el archivo correctamente.
Future<void> enviarBoletaCorreo(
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

    final nombreArchivo = "Boleta_${empleado.nombre}_${pago.fechaPago}.pdf"
        .replaceAll(" ", "_");

    if (!context.mounted) return;

    await Share.shareXFiles(
      [
        XFile.fromData(
          bytes,
          name: nombreArchivo,
          mimeType: "application/pdf",
        ),
      ],
      subject: Mensajes.asuntoBoleta(),
      text: Mensajes.cuerpoBoleta(empleado.nombre),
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
