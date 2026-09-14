class Cliente {
  int? id;

  String nombre;
  String empresa;
  String tipoCliente;
  String dui;
  String nit;
  String nrc;
  String giro;
  String telefono;
  String correo;
  String direccion;
  String observaciones;
  bool activo;

  Cliente({
    this.id,
    required this.nombre,
    this.empresa = "",
    this.tipoCliente = "",
    this.dui = "",
    this.nit = "",
    this.nrc = "",
    this.giro = "",
    this.telefono = "",
    this.correo = "",
    this.direccion = "",
    this.observaciones = "",
    this.activo = true,
  });

  factory Cliente.fromMap(Map<String, dynamic> map) {
    return Cliente(
      id: map["id"],
      nombre: map["nombre"] ?? "",
      empresa: map["empresa"] ?? "",
      tipoCliente: map["tipo_cliente"] ?? "",
      dui: map["dui"] ?? "",
      nit: map["nit"] ?? "",
      nrc: map["nrc"] ?? "",
      giro: map["giro"] ?? "",
      telefono: map["telefono"] ?? "",
      correo: map["correo"] ?? "",
      direccion: map["direccion"] ?? "",
      observaciones: map["observaciones"] ?? "",
      activo: map["activo"] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "nombre": nombre,
      "empresa": empresa,
      "tipo_cliente": tipoCliente,
      "dui": dui,
      "nit": nit,
      "nrc": nrc,
      "giro": giro,
      "telefono": telefono,
      "correo": correo,
      "direccion": direccion,
      "observaciones": observaciones,
      "activo": activo,
    };
  }
}
