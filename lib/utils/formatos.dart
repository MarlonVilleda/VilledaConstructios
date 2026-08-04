class Formatos {
  /// Calcula el siguiente número correlativo con prefijo (ej. "COT-0001")
  /// a partir de los registros existentes. Si no hay ninguno, empieza en 1.
  static String siguienteNumero(
    List<Map<String, dynamic>> registros,
    String prefijo, {
    int digitos = 4,
  }) {
    int mayor = 0;
    final expresion = RegExp('^${RegExp.escape(prefijo)}(\\d+)\$');

    for (final fila in registros) {
      final numero = (fila["numero"] ?? "").toString();
      final coincidencia = expresion.firstMatch(numero);

      if (coincidencia != null) {
        final valor = int.tryParse(coincidencia.group(1)!) ?? 0;
        if (valor > mayor) mayor = valor;
      }
    }

    return "$prefijo${(mayor + 1).toString().padLeft(digitos, '0')}";
  }
}
