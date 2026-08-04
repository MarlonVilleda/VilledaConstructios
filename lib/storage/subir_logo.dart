import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Sube el logo de la empresa al bucket de Storage "logos" y devuelve
/// la URL pública, para guardarla en la columna `logo` de `configuracion`.
class SubirLogo {
  static const _bucket = "logos";

  static Future<String> subir(Uint8List bytes, String extension) async {
    final cliente = Supabase.instance.client;

    final contentType = extension == "png" ? "image/png" : "image/jpeg";

    final ruta = "logo_${DateTime.now().millisecondsSinceEpoch}.$extension";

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
