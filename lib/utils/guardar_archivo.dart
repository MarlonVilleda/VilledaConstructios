// Selecciona la implementación correcta según la plataforma: en Windows,
// Linux, macOS y móvil, FilePicker.saveFile() solo devuelve la ruta
// elegida (no escribe el archivo), así que hay que escribirlo con
// dart:io. En la web, FilePicker.saveFile() con `bytes` sí dispara la
// descarga directamente.
export 'guardar_archivo_stub.dart'
    if (dart.library.io) 'guardar_archivo_io.dart'
    if (dart.library.html) 'guardar_archivo_web.dart';
