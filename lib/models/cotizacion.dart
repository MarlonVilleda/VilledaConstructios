class Cotizacion {
  int? id;

  String numero;

  int? clienteId;

  int? proyectoId;

  double subtotal;

  double iva;

  double total;

  String estado;

  String fecha;

  String observaciones;

  Cotizacion({
    this.id,
    this.numero = "",
    this.clienteId,
    this.proyectoId,
    this.subtotal = 0,
    this.iva = 0,
    this.total = 0,
    this.estado = "Pendiente",
    this.fecha = "",
    this.observaciones = "",
  });

  factory Cotizacion.fromMap(Map<String, dynamic> map) {
    return Cotizacion(
      id: map["id"],
      numero: map["numero"] ?? "",
      clienteId: map["cliente_id"],
      proyectoId: map["proyecto_id"],
      subtotal: (map["subtotal"] ?? 0).toDouble(),
      iva: (map["iva"] ?? 0).toDouble(),
      total: (map["total"] ?? 0).toDouble(),
      estado: map["estado"] ?? "Pendiente",
      fecha: map["fecha"]?.toString() ?? "",
      observaciones: map["observaciones"] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "numero": numero,
      "cliente_id": clienteId,
      "proyecto_id": proyectoId,
      "subtotal": subtotal,
      "iva": iva,
      "total": total,
      "estado": estado,
      "fecha": fecha,
      "observaciones": observaciones,
    };
  }
}
