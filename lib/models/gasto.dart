class Gasto {
  int? id;

  int? proyectoId;

  String categoria;
  String descripcion;
  String proveedor;
  String factura;

  double monto;

  String imagen;

  String fecha;

  String observaciones;

  Gasto({
    this.id,
    this.proyectoId,
    this.categoria = "",
    this.descripcion = "",
    this.proveedor = "",
    this.factura = "",
    this.monto = 0,
    this.imagen = "",
    this.fecha = "",
    this.observaciones = "",
  });

  factory Gasto.fromMap(Map<String, dynamic> map) {
    return Gasto(
      id: map["id"],
      proyectoId: map["proyecto_id"],
      categoria: map["categoria"] ?? "",
      descripcion: map["descripcion"] ?? "",
      proveedor: map["proveedor"] ?? "",
      factura: map["factura"] ?? "",
      monto: (map["monto"] ?? 0).toDouble(),
      imagen: map["imagen"] ?? "",
      fecha: map["fecha"]?.toString() ?? "",
      observaciones: map["observaciones"] ?? "",
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "proyecto_id": proyectoId,
      "categoria": categoria,
      "descripcion": descripcion,
      "proveedor": proveedor,
      "factura": factura,
      "monto": monto,
      "imagen": imagen,
      "fecha": fecha,
      "observaciones": observaciones,
    };
  }
}
