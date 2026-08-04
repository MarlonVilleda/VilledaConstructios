import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/empleado.dart';
import '../models/pago.dart';

import 'pdf_logo.dart';

/// Genera el PDF de una boleta de pago para un empleado.
class PdfBoletaPago {
  static Future<Uint8List> generar({
    required Pago pago,
    required Empleado empleado,
    required Map<String, dynamic> configuracion,
  }) async {
    final documento = pw.Document();

    final colorPrimario = PdfColor.fromHex("#163A5F");

    final logo = await PdfLogo.cargar(
      url: (configuracion["logo"] ?? "").toString(),
    );

    final empresa = (configuracion["empresa"] ?? "").toString();
    final propietario = (configuracion["propietario"] ?? "").toString();
    final direccionEmpresa = (configuracion["direccion"] ?? "").toString();

    documento.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                if (logo != null) ...[
                  pw.Container(
                    width: 55,
                    height: 55,
                    alignment: pw.Alignment.center,
                    child: pw.Image(logo, fit: pw.BoxFit.contain),
                  ),
                  pw.SizedBox(width: 12),
                ],
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        empresa.isEmpty ? "Villeda Constructions" : empresa,
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: colorPrimario,
                        ),
                      ),
                      if (direccionEmpresa.isNotEmpty)
                        pw.Text(
                          direccionEmpresa,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                    ],
                  ),
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: colorPrimario,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        "BOLETA DE PAGO",
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        "Fecha: ${pago.fechaPago}",
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Divider(color: colorPrimario, thickness: 1.5),
            pw.SizedBox(height: 20),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    "Empleado",
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    empleado.nombre,
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  if (empleado.cargo.isNotEmpty)
                    pw.Text(
                      "Cargo: ${empleado.cargo}",
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  if (empleado.dui.isNotEmpty)
                    pw.Text(
                      "DUI: ${empleado.dui}",
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                ],
              ),
            ),
            pw.SizedBox(height: 25),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: const {
                0: pw.FlexColumnWidth(3),
                1: pw.FlexColumnWidth(1.5),
              },
              children: [
                pw.TableRow(
                  decoration: pw.BoxDecoration(color: colorPrimario),
                  children: [
                    _celdaEncabezado("Concepto"),
                    _celdaEncabezado("Valor"),
                  ],
                ),
                _filaTabla("Semana", pago.semana.isEmpty ? "-" : pago.semana),
                _filaTabla("Días trabajados", pago.diasTrabajados.toString()),
                _filaTabla(
                  "Pago por día",
                  "\$${pago.pagoDia.toStringAsFixed(2)}",
                ),
                _filaTabla(
                  "Total a pagar",
                  "\$${pago.total.toStringAsFixed(2)}",
                  destacado: true,
                ),
              ],
            ),
            if (pago.observaciones.trim().isNotEmpty) ...[
              pw.SizedBox(height: 15),
              pw.Text(
                "Observaciones:",
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                pago.observaciones,
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
            pw.SizedBox(height: 60),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  children: [
                    pw.Container(
                      width: 180,
                      height: 1,
                      color: PdfColors.grey700,
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      propietario.isEmpty ? "Autorizado por" : propietario,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
                pw.Column(
                  children: [
                    pw.Container(
                      width: 180,
                      height: 1,
                      color: PdfColors.grey700,
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      "Recibí conforme",
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return documento.save();
  }

  static pw.Widget _celdaEncabezado(String texto) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: pw.Text(
        texto,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );
  }

  static pw.TableRow _filaTabla(
    String etiqueta,
    String valor, {
    bool destacado = false,
  }) {
    return pw.TableRow(
      decoration: destacado
          ? const pw.BoxDecoration(color: PdfColors.grey100)
          : null,
      children: [
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          child: pw.Text(
            etiqueta,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: destacado ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ),
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          child: pw.Text(
            valor,
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
