import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../modelos.dart';
import '../utils/formato.dart';

const _navy = PdfColor.fromInt(0xFF0B1B33);
const _azul = PdfColor.fromInt(0xFF0A47A8);
const _amarillo = PdfColor.fromInt(0xFFF5C400);
const _suave = PdfColor.fromInt(0xFFF2F5FA);
const _linea = PdfColor.fromInt(0xFFD9DFE8);
const _gris = PdfColor.fromInt(0xFF5B6472);
const _texto = PdfColor.fromInt(0xFF2A3342);
const _menu = PdfColor.fromInt(0xFFC9D3E3);
const _alturaBanda = 30.0;

Uint8List? _logo;
pw.ThemeData? _tema;

Future<pw.Font> _fuente(String archivo) async =>
    pw.Font.ttf(await rootBundle.load('assets/fuentes/$archivo'));

/// Genera el PDF de la cotización con el diseño de Cerámicas El Brazil.
Future<Uint8List> generarCotizacionPdf({
  required Cotizacion c,
  required Empresa empresa,
  required Sucursal sucursal,
}) async {
  _logo ??= (await rootBundle.load('assets/logo.png')).buffer.asUint8List();
  final logo = pw.MemoryImage(_logo!);
  // Roboto incrustada: Helvetica (la fuente por defecto del PDF) no tiene
  // todos los caracteres en español ni símbolos como "—".
  _tema ??= pw.ThemeData.withFont(
    base: await _fuente('Roboto-Regular.ttf'),
    bold: await _fuente('Roboto-Bold.ttf'),
    italic: await _fuente('Roboto-Italic.ttf'),
    boldItalic: await _fuente('Roboto-BoldItalic.ttf'),
  );
  final doc = pw.Document(title: 'Cotización ${c.numero}', author: empresa.nombre);

  pw.Widget pad(pw.Widget w) => w; // los márgenes laterales los pone la página
  pw.TextStyle st(double s, {PdfColor color = _navy, bool b = false, bool i = false, double ls = 0}) => pw.TextStyle(
      fontSize: s, color: color, fontWeight: b ? pw.FontWeight.bold : pw.FontWeight.normal,
      fontStyle: i ? pw.FontStyle.italic : pw.FontStyle.normal, letterSpacing: ls);

  final nombreMayus = empresa.nombre.toUpperCase();

  // ---------- Encabezado ----------
  final encabezado = pad(pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
    pw.SizedBox(width: 210, child: pw.Image(logo)),
    pw.Spacer(),
    pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
      pw.Text(nombreMayus, style: st(16, b: true, ls: 0.6)),
      pw.SizedBox(height: 2),
      pw.Text(empresa.lema, style: st(9, color: _azul, i: true)),
      pw.SizedBox(height: 5),
      pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: pw.BoxDecoration(color: _azul, borderRadius: pw.BorderRadius.circular(10)),
        child: pw.Text(sucursal.nombre.toUpperCase(), style: st(7.5, color: PdfColors.white, b: true, ls: 1.4)),
      ),
      pw.SizedBox(height: 4),
      pw.Text(
          [if (sucursal.direccion.isNotEmpty) sucursal.direccion, 'Tel. ${sucursal.telefono}', 'WhatsApp ${sucursal.whatsapp}']
              .join('  ·  '),
          style: st(8, color: _gris)),
    ]),
  ]));

  final barra = pad(pw.Container(
    margin: const pw.EdgeInsets.only(top: 12, bottom: 10),
    height: 4,
    child: pw.Row(children: [
      pw.Expanded(flex: 55, child: pw.Container(color: _navy)),
      pw.Expanded(flex: 30, child: pw.Container(color: _azul)),
      pw.Expanded(flex: 15, child: pw.Container(color: _amarillo)),
    ]),
  ));

  final datos = pad(pw.Row(children: [
    pw.RichText(text: pw.TextSpan(children: [
      pw.TextSpan(text: 'Fecha de emisión: ', style: st(9.5, color: _gris)),
      pw.TextSpan(text: fecha(c.fecha), style: st(9.5, b: true)),
    ])),
    pw.SizedBox(width: 16),
    pw.Expanded(
      child: pw.RichText(text: pw.TextSpan(children: [
        pw.TextSpan(text: 'Documento solicitado: ', style: st(9.5, color: _gris)),
        pw.TextSpan(text: c.documentoSolicitado.isEmpty ? '—' : c.documentoSolicitado, style: st(9.5)),
      ])),
    ),
    pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(10, 5, 10, 5),
      decoration: pw.BoxDecoration(
        color: _navy,
        border: const pw.Border(left: pw.BorderSide(color: _amarillo, width: 4)),
      ),
      child: pw.RichText(text: pw.TextSpan(children: [
        pw.TextSpan(text: 'Cotización No. ', style: st(9.5, color: PdfColors.white)),
        pw.TextSpan(text: c.numero, style: st(10, color: _amarillo, b: true, ls: 0.6)),
      ])),
    ),
  ]));

  final cliente = pad(pw.Container(
    margin: const pw.EdgeInsets.only(top: 10),
    padding: const pw.EdgeInsets.fromLTRB(12, 8, 12, 8),
    decoration: pw.BoxDecoration(
      color: _suave,
      border: const pw.Border(left: pw.BorderSide(color: _azul, width: 3)),
    ),
    child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
      pw.Expanded(
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('CLIENTE', style: st(7.5, color: _gris, ls: 1)),
          pw.SizedBox(height: 2),
          pw.RichText(text: pw.TextSpan(children: [
            pw.TextSpan(text: c.clienteNombre.toUpperCase(), style: st(10, b: true)),
            if (c.clienteTelefono.isNotEmpty) pw.TextSpan(text: '  ·  Tel. ${c.clienteTelefono}', style: st(10)),
          ])),
        ]),
      ),
      pw.Text('ATENCIÓN A: ', style: st(7.5, color: _gris, ls: 1)),
      pw.Text(c.atencionA.isEmpty ? '—' : c.atencionA, style: st(9.5)),
    ]),
  ));

  final saludo = pad(pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 10),
    child: pw.Text(
      'Estimado cliente, gracias por preferir ${empresa.nombre}.\nCon gusto le presentamos la siguiente cotización:',
      style: st(9.5, color: _texto).copyWith(lineSpacing: 3),
    ),
  ));

  // ---------- Tabla ----------
  pw.Widget celda(String t, {bool der = false, bool cod = false, bool head = false}) => pw.Padding(
        padding: pw.EdgeInsets.symmetric(horizontal: 6, vertical: head ? 6 : 5),
        child: pw.Text(t,
            textAlign: der ? pw.TextAlign.right : pw.TextAlign.left,
            style: head
                ? st(7.5, color: PdfColors.white, b: true, ls: 0.8)
                : cod
                    ? st(9, color: _azul, b: true)
                    : st(9)),
      );

  final tabla = pw.Table(
        border: const pw.TableBorder(
          left: pw.BorderSide(color: _linea),
          right: pw.BorderSide(color: _linea),
          bottom: pw.BorderSide(color: _linea),
        ),
        columnWidths: const {
          0: pw.FixedColumnWidth(62),
          1: pw.FixedColumnWidth(50),
          2: pw.FlexColumnWidth(),
          3: pw.FixedColumnWidth(72),
          4: pw.FixedColumnWidth(78),
        },
        children: [
          pw.TableRow(repeat: true, decoration: const pw.BoxDecoration(color: _navy), children: [
            celda('CANTIDAD', der: true, head: true),
            celda('CÓDIGO', head: true),
            celda('PRODUCTO', head: true),
            celda('PRECIO', der: true, head: true),
            celda('TOTAL', der: true, head: true),
          ]),
          for (var i = 0; i < c.lineas.length; i++)
            pw.TableRow(
              decoration: pw.BoxDecoration(
                color: i.isOdd ? _suave : PdfColors.white,
                border: const pw.Border(top: pw.BorderSide(color: _linea, width: 0.6)),
              ),
              children: [
                celda(num2(c.lineas[i].cantidad), der: true),
                celda(c.lineas[i].codigo, cod: true),
                celda(c.lineas[i].descripcionPdf),
                celda(precio4(c.lineas[i].precio), der: true),
                celda(dinero(c.lineas[i].total), der: true),
              ],
            ),
        ],
  );

  final total = pad(pw.Padding(
    padding: const pw.EdgeInsets.only(top: 8),
    child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
      pw.Expanded(
        child: pw.Container(
          height: 38,
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: pw.BoxDecoration(border: pw.Border.all(color: _azul, width: 0.8), borderRadius: pw.BorderRadius.circular(6)),
          alignment: pw.Alignment.centerLeft,
          child: pw.RichText(text: pw.TextSpan(children: [
            pw.TextSpan(text: 'SON:  ', style: st(9, color: _azul, b: true)),
            pw.TextSpan(text: montoEnLetras(c.total), style: st(9)),
          ])),
        ),
      ),
      pw.SizedBox(width: 8),
      pw.Container(
        width: 170,
        height: 38,
        padding: const pw.EdgeInsets.symmetric(horizontal: 12),
        decoration: pw.BoxDecoration(color: _azul, borderRadius: pw.BorderRadius.circular(6)),
        child: pw.Row(children: [
          pw.Text('TOTAL', style: st(8, color: _amarillo, b: true, ls: 1.6)),
          pw.Spacer(),
          pw.Text(dinero(c.total), style: st(16, color: PdfColors.white, b: true)),
        ]),
      ),
    ]),
  ));

  // ---------- Pie ----------
  pw.Widget nota(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: pw.Row(children: [
          pw.Transform.rotateBox(angle: 0.785, child: pw.Container(width: 5, height: 5, color: _amarillo)),
          pw.SizedBox(width: 7),
          pw.Text(t, style: st(8.5, color: _texto)),
        ]),
      );

  pw.Widget pie(pw.Context ctx) {
    final ultima = ctx.pageNumber == ctx.pagesCount;
    return pw.Column(mainAxisSize: pw.MainAxisSize.min, children: [
      if (ultima)
        pad(pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Expanded(
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                if (empresa.nota1.isNotEmpty) nota(empresa.nota1),
                if (empresa.nota2.isNotEmpty) nota(empresa.nota2),
              ]),
            ),
            pw.Container(
              width: 170,
              padding: const pw.EdgeInsets.only(top: 5),
              decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: _amarillo, width: 1.5))),
              child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text('ATENDIDO POR', style: st(7, color: _gris, b: true, ls: 1.5)),
                pw.SizedBox(height: 2),
                pw.Text(c.atendidoPor, style: st(10, b: true)),
              ]),
            ),
          ]),
        )),
      pw.SizedBox(height: _alturaBanda),
    ]);
  }

  pw.Widget banda() => pw.FullPage(
        ignoreMargins: true,
        child: pw.Column(mainAxisAlignment: pw.MainAxisAlignment.end, children: [
      pw.Container(
        height: _alturaBanda,
        alignment: pw.Alignment.centerLeft,
        color: _navy,
        padding: const pw.EdgeInsets.symmetric(horizontal: 34),
        child: pw.Row(children: [
          pw.RichText(text: pw.TextSpan(children: [
            pw.TextSpan(text: empresa.nombre, style: st(8, color: _amarillo, b: true)),
            pw.TextSpan(text: '  ·  ${empresa.lema}', style: st(8, color: _menu)),
          ])),
          pw.Spacer(),
          pw.Text('${sucursal.nombre}  ·  Tel. ${sucursal.telefono}  ·  WhatsApp ${sucursal.whatsapp}',
              style: st(8, color: _menu)),
        ]),
      ),
    ]));

  doc.addPage(pw.MultiPage(
    pageTheme: pw.PageTheme(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.fromLTRB(34, 28, 34, 0),
      theme: _tema,
      buildBackground: (_) => banda(),
    ),
    footer: pie,
    build: (_) => [encabezado, barra, datos, cliente, saludo, tabla, total],
  ));

  return doc.save();
}
