class Pago {
  int? id;

  int empleadoId;

  String semana;
  String fechaPago;

  int diasTrabajados;
  double pagoDia;
  double total;

  String observaciones;

  Pago({
    this.id,
    required this.empleadoId,
    this.semana = "",
    this.fechaPago = "",
    this.diasTrabajados = 0,
    this.pagoDia = 0,
    this.total = 0,
    this.observaciones = "",
  });

  factory Pago.fromMap(Map<String, dynamic> map) {
    return Pago(
      id: map["id"],
      empleadoId: map["empleado_id"],
      semana: map["semana"] ?? "",
      fechaPago: map["fecha_pago"]?.toString() ?? "",
      diasTrabajados: ((map["dias_trabajados"] ?? 0) as num).toInt(),
      pagoDia: (map["pago_dia"] ?? 0).toDouble(),
      total: (map["total"] ?? 0).toDouble(),
      observaciones: map["observaciones"] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "empleado_id": empleadoId,
      "semana": semana,
      "fecha_pago": fechaPago,
      "dias_trabajados": diasTrabajados,
      "pago_dia": pagoDia,
      "total": total,
      "observaciones": observaciones,
    };
  }
}
