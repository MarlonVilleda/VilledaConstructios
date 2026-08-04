import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'pdf_logo.dart';

/// Genera un PDF tabular genérico para los reportes (clientes, gastos,
/// ingresos, etc.). Recibe columnas/filas ya formateadas; cada celda
/// puede ser texto o un pw.Widget (por ejemplo, una miniatura de imagen).
///
/// Usa TableHelper.fromTextArray, que ajusta el ancho de las columnas
/// automáticamente para que la tabla nunca se salga de la hoja (un
/// intento anterior con anchos manuales (FlexColumnWidth) producía
/// columnas invisibles/cortadas).
class PdfReporte {
  static Future<Uint8List> generar({
    required String titulo,
    required String subtitulo,
    required List<String> columnas,
    required List<List<dynamic>> filas,
    String? totalLabel,
    String? totalValor,
    required Map<String, dynamic> configuracion,
  }) async {
    final documento = pw.Document();

    final colorPrimario = PdfColor.fromHex("#163A5F");

    final logo = await PdfLogo.cargar(
      url: (configuracion["logo"] ?? "").toString(),
    );

    final empresa = (configuracion["empresa"] ?? "").toString();
    final direccionEmpresa = (configuracion["direccion"] ?? "").toString();
    final telefonoEmpresa = (configuracion["telefono"] ?? "").toString();

    documento.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter.landscape,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Column(
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (logo != null) ...[
                      pw.Container(
                        width: 40,
                        height: 40,
                        alignment: pw.Alignment.center,
                        child: pw.Image(logo, fit: pw.BoxFit.contain),
                      ),
                      pw.SizedBox(width: 10),
                    ],
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          empresa.isEmpty ? "Villeda Constructions" : empresa,
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: colorPrimario,
                          ),
                        ),
                        if (direccionEmpresa.isNotEmpty)
                          pw.Text(
                            direccionEmpresa,
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        if (telefonoEmpresa.isNotEmpty)
                          pw.Text(
                            "Tel: $telefonoEmpresa",
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                      ],
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      titulo,
                      style: pw.TextStyle(
                        fontSize: 15,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      subtitulo,
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Divider(color: colorPrimario, thickness: 1.2),
          ],
        ),
        footer: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Divider(color: PdfColors.grey400),
            pw.Text(
              "Página ${context.pageNumber} de ${context.pagesCount}",
              style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
            ),
          ],
        ),
        build: (context) => [
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: columnas,
            data: filas,
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            headerDecoration: pw.BoxDecoration(color: colorPrimario),
            headerStyle: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerAlignment: pw.Alignment.centerLeft,
            headerPadding: const pw.EdgeInsets.symmetric(
              vertical: 6,
              horizontal: 5,
            ),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.symmetric(
              vertical: 5,
              horizontal: 5,
            ),
          ),
          if (totalLabel != null && totalValor != null) ...[
            pw.SizedBox(height: 15),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Text(
                  "$totalLabel: $totalValor",
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: colorPrimario,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    return documento.save();
  }
}
