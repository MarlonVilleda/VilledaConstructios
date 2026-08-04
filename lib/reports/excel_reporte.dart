import 'dart:typed_data';

import 'package:excel/excel.dart';

/// Genera un archivo .xlsx a partir de columnas/filas ya formateadas
/// como texto (mismo formato que usa PdfReporte).
class ExcelReporte {
  static Uint8List generar({
    required String tituloHoja,
    required List<String> columnas,
    required List<List<String>> filas,
  }) {
    final libro = Excel.createExcel();

    final nombreHoja = tituloHoja.length > 31
        ? tituloHoja.substring(0, 31)
        : tituloHoja;

    final hoja = libro[nombreHoja];

    for (final nombrePorDefecto in List<String>.from(libro.sheets.keys)) {
      if (nombrePorDefecto != nombreHoja) {
        libro.delete(nombrePorDefecto);
      }
    }

    hoja.appendRow(columnas.map((c) => TextCellValue(c)).toList());

    for (final columna in hoja.row(0)) {
      columna?.cellStyle = CellStyle(bold: true);
    }

    for (final fila in filas) {
      hoja.appendRow(fila.map((valor) => TextCellValue(valor)).toList());
    }

    final bytes = libro.save();

    return Uint8List.fromList(bytes ?? []);
  }
}
