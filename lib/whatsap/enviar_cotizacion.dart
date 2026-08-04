import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/cliente.dart';
import '../models/cotizacion.dart';

/// Abre WhatsApp (app o web) con un mensaje ya redactado para el cliente
/// y, a continuación, abre el panel de compartir del sistema con el PDF
/// de la cotización ya adjunto. WhatsApp no permite adjuntar archivos
/// automáticamente solo con un enlace, así que el usuario elige WhatsApp
/// en el panel y selecciona el mismo contacto para enviarlo.
Future<void> enviarCotizacionWhatsApp(
  BuildContext context, {
  required Cliente cliente,
  required Cotizacion cotizacion,
  required Uint8List pdfBytes,
}) async {
  final telefono = _numeroWhatsApp(cliente.telefono);

  if (telefono == null) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text("El cliente no tiene un teléfono válido")),
      );
    return;
  }

  final mensaje =
      "Hola ${cliente.nombre}, le compartimos la cotización "
      "${cotizacion.numero} por un total de "
      "\$${cotizacion.total.toStringAsFixed(2)}. "
      "Le adjuntamos el PDF a continuación. ¡Gracias por su preferencia!";

  final uri = Uri.https("wa.me", "/$telefono", {"text": mensaje});

  final abierto = await launchUrl(uri, mode: LaunchMode.externalApplication);

  if (!abierto) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text("No se pudo abrir WhatsApp")),
        );
    }
    return;
  }

  final directorio = await Directory.systemTemp.createTemp("cotizacion_pdf");
  final nombreArchivo = "Cotizacion_${cotizacion.numero}.pdf".replaceAll(
    " ",
    "_",
  );
  final archivo = File("${directorio.path}/$nombreArchivo");
  await archivo.writeAsBytes(pdfBytes);

  await Share.shareXFiles(
    [XFile(archivo.path)],
    subject: nombreArchivo,
    text:
        "PDF de la cotización ${cotizacion.numero} para ${cliente.nombre}. "
        "Selecciona WhatsApp para adjuntarlo al chat.",
  );
}

/// Limpia el teléfono y le agrega el código de país de El Salvador (503)
/// si hace falta. Devuelve null si no hay un número usable.
String? _numeroWhatsApp(String telefono) {
  final digitos = telefono.replaceAll(RegExp(r'[^0-9]'), '');

  if (digitos.isEmpty) return null;

  if (digitos.length == 8) return "503$digitos";

  return digitos;
}
