import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/cliente.dart';
import '../models/cotizacion.dart';
import '../models/proyecto.dart';

import 'pdf_logo.dart';

/// Genera el PDF de una cotización con diseño empresarial:
/// nombre/datos de la empresa, datos del cliente y proyecto,
/// tabla de conceptos, subtotal/IVA/total, observaciones y firma.
class PdfCotizacion {
  static Future<Uint8List> generar({
    required Cotizacion cotizacion,
    required Cliente cliente,
    Proyecto? proyecto,
    required List<Map<String, dynamic>> detalle,
    required Map<String, dynamic> configuracion,
  }) async {
    final documento = pw.Document();

    final colorPrimario = PdfColor.fromHex("#163A5F");

    final logo = await PdfLogo.cargar(
      url: (configuracion["logo"] ?? "").toString(),
    );

    final empresa = (configuracion["empresa"] ?? "").toString();
    final propietario = (configuracion["propietario"] ?? "").toString();
    final telefonoEmpresa = (configuracion["telefono"] ?? "").toString();
    final correoEmpresa = (configuracion["correo"] ?? "").toString();
    final direccionEmpresa = (configuracion["direccion"] ?? "").toString();
    final nitEmpresa = (configuracion["nit"] ?? "").toString();
    final nrcEmpresa = (configuracion["nrc"] ?? "").toString();

    documento.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _encabezado(
          colorPrimario: colorPrimario,
          logo: logo,
          empresa: empresa,
          propietario: propietario,
          telefonoEmpresa: telefonoEmpresa,
          correoEmpresa: correoEmpresa,
          direccionEmpresa: direccionEmpresa,
          nitEmpresa: nitEmpresa,
          nrcEmpresa: nrcEmpresa,
          numero: cotizacion.numero,
          fecha: cotizacion.fecha,
          estado: cotizacion.estado,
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
          pw.SizedBox(height: 15),
          _datosClienteProyecto(cliente: cliente, proyecto: proyecto),
          pw.SizedBox(height: 20),
          _tablaConceptos(detalle, colorPrimario),
          pw.SizedBox(height: 15),
          _totales(
            subtotal: cotizacion.subtotal,
            iva: cotizacion.iva,
            total: cotizacion.total,
            colorPrimario: colorPrimario,
          ),
          if (cotizacion.observaciones.trim().isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              "Observaciones:",
              style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              cotizacion.observaciones,
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
          pw.SizedBox(height: 50),
          _firma(propietario: propietario),
        ],
      ),
    );

