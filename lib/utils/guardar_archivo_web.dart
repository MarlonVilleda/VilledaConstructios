import 'dart:html' as html;
import 'dart:typed_data';

/// Web: dispara la descarga directo con un enlace temporal a un Blob.
/// No se usa FilePicker aquí porque su saveFile() en la web requiere
/// que el navegador todavía considere "reciente" el clic del usuario;
/// si generar el respaldo tarda unos segundos, esa ventana se cierra y
/// la descarga falla. Este método no depende de eso.
Future<bool> guardarArchivo({
  required Uint8List bytes,
  required String nombreArchivo,
  required List<String> extensiones,
  String? dialogTitle,
}) async {
  final blob = html.Blob([bytes]);
  final url = html.Url.createObjectUrlFromBlob(blob);

  html.AnchorElement(href: url)
    ..setAttribute("download", nombreArchivo)
    ..click();

  html.Url.revokeObjectUrl(url);

  return true;
}
