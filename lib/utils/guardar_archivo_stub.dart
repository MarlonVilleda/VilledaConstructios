import 'dart:typed_data';

Future<bool> guardarArchivo({
  required Uint8List bytes,
  required String nombreArchivo,
  required List<String> extensiones,
  String? dialogTitle,
}) async {
  throw UnsupportedError("Plataforma no soportada para guardar archivos");
}
