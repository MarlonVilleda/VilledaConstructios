import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../database.dart';
import 'backup.dart';

/// Respaldo automático: si ya pasaron 24h desde el último respaldo
/// (guardado en `configuracion.ultimo_respaldo`), genera uno nuevo y
/// lo sube al bucket de Storage "respaldos", sobrescribiendo siempre
/// el mismo archivo. Además borra cualquier otro archivo que haya en
/// ese bucket (por ejemplo, respaldos viejos subidos con otro nombre)
/// para que en Storage nunca quede más de un respaldo a la vez.
///
/// Requiere haber corrido supabase_migracion_respaldo_automatico.sql
/// y haber creado el bucket "respaldos" en Supabase Storage; si falta
/// alguno de los dos, falla en silencio (es "mejor esfuerzo": no debe
/// interrumpir el uso normal de la app).
class RespaldoAutomatico {
  static const nombreArchivo = "respaldo_automatico.json";
  static const bucket = "respaldos";
  static const _intervalo = Duration(hours: 24);

  static Future<void> ejecutarSiCorresponde() async {
    try {
      final configuracion = await DatabaseService.obtenerConfiguracion() ?? {};

      final ultimoTexto = configuracion['ultimo_respaldo']?.toString();
      final ultimo = ultimoTexto == null
          ? null
          : DateTime.tryParse(ultimoTexto);

      if (ultimo != null && DateTime.now().difference(ultimo) < _intervalo) {
        return;
      }

      final bytes = await Backup.generarBytes();
      final storage = Supabase.instance.client.storage.from(bucket);

      await storage.uploadBinary(
        nombreArchivo,
        bytes,
        fileOptions: const FileOptions(
          upsert: true,
          contentType: "application/json",
        ),
      );

      await _limpiarRespaldosViejos(storage);

      await DatabaseService.guardarConfiguracion({
        ...configuracion,
        'ultimo_respaldo': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      // Ver comentario de la clase: respaldo automático es "mejor
      // esfuerzo", no debe interrumpir el uso normal de la app.
    }
  }

  /// Borra del bucket cualquier archivo que no sea el respaldo actual,
  /// para que nunca se acumule más de uno (incluye respaldos viejos
  /// que alguien haya subido con otro nombre, por ejemplo por fecha).
  static Future<void> _limpiarRespaldosViejos(
    StorageFileApi storage,
  ) async {
    try {
      final archivos = await storage.list();
      final aBorrar = archivos
          .map((a) => a.name)
          .where((nombre) => nombre != nombreArchivo)
          .toList();

      if (aBorrar.isNotEmpty) {
        await storage.remove(aBorrar);
      }
    } catch (_) {
      // No es crítico: se reintenta en la próxima ejecución.
    }
  }

  /// Info del respaldo que hay ahora mismo en Storage (el más
  /// reciente si por algo hubiera más de uno), o null si no hay
  /// ninguno todavía o no se pudo consultar (sin conexión, bucket
  /// inexistente, etc.).
  static Future<FileObject?> obtenerInfoUltimoRespaldo() async {
    try {
      final archivos = await Supabase.instance.client.storage
          .from(bucket)
          .list();

      if (archivos.isEmpty) return null;

      archivos.sort((a, b) {
        final fechaA = a.updatedAt ?? a.createdAt ?? '';
        final fechaB = b.updatedAt ?? b.createdAt ?? '';
        return fechaB.compareTo(fechaA);
      });

      return archivos.first;
    } catch (_) {
      return null;
    }
  }

  /// Descarga el respaldo más reciente que haya en Storage.
  static Future<Uint8List?> descargarUltimoRespaldo() async {
    final info = await obtenerInfoUltimoRespaldo();
    if (info == null) return null;

    try {
      return await Supabase.instance.client.storage
          .from(bucket)
          .download(info.name);
    } catch (_) {
      return null;
    }
  }
}
