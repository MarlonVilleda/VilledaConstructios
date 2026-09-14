class PorCobrar {
  int? id;

  int? proyectoId;

  String deudor;
  String concepto;

  double monto;
  String fecha;
  String vencimiento;

  String estado;

  PorCobrar({
    this.id,
    this.proyectoId,
    this.deudor = "",
    this.concepto = "",
    this.monto = 0,
    this.fecha = "",
    this.vencimiento = "",
    this.estado = "Pendiente",
  });

  factory PorCobrar.fromMap(Map<String, dynamic> map) {
    return PorCobrar(
      id: map["id"],
      proyectoId: map["proyecto_id"],
      deudor: map["deudor"] ?? "",
      concepto: map["concepto"] ?? "",
      monto: (map["monto"] ?? 0).toDouble(),
      fecha: map["fecha"]?.toString() ?? "",
      vencimiento: map["vencimiento"]?.toString() ?? "",
      estado: map["estado"] ?? "Pendiente",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "proyecto_id": proyectoId,
      "deudor": deudor,
      "concepto": concepto,
      "monto": monto,
      "fecha": fecha,
      "vencimiento": vencimiento.isEmpty ? null : vencimiento,
      "estado": estado,
    };
  }
}
