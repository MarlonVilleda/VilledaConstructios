/// Mensajes formales (asunto + cuerpo) para boleta de pago, factura y
/// cotización — se usan tanto para el correo (asunto real) como para el
/// texto del mensaje de WhatsApp.
class Mensajes {
  static const _firma =
      "Atentamente,\n\n"
      "Villeda Constructions\n"
      "Diseñamos • Construimos • Creamos";

  static String asuntoBoleta() => "Boleta de Pago – Villeda Constructions";

  static String cuerpoBoleta(String nombreEmpleado) {
    return "Estimado(a) $nombreEmpleado:\n\n"
        "Reciba un cordial saludo de Villeda Constructions.\n\n"
        "Adjunto encontrará su Boleta de Pago correspondiente al período "
        "de pago asignado.\n\n"
        "Agradecemos su dedicación, esfuerzo y compromiso con nuestra "
        "empresa.\n\n"
        "$_firma";
  }

  static String asuntoFactura(String numero) =>
      "Factura $numero – Villeda Constructions";

  static String cuerpoFactura({
    required String nombreCliente,
    required String numero,
    required double total,
  }) {
    return "Estimado(a) $nombreCliente:\n\n"
        "Reciba un cordial saludo de Villeda Constructions.\n\n"
        "Adjunto encontrará su Factura $numero por un total de "
        "\$${total.toStringAsFixed(2)}.\n\n"
        "Agradecemos su preferencia y confianza en nuestra empresa.\n\n"
        "$_firma";
  }

  static String asuntoCotizacion(String numero) =>
      "Cotización $numero – Villeda Constructions";

  static String cuerpoCotizacion({
    required String nombreCliente,
    required String numero,
    required double total,
  }) {
    return "Estimado(a) $nombreCliente:\n\n"
        "Reciba un cordial saludo de Villeda Constructions.\n\n"
        "Adjunto encontrará su Cotización $numero por un total de "
        "\$${total.toStringAsFixed(2)}.\n\n"
        "Quedamos atentos a sus comentarios y a su disposición para "
        "cualquier consulta.\n\n"
        "$_firma";
  }
}
