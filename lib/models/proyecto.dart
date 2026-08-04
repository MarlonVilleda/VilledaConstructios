class Proyecto {
  int? id;

  int? clienteId;

  String nombre;

  double presupuesto;

  String fechaInicio;

  String fechaFinal;

  String estado;

  String observaciones;

  Proyecto({
    this.id,
    this.clienteId,
    required this.nombre,
    this.presupuesto = 0,
    this.fechaInicio = "",
    this.fechaFinal = "",
    this.estado = "Pendiente",
    this.observaciones = "",
  });

  factory Proyecto.fromMap(Map<String, dynamic> map) {
    return Proyecto(
      id: map["id"],
      clienteId: map["cliente_id"],
      nombre: map["nombre"] ?? "",
      presupuesto: (map["presupuesto"] ?? 0).toDouble(),
      fechaInicio: map["fecha_inicio"]?.toString() ?? "",
      fechaFinal: map["fecha_final"]?.toString() ?? "",
      estado: map["estado"] ?? "Pendiente",
      observaciones: map["observaciones"] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "cliente_id": clienteId,
      "nombre": nombre,
      "presupuesto": presupuesto,
      "fecha_inicio": fechaInicio,
      "fecha_final": fechaFinal,
      "estado": estado,
      "observaciones": observaciones,
    };
  }
}
