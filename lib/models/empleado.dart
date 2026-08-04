class Empleado {
  int? id;

  String nombre;
  String dui;
  String telefono;
  String direccion;
  String cargo;

  double pagoDia;

  String fechaIngreso;

  bool activo;

  String observaciones;

  Empleado({
    this.id,
    required this.nombre,
    this.dui = "",
    this.telefono = "",
    this.direccion = "",
    this.cargo = "",
    this.pagoDia = 0,
    this.fechaIngreso = "",
    this.activo = true,
    this.observaciones = "",
  });

  factory Empleado.fromMap(Map<String, dynamic> map) {
    return Empleado(
      id: map["id"],
      nombre: map["nombre"] ?? "",
      dui: map["dui"] ?? "",
      telefono: map["telefono"] ?? "",
      direccion: map["direccion"] ?? "",
      cargo: map["cargo"] ?? "",
      pagoDia: (map["pago_dia"] ?? 0).toDouble(),
      fechaIngreso: map["fecha_ingreso"]?.toString() ?? "",
      activo: map["activo"] ?? true,
      observaciones: map["observaciones"] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "nombre": nombre,
      "dui": dui,
      "telefono": telefono,
      "direccion": direccion,
      "cargo": cargo,
      "pago_dia": pagoDia,
      "fecha_ingreso": fechaIngreso,
      "activo": activo,
      "observaciones": observaciones,
    };
  }
}
