class PagoAlquiler {
  int? id;

  int alquilerId;
  int? gastoId;

  double monto;
  String fecha;

  String observaciones;

  PagoAlquiler({
    this.id,
    required this.alquilerId,
    this.gastoId,
    this.monto = 0,
    this.fecha = "",
    this.observaciones = "",
  });

  factory PagoAlquiler.fromMap(Map<String, dynamic> map) {
    return PagoAlquiler(
      id: map["id"],
      alquilerId: map["alquiler_id"],
      gastoId: map["gasto_id"],
      monto: (map["monto"] ?? 0).toDouble(),
      fecha: map["fecha"]?.toString() ?? "",
      observaciones: map["observaciones"] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "alquiler_id": alquilerId,
      "gasto_id": gastoId,
      "monto": monto,
      "fecha": fecha,
      "observaciones": observaciones,
    };
  }
}
