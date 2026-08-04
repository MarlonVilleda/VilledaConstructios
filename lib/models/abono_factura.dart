class AbonoFactura {
  int? id;

  int facturaId;

  double monto;
  String fecha;

  String observaciones;

  AbonoFactura({
    this.id,
    required this.facturaId,
    this.monto = 0,
    this.fecha = "",
    this.observaciones = "",
  });

  factory AbonoFactura.fromMap(Map<String, dynamic> map) {
    return AbonoFactura(
      id: map["id"],
      facturaId: map["factura_id"],
      monto: (map["monto"] ?? 0).toDouble(),
      fecha: map["fecha"]?.toString() ?? "",
      observaciones: map["observaciones"] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "factura_id": facturaId,
      "monto": monto,
      "fecha": fecha,
      "observaciones": observaciones,
    };
  }
}
