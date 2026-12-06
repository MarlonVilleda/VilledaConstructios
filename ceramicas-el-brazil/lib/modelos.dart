// Modelos de datos del sistema.
//
// Son clases simples y mutables. Cuando se conecte Supabase, cada clase
// tendra su fromMap/toMap; por ahora los datos viven en memoria
// (ver datos/repositorio_demo.dart).

enum Rol { administrador, ingeniero, vendedor, bodega, repartidor }

extension RolInfo on Rol {
  String get nombre => switch (this) {
        Rol.administrador => 'Administrador',
        Rol.ingeniero => 'Ingeniero encargado',
        Rol.vendedor => 'Vendedor',
        Rol.bodega => 'Bodega',
        Rol.repartidor => 'Repartidor',
      };
}

class Sucursal {
  final String id;
  String nombre; // "Casa Matriz Colón"
  String nombreCorto; // "Colón"
  String prefijo; // "CBC"
  String telefono;
  String whatsapp;
  String direccion;
  int siguienteNumero;

  Sucursal({
    required this.id,
    required this.nombre,
    required this.nombreCorto,
    required this.prefijo,
    required this.telefono,
    required this.whatsapp,
    this.direccion = '',
    this.siguienteNumero = 1,
  });
}

class Usuario {
  final String id;
  String nombre;
  String apellido;
  String usuario;
  String clave; // Solo para el modo demo. Con Supabase lo maneja Auth.
  Rol rol;
  String sucursalId;
  bool activo;

  Usuario({
    required this.id,
    required this.nombre,
    required this.apellido,
    required this.usuario,
    required this.clave,
    required this.rol,
    required this.sucursalId,
    this.activo = true,
  });

  String get nombreCompleto => '$nombre $apellido';
  String get iniciales =>
      '${nombre.isNotEmpty ? nombre[0] : ''}${apellido.isNotEmpty ? apellido[0] : ''}'.toUpperCase();
}

enum Unidad { m2, pieza, bolsa, unidad }

extension UnidadInfo on Unidad {
  String get nombre => switch (this) {
        Unidad.m2 => 'm²',
        Unidad.pieza => 'pieza',
        Unidad.bolsa => 'bolsa',
        Unidad.unidad => 'unidad',
      };
  String get plural => switch (this) {
        Unidad.m2 => 'm²',
        Unidad.pieza => 'pzas',
        Unidad.bolsa => 'bolsas',
        Unidad.unidad => 'unidades',
      };
}

class Producto {
  final String id;
  String codigo;
  String nombre;
  String categoria;
  Unidad unidad;

  /// m² que trae cada caja (solo productos que se venden por m²).
  double? m2PorCaja;

  /// Precio por unidad de venta, con IVA incluido.
  double precio;

  /// Color de muestra para la miniatura mientras no hay fotos.
  int colorMuestra;
  bool activo;

  Producto({
    required this.id,
    required this.codigo,
    required this.nombre,
    required this.categoria,
    required this.unidad,
    this.m2PorCaja,
    required this.precio,
    this.colorMuestra = 0xFFE5E7EB,
    this.activo = true,
  });

  bool get porCaja => unidad == Unidad.m2 && (m2PorCaja ?? 0) > 0;
}

/// Existencias de un producto por lote, tono y calibre en una sucursal.
class Lote {
  final String id;
  String productoId;
  String sucursalId;
  String codigo;
  String tono;
  String calibre;

  /// Cajas (productos por m²) o unidades (los demás).
  double existencia;
  String ubicacion;

  Lote({
    required this.id,
    required this.productoId,
    required this.sucursalId,
    required this.codigo,
    this.tono = '',
    this.calibre = '',
    required this.existencia,
    this.ubicacion = '',
  });
}

class Cliente {
  final String id;
  String nombre;
  String telefono;
  String correo;
  String direccion;
  String tipo; // Particular, Constructora, Arquitecto...

  Cliente({
    required this.id,
    required this.nombre,
    this.telefono = '',
    this.correo = '',
    this.direccion = '',
    this.tipo = 'Particular',
  });
}

enum EstadoCotizacion { pendiente, seguimiento, vendida, noCompro }

