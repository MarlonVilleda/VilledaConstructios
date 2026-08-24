class Producto {
  int? id;

  String codigo;
  String nombre;
  String categoria;
  String unidad;

  double precioCompra;
  double precioVenta;
  double stock;
  double stockMinimo;

  String imagen;
  String observaciones;
  bool activo;

  Producto({
    this.id,
    this.codigo = "",
    required this.nombre,
    this.categoria = "",
    this.unidad = "",
    this.precioCompra = 0,
    this.precioVenta = 0,
    this.stock = 0,
    this.stockMinimo = 0,
    this.imagen = "",
    this.observaciones = "",
    this.activo = true,
  });

  factory Producto.fromMap(Map<String, dynamic> map) {
    return Producto(
      id: map["id"],
      codigo: map["codigo"] ?? "",
      nombre: map["nombre"] ?? "",
      categoria: map["categoria"] ?? "",
      unidad: map["unidad"] ?? "",
      precioCompra: (map["precio_compra"] ?? 0).toDouble(),
      precioVenta: (map["precio_venta"] ?? 0).toDouble(),
      stock: (map["stock"] ?? 0).toDouble(),
      stockMinimo: (map["stock_minimo"] ?? 0).toDouble(),
      imagen: map["imagen"] ?? "",
      observaciones: map["observaciones"] ?? "",
      activo: map["activo"] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      "codigo": codigo,
      "nombre": nombre,
      "categoria": categoria,
      "unidad": unidad,
      "precio_compra": precioCompra,
      "precio_venta": precioVenta,
      "stock": stock,
      "stock_minimo": stockMinimo,
      "imagen": imagen,
      "observaciones": observaciones,
      "activo": activo,
    };
  }
}
