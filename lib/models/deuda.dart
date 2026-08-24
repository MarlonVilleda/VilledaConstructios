class Deuda {
  int? id;

  String acreedor;
  String descripcion;

  double monto;
  String fecha;

  String estado;

  Deuda({
    this.id,
    this.acreedor = "",
    this.descripcion = "",
    this.monto = 0,
    this.fecha = "",
    this.estado = "Pendiente",
  });

  factory Deuda.fromMap(Map<String, dynamic> map) {
    return Deuda(
      id: map["id"],
      acreedor: map["acreedor"] ?? "",
      descripcion: map["descripcion"] ?? "",
      monto: (map["monto"] ?? 0).toDouble(),
      fecha: map["fecha"]?.toString() ?? "",
      estado: map["estado"] ?? "Pendiente",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "acreedor": acreedor,
      "descripcion": descripcion,
      "monto": monto,
      "fecha": fecha,
      "estado": estado,
    };
  }
}