extension EstadoCotizacionInfo on EstadoCotizacion {
  String get nombre => switch (this) {
        EstadoCotizacion.pendiente => 'Pendiente',
        EstadoCotizacion.seguimiento => 'Seguimiento',
        EstadoCotizacion.vendida => 'Vendida',
        EstadoCotizacion.noCompro => 'No compró',
      };
}

class LineaCotizacion {
  String productoId;
  String codigo;
  String descripcion;
  Unidad unidad;

  /// Cantidad en la unidad del precio (m², piezas, bolsas...).
  double cantidad;

  /// Cajas, solo para productos por m².
  int? cajas;
  double precio;
  String? lote;

  LineaCotizacion({
    required this.productoId,
    required this.codigo,
    required this.descripcion,
    required this.unidad,
    required this.cantidad,
    this.cajas,
    required this.precio,
    this.lote,
  });

  double get total => _redondear(cantidad * precio);

  /// Texto del producto tal como sale en el PDF.
  String get descripcionPdf {
    final base = descripcion.toUpperCase();
    if (unidad == Unidad.m2 && cajas != null) return 'M2 $base ($cajas CJ)';
    return base;
  }
}

double _redondear(double v) => (v * 100).roundToDouble() / 100;

class Cotizacion {
  final String id;
  String numero;
  DateTime fecha;
  String clienteId;
  String clienteNombre;
  String clienteTelefono;
  String atencionA;
  String documentoSolicitado;
  String usuarioId;
  String atendidoPor;
  String sucursalId;
  List<LineaCotizacion> lineas;
  EstadoCotizacion estado;

  Cotizacion({
    required this.id,
    required this.numero,
    required this.fecha,
    required this.clienteId,
    required this.clienteNombre,
    this.clienteTelefono = '',
    this.atencionA = '',
    this.documentoSolicitado = '',
    required this.usuarioId,
    required this.atendidoPor,
    required this.sucursalId,
    required this.lineas,
    this.estado = EstadoCotizacion.pendiente,
  });

  double get total => _redondear(lineas.fold(0.0, (s, l) => s + l.total));
}

enum EstadoEntrega { porPreparar, listo, enRuta, entregado }

extension EstadoEntregaInfo on EstadoEntrega {
  String get nombre => switch (this) {
        EstadoEntrega.porPreparar => 'Por preparar',
        EstadoEntrega.listo => 'Listo para salir',
        EstadoEntrega.enRuta => 'En ruta',
        EstadoEntrega.entregado => 'Entregado',
      };
}

class Entrega {
  final String id;
  String cotizacionNumero;
  String clienteNombre;
  String direccion;
  String detalle;
  DateTime fecha;
  EstadoEntrega estado;
  String camion;
  String repartidorId;
  String sucursalId;

  Entrega({
    required this.id,
    required this.cotizacionNumero,
    required this.clienteNombre,
    required this.direccion,
    this.detalle = '',
    required this.fecha,
    this.estado = EstadoEntrega.porPreparar,
    this.camion = '',
    this.repartidorId = '',
    required this.sucursalId,
  });
}

class Rotura {
  final String id;
  DateTime fecha;
  String productoId;
  String productoNombre;
  String lote;
  double cantidad;
  String unidadTexto;
  String lugar;
  String motivo;
  String registro;
  double valor;
  String sucursalId;

  Rotura({
    required this.id,
    required this.fecha,
    required this.productoId,
    required this.productoNombre,
    required this.lote,
    required this.cantidad,
    required this.unidadTexto,
    required this.lugar,
    required this.motivo,
    required this.registro,
    this.valor = 0,
    required this.sucursalId,
  });
}

class Empresa {
  String nombre;
  String lema;
  String correo;
  String nota1;
  String nota2;
  double desperdicio; // porcentaje por defecto en la calculadora
  int minimoCajas; // aviso de existencias bajas

  Empresa({
    required this.nombre,
    required this.lema,
    this.correo = '',
    this.nota1 = '',
    this.nota2 = '',
    this.desperdicio = 10,
    this.minimoCajas = 10,
  });
}
