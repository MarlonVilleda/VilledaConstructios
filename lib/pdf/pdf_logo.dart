import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:pdf/widgets.dart' as pw;

/// Carga el logo de la empresa para usarlo en los PDFs (cotización,
/// factura, boleta, reportes). Si hay un logo subido desde Configuración
/// (`configuracion.logo`), lo descarga; si no hay o falla la descarga,
/// usa el que viene empacado en assets/images/logo.png.
class PdfLogo {
  static pw.MemoryImage? _cacheAsset;
  static final Map<String, pw.MemoryImage> _cacheRed = {};

  static Future<pw.MemoryImage?> cargar({String? url}) async {
    if (url != null && url.isNotEmpty) {
      final cacheado = _cacheRed[url];
      if (cacheado != null) return cacheado;

      try {
        final respuesta = await http.get(Uri.parse(url));

        if (respuesta.statusCode == 200) {
          final imagen = pw.MemoryImage(respuesta.bodyBytes);
          _cacheRed[url] = imagen;
          return imagen;
        }
      } catch (_) {
        // Si falla la descarga, cae al logo empacado en la app.
      }
    }

    return _cargarAsset();
  }

  static Future<pw.MemoryImage?> _cargarAsset() async {
    if (_cacheAsset != null) return _cacheAsset;

    try {
      final datos = await rootBundle.load("assets/images/logo.png");
      _cacheAsset = pw.MemoryImage(datos.buffer.asUint8List());
    } catch (_) {
      _cacheAsset = null;
    }

    return _cacheAsset;
  }
}
