class DetalleCotizacion {
  int? id;

  int? cotizacionId;

  int? productoId;

  String descripcion;

  double cantidad;

  double precio;

  double total;

  DetalleCotizacion({
    this.id,
    this.cotizacionId,
    this.productoId,
    required this.descripcion,
    this.cantidad = 1,
    this.precio = 0,
    this.total = 0,
  });

  factory DetalleCotizacion.fromMap(Map<String, dynamic> map) {
    return DetalleCotizacion(
      id: map["id"],
      cotizacionId: map["cotizacion_id"],
      productoId: map["producto_id"],
      descripcion: map["descripcion"] ?? "",
      cantidad: (map["cantidad"] ?? 0).toDouble(),
      precio: (map["precio"] ?? 0).toDouble(),
      total: (map["total"] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "cotizacion_id": cotizacionId,
      "producto_id": productoId,
      "descripcion": descripcion,
      "cantidad": cantidad,
      "precio": precio,
      "total": total,
    };
  }
}
