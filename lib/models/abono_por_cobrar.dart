class AbonoPorCobrar {
  int? id;

  int cuentaId;

  double monto;
  String fecha;

  String observaciones;

  AbonoPorCobrar({
    this.id,
    required this.cuentaId,
    this.monto = 0,
    this.fecha = "",
    this.observaciones = "",
  });

  factory AbonoPorCobrar.fromMap(Map<String, dynamic> map) {
    return AbonoPorCobrar(
      id: map["id"],
      cuentaId: map["cuenta_id"],
      monto: (map["monto"] ?? 0).toDouble(),
      fecha: map["fecha"]?.toString() ?? "",
      observaciones: map["observaciones"] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "cuenta_id": cuentaId,
      "monto": monto,
      "fecha": fecha,
      "observaciones": observaciones,
    };
  }
}
