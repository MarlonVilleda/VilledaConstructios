import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Web: FilePicker dispara la descarga directamente cuando se le pasan
/// los bytes.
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
    bytes: bytes,
  );

  return ruta != null;
}