    return documento.save();
  }

  static pw.Widget _encabezado({
    required PdfColor colorPrimario,
    pw.MemoryImage? logo,
    required String empresa,
    required String propietario,
    required String telefonoEmpresa,
    required String correoEmpresa,
    required String direccionEmpresa,
    required String nitEmpresa,
    required String nrcEmpresa,
    required String numero,
    required String fecha,
    required String estado,
  }) {
    return pw.Column(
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
                  if (propietario.isNotEmpty)
                    pw.Text(
                      propietario,
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  if (direccionEmpresa.isNotEmpty)
                    pw.Text(
                      direccionEmpresa,
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  if (telefonoEmpresa.isNotEmpty || correoEmpresa.isNotEmpty)
                    pw.Text(
                      [
                        if (telefonoEmpresa.isNotEmpty) "Tel: $telefonoEmpresa",
                        if (correoEmpresa.isNotEmpty) correoEmpresa,
                      ].join("   "),
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  if (nitEmpresa.isNotEmpty || nrcEmpresa.isNotEmpty)
                    pw.Text(
                      [
                        if (nitEmpresa.isNotEmpty) "NIT: $nitEmpresa",
                        if (nrcEmpresa.isNotEmpty) "NRC: $nrcEmpresa",
                      ].join("   "),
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
                    "COTIZACIÓN",
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    numero,
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.Text(
                    "Fecha: $fecha",
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.Text(
                    "Estado: $estado",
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
      ],
    );
  }

  static pw.Widget _datosClienteProyecto({
    required Cliente cliente,
    Proyecto? proyecto,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  "Cliente",
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.Text(
                  cliente.nombre,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                if (cliente.empresa.isNotEmpty)
                  pw.Text(
                    cliente.empresa,
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                if (cliente.telefono.isNotEmpty)
                  pw.Text(
                    "Tel: ${cliente.telefono}",
                    style: const pw.TextStyle(fontSize: 9),
                  ),
                if (cliente.nit.isNotEmpty)
                  pw.Text(
                    "NIT: ${cliente.nit}",
                    style: const pw.TextStyle(fontSize: 9),
                  ),
              ],
            ),
          ),
          if (proyecto != null)
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    "Proyecto",
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    proyecto.nombre,
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (proyecto.fechaInicio.isNotEmpty)
                    pw.Text(
                      "Inicio: ${proyecto.fechaInicio}",
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _tablaConceptos(
    List<Map<String, dynamic>> detalle,
    PdfColor colorPrimario,
  ) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
      columnWidths: const {
        0: pw.FlexColumnWidth(4),
        1: pw.FlexColumnWidth(1.2),
        2: pw.FlexColumnWidth(1.5),
        3: pw.FlexColumnWidth(1.5),
      },
      children: [
        pw.TableRow(
          decoration: pw.BoxDecoration(color: colorPrimario),
          children: [
            _celdaEncabezado("Descripción"),
            _celdaEncabezado("Cant."),
            _celdaEncabezado("Precio"),
            _celdaEncabezado("Total"),
          ],
        ),
        for (final item in detalle)
          pw.TableRow(
            children: [
              _celda(
                item["descripcion"].toString(),
                alinear: pw.Alignment.centerLeft,
              ),
              _celda(
                (item["cantidad"] as num).toStringAsFixed(2),
                alinear: pw.Alignment.center,
              ),
              _celda(
                "\$${(item["precio"] as num).toStringAsFixed(2)}",
                alinear: pw.Alignment.centerRight,
              ),
              _celda(
                "\$${(item["total"] as num).toStringAsFixed(2)}",
                alinear: pw.Alignment.centerRight,
              ),
            ],
          ),
      ],
    );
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

  static pw.Widget _celda(
    String texto, {
    pw.Alignment alinear = pw.Alignment.centerLeft,
  }) {
    return pw.Container(
      alignment: alinear,
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
      child: pw.Text(texto, style: const pw.TextStyle(fontSize: 9)),
    );
  }

  static pw.Widget _totales({
    required double subtotal,
    required double iva,
    required double total,
    required PdfColor colorPrimario,
  }) {
    pw.Widget fila(String label, String valor, {bool destacado = false}) {
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 3),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: destacado ? 12 : 10,
                fontWeight: destacado
                    ? pw.FontWeight.bold
                    : pw.FontWeight.normal,
              ),
            ),
            pw.Text(
              valor,
              style: pw.TextStyle(
                fontSize: destacado ? 13 : 10,
                fontWeight: pw.FontWeight.bold,
                color: destacado ? colorPrimario : PdfColors.black,
              ),
            ),
          ],
        ),
      );
    }

    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 220,
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          children: [
            fila("Subtotal", "\$${subtotal.toStringAsFixed(2)}"),
            fila("IVA (13%)", "\$${iva.toStringAsFixed(2)}"),
            pw.Divider(),
            fila("TOTAL", "\$${total.toStringAsFixed(2)}", destacado: true),
          ],
        ),
      ),
    );
  }

  static pw.Widget _firma({required String propietario}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          children: [
            pw.Container(width: 180, height: 1, color: PdfColors.grey700),
            pw.SizedBox(height: 4),
            pw.Text(
              propietario.isEmpty ? "Autorizado por" : propietario,
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ),
        pw.Column(
          children: [
            pw.Container(width: 180, height: 1, color: PdfColors.grey700),
            pw.SizedBox(height: 4),
            pw.Text("Cliente", style: const pw.TextStyle(fontSize: 9)),
          ],
        ),
      ],
    );
  }
}
