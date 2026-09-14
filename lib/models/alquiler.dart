class Alquiler {
  int? id;

  int? proyectoId;

  String descripcion;
  String proveedor;

  double montoMensual;
  int? diaPago;
  String fechaInicio;

  bool activo;

  Alquiler({
    this.id,
    this.proyectoId,
    this.descripcion = "",
    this.proveedor = "",
    this.montoMensual = 0,
    this.diaPago,
    this.fechaInicio = "",
    this.activo = true,
  });

  factory Alquiler.fromMap(Map<String, dynamic> map) {
    return Alquiler(
      id: map["id"],
      proyectoId: map["proyecto_id"],
      descripcion: map["descripcion"] ?? "",
      proveedor: map["proveedor"] ?? "",
      montoMensual: (map["monto_mensual"] ?? 0).toDouble(),
      diaPago: map["dia_pago"],
      fechaInicio: map["fecha_inicio"]?.toString() ?? "",
      activo: map["activo"] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "proyecto_id": proyectoId,
      "descripcion": descripcion,
      "proveedor": proveedor,
      "monto_mensual": montoMensual,
      "dia_pago": diaPago,
      "fecha_inicio": fechaInicio,
      "activo": activo,
    };
  }
}
