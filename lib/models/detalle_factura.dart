class DetalleFactura {
  int? id;

  int? facturaId;

  int? productoId;

  String descripcion;

  double cantidad;

  double precio;

  double total;

  DetalleFactura({
    this.id,
    this.facturaId,
    this.productoId,
    required this.descripcion,
    this.cantidad = 1,
    this.precio = 0,
    this.total = 0,
  });

  factory DetalleFactura.fromMap(Map<String, dynamic> map) {
    return DetalleFactura(
      id: map["id"],
      facturaId: map["factura_id"],
      productoId: map["producto_id"],
      descripcion: map["descripcion"] ?? "",
      cantidad: (map["cantidad"] ?? 0).toDouble(),
      precio: (map["precio"] ?? 0).toDouble(),
      total: (map["total"] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "factura_id": facturaId,
      "producto_id": productoId,
      "descripcion": descripcion,
      "cantidad": cantidad,
      "precio": precio,
      "total": total,
    };
  }
}
