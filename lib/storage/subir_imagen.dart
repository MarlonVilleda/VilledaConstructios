import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Sube una imagen (bytes ya procesados: PNG o JPG) al bucket de Storage
/// "comprobantes" y devuelve la URL pública, lista para guardar en la
/// columna `imagen` de la tabla `gastos`.
class SubirImagen {
  static const _bucket = "comprobantes";

  static Future<String> subir(
    Uint8List bytes,
    String nombreArchivo, {
    String contentType = "image/png",
  }) async {
    final cliente = Supabase.instance.client;

    final ruta = "${DateTime.now().millisecondsSinceEpoch}_$nombreArchivo";

    await cliente.storage
        .from(_bucket)
        .uploadBinary(
          ruta,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: contentType),
        );

    return cliente.storage.from(_bucket).getPublicUrl(ruta);
  }
}
