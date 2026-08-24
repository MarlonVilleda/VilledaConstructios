import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/cliente.dart';
import '../models/factura.dart';
import '../utils/mensajes.dart';

/// Comparte el PDF de la factura con el asunto y mensaje formal de
/// correo (ver nota en enviar_boleta_correo.dart sobre por qué se usa
/// el panel de compartir en vez de un enlace "mailto:").
Future<void> enviarFacturaCorreo(
  BuildContext context, {
  required Cliente cliente,
  required Factura factura,
  required Uint8List pdfBytes,
}) async {
  if (cliente.correo.trim().isEmpty) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text("El cliente no tiene correo registrado")),
      );
    return;
  }

  final nombreArchivo = "Factura_${factura.numero}.pdf".replaceAll(" ", "_");

  await Share.shareXFiles(
    [
      XFile.fromData(pdfBytes, name: nombreArchivo, mimeType: "application/pdf"),
    ],
    subject: Mensajes.asuntoFactura(factura.numero),
    text: Mensajes.cuerpoFactura(
      nombreCliente: cliente.nombre,
      numero: factura.numero,
      total: factura.total,
    ),
  );
}
