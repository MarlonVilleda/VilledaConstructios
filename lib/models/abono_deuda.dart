class AbonoDeuda {
  int? id;

  int deudaId;

  double monto;
  String fecha;

  String observaciones;

  AbonoDeuda({
    this.id,
    required this.deudaId,
    this.monto = 0,
    this.fecha = "",
    this.observaciones = "",
  });

  factory AbonoDeuda.fromMap(Map<String, dynamic> map) {
    return AbonoDeuda(
      id: map["id"],
      deudaId: map["deuda_id"],
      monto: (map["monto"] ?? 0).toDouble(),
      fecha: map["fecha"]?.toString() ?? "",
      observaciones: map["observaciones"] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "deuda_id": deudaId,
      "monto": monto,
      "fecha": fecha,
      "observaciones": observaciones,
    };
  }
}
