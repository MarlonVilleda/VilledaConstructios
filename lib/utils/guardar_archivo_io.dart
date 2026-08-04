import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Windows, Linux, macOS y móvil: FilePicker solo abre el diálogo y
/// devuelve la ruta elegida; el archivo se escribe aquí con dart:io.
Future<bool> guardarArchivo({
  required Uint8List bytes,
  required String nombreArchivo,
  required List<String> extensiones,
  String? dialogTitle,
}) async {
  final ruta = await FilePicker.platform.saveFile(
    dialogTitle: dialogTitle,
    fileName: nombreArchivo,
    type: FileType.custom,
    allowedExtensions: extensiones,
  );

  if (ruta == null) return false;

  await File(ruta).writeAsBytes(bytes);

  return true;
}
