import '../modelos.dart';
import 'repositorio.dart';

/// Datos de ejemplo en memoria para ver y probar el sistema sin base de datos.
/// Todo lo que se cambie se pierde al cerrar el programa.
class RepositorioDemo implements Repositorio {
  RepositorioDemo() {
    _sembrar();
  }

  late Empresa _empresa;
  final _sucursales = <Sucursal>[];
  final _usuarios = <Usuario>[];
  final _productos = <Producto>[];
  final _lotes = <Lote>[];
  final _clientes = <Cliente>[];
  final _cotizaciones = <Cotizacion>[];
  final _entregas = <Entrega>[];
  final _roturas = <Rotura>[];
  int _id = 1000;

  String _nuevoId() => (++_id).toString();

  @override
  Future<Empresa> empresa() async => _empresa;
  @override
  Future<List<Sucursal>> sucursales() async => _sucursales;
  @override
  Future<List<Usuario>> usuarios() async => _usuarios;
  @override
  Future<List<Producto>> productos() async => _productos;
  @override
  Future<List<Lote>> lotes() async => _lotes;
  @override
  Future<List<Cliente>> clientes() async => _clientes;
  @override
  Future<List<Cotizacion>> cotizaciones() async => _cotizaciones;
  @override
  Future<List<Entrega>> entregas() async => _entregas;
  @override
  Future<List<Rotura>> roturas() async => _roturas;

  @override
  Future<Usuario?> iniciarSesion(String usuario, String clave) async {
    for (final u in _usuarios) {
      if (u.activo && u.usuario.toLowerCase() == usuario.trim().toLowerCase() && u.clave == clave) return u;
    }
    return null;
  }

  void _upsert<T>(List<T> lista, T item, String Function(T) id) {
    final i = lista.indexWhere((x) => id(x) == id(item));
    if (i >= 0) {
      lista[i] = item;
    } else {
      lista.add(item);
    }
  }

  @override
  Future<void> guardarEmpresa(Empresa e) async => _empresa = e;
  @override
  Future<void> guardarSucursal(Sucursal s) async => _upsert(_sucursales, s, (x) => x.id);
  @override
  Future<void> guardarUsuario(Usuario u) async => _upsert(_usuarios, u, (x) => x.id);
  @override
  Future<void> guardarProducto(Producto p) async => _upsert(_productos, p, (x) => x.id);
  @override
  Future<void> guardarLote(Lote l) async => _upsert(_lotes, l, (x) => x.id);
  @override
  Future<void> guardarCliente(Cliente c) async => _upsert(_clientes, c, (x) => x.id);
  @override
  Future<void> guardarCotizacion(Cotizacion c) async => _upsert(_cotizaciones, c, (x) => x.id);
  @override
  Future<void> guardarEntrega(Entrega e) async => _upsert(_entregas, e, (x) => x.id);
  @override
  Future<void> guardarRotura(Rotura r) async => _upsert(_roturas, r, (x) => x.id);

  @override
  Future<Cotizacion> crearCotizacion(Cotizacion c) async {
    final suc = _sucursales.firstWhere((s) => s.id == c.sucursalId);
    final nueva = Cotizacion(
      id: _nuevoId(),
      numero: '${suc.prefijo}-${suc.siguienteNumero.toString().padLeft(6, '0')}',
      fecha: DateTime.now(),
      clienteId: c.clienteId,
      clienteNombre: c.clienteNombre,
      clienteTelefono: c.clienteTelefono,
      atencionA: c.atencionA,
      documentoSolicitado: c.documentoSolicitado,
      usuarioId: c.usuarioId,
      atendidoPor: c.atendidoPor,
      sucursalId: c.sucursalId,
      lineas: c.lineas,
    );
    suc.siguienteNumero++;
    _cotizaciones.add(nueva);
    return nueva;
  }

  // ---------------------------------------------------------------------
  // Datos de ejemplo
  // ---------------------------------------------------------------------
  void _sembrar() {
    _empresa = Empresa(
      nombre: 'Cerámicas El Brazil',
      lema: 'Inspirando espacios con elegancia y estilo',
      correo: '',
      nota1: 'Precios con IVA incluido, sujetos a cambio sin previo aviso.',
      nota2: 'Gracias por su preferencia. Estamos para servirle.',
    );

    _sucursales.addAll([
      Sucursal(
          id: 'colon',
          nombre: 'Casa Matriz Colón',
          nombreCorto: 'Colón',
          prefijo: 'CBC',
          telefono: '2440-4353',
          whatsapp: '7004-4406',
          siguienteNumero: 125),
      Sucursal(
          id: 'bypass',
          nombre: 'Sucursal Bypass',
          nombreCorto: 'Bypass',
          prefijo: 'CBB',
          telefono: '2421-7574',
          whatsapp: '7618-9594',
          siguienteNumero: 58),
    ]);

    _usuarios.addAll([
      Usuario(id: 'u1', nombre: 'Admin', apellido: 'Demo', usuario: 'admin', clave: '1234', rol: Rol.administrador, sucursalId: 'colon'),
      Usuario(id: 'u2', nombre: 'Ingeniero', apellido: 'Demo', usuario: 'ingeniero', clave: '1234', rol: Rol.ingeniero, sucursalId: 'colon'),
      Usuario(id: 'u3', nombre: 'Vendedor', apellido: 'Colón', usuario: 'vendedor1', clave: '1234', rol: Rol.vendedor, sucursalId: 'colon'),
      Usuario(id: 'u4', nombre: 'Vendedor', apellido: 'Bypass', usuario: 'vendedor2', clave: '1234', rol: Rol.vendedor, sucursalId: 'bypass'),
      Usuario(id: 'u5', nombre: 'Bodega', apellido: 'Colón', usuario: 'bodega1', clave: '1234', rol: Rol.bodega, sucursalId: 'colon'),
      Usuario(id: 'u6', nombre: 'Repartidor', apellido: 'Uno', usuario: 'repartidor1', clave: '1234', rol: Rol.repartidor, sucursalId: 'colon'),
    ]);

    _productos.addAll([
      Producto(id: 'p1', codigo: '6060', nombre: 'Porcelanato Mármol Blanco 60x60 brillante', categoria: 'Porcelanato', unidad: Unidad.m2, m2PorCaja: 1.44, precio: 18.50, colorMuestra: 0xFFECEBE7),
      Producto(id: 'p2', codigo: '6120', nombre: 'Porcelanato Cemento 60x120 mate', categoria: 'Porcelanato', unidad: Unidad.m2, m2PorCaja: 1.44, precio: 24.90, colorMuestra: 0xFFA39E95),
      Producto(id: 'p3', codigo: '6061', nombre: 'Porcelanato Madera Roble 20x120', categoria: 'Porcelanato', unidad: Unidad.m2, m2PorCaja: 1.44, precio: 21.75, colorMuestra: 0xFFA07850),
      Producto(id: 'p4', codigo: '3060', nombre: 'Cerámica Pared Gris Satinado 30x60', categoria: 'Pared', unidad: Unidad.m2, m2PorCaja: 1.62, precio: 12.90, colorMuestra: 0xFF8D939A),
      Producto(id: 'p5', codigo: '2560', nombre: 'Cerámica Pared Blanco Brillante 25x40', categoria: 'Pared', unidad: Unidad.m2, m2PorCaja: 1.50, precio: 9.80, colorMuestra: 0xFFF7F7F5),
      Producto(id: 'p6', codigo: '4545', nombre: 'Piso Antideslizante Madera 45x45', categoria: 'Piso', unidad: Unidad.m2, m2PorCaja: 2.03, precio: 11.25, colorMuestra: 0xFF85664A),
      Producto(id: 'p7', codigo: '3333', nombre: 'Piso Cerámico Beige 33x33', categoria: 'Piso', unidad: Unidad.m2, m2PorCaja: 2.00, precio: 7.95, colorMuestra: 0xFFD8C7A8),
      Producto(id: 'p8', codigo: '760', nombre: 'Zócalo Mármol Blanco 7x60', categoria: 'Zócalo', unidad: Unidad.pieza, precio: 1.75, colorMuestra: 0xFFE7E6E1),
      Producto(id: 'p9', codigo: '1020', nombre: 'Pegamento para porcelanato 20 kg', categoria: 'Instalación', unidad: Unidad.bolsa, precio: 9.95, colorMuestra: 0xFFB8C1CE),
      Producto(id: 'p10', codigo: '1021', nombre: 'Pegapiso cerámico 20 kg', categoria: 'Instalación', unidad: Unidad.bolsa, precio: 6.75, colorMuestra: 0xFFC9CED6),
      Producto(id: 'p11', codigo: '1105', nombre: 'Fragua sin arena blanco 5 kg', categoria: 'Instalación', unidad: Unidad.bolsa, precio: 6.40, colorMuestra: 0xFFF1F1F1),
      Producto(id: 'p12', codigo: '1210', nombre: 'Crucetas niveladoras 2 mm (bolsa 100)', categoria: 'Instalación', unidad: Unidad.bolsa, precio: 3.50, colorMuestra: 0xFFDDE3EA),
    ]);

    void lote(String p, String s, String c, String t, String cal, double e, String u) =>
        _lotes.add(Lote(id: _nuevoId(), productoId: p, sucursalId: s, codigo: c, tono: t, calibre: cal, existencia: e, ubicacion: u));
    lote('p1', 'colon', 'A-112', '3', '2', 84, 'Rack A');
    lote('p1', 'colon', 'A-108', '2', '2', 11, 'Rack A');
    lote('p1', 'bypass', 'A-115', '1', '2', 46, 'Rack 1');
    lote('p2', 'colon', 'D-301', '1', '3', 12, 'Piso bodega');
    lote('p2', 'bypass', 'D-305', '2', '3', 30, 'Rack 2');
    lote('p3', 'colon', 'M-020', '1', '1', 38, 'Rack B');
    lote('p4', 'colon', 'B-045', '1', '1', 40, 'Rack C');
    lote('p4', 'bypass', 'B-049', '2', '1', 22, 'Rack 3');
    lote('p5', 'colon', 'B-102', '1', '1', 65, 'Rack C');
    lote('p6', 'colon', 'C-09', '4', '1', 3, 'Rack B');
    lote('p6', 'colon', 'C-11', '2', '1', 26, 'Rack B');
    lote('p7', 'bypass', 'E-210', '1', '2', 90, 'Rack 1');
    lote('p7', 'colon', 'E-207', '1', '2', 7, 'Rack D');
    lote('p8', 'colon', 'Z-01', '', '', 320, 'Estante 1');
    lote('p8', 'bypass', 'Z-02', '', '', 140, 'Estante 1');
    lote('p9', 'colon', 'G-500', '', '', 150, 'Bodega seca');
    lote('p9', 'bypass', 'G-501', '', '', 80, 'Bodega seca');
    lote('p10', 'colon', 'G-610', '', '', 120, 'Bodega seca');
    lote('p11', 'colon', 'F-030', '', '', 8, 'Estante 2');
    lote('p11', 'bypass', 'F-031', '', '', 35, 'Estante 2');
    lote('p12', 'colon', 'K-001', '', '', 60, 'Estante 3');

    _clientes.addAll([
      Cliente(id: 'c1', nombre: 'Cliente Ejemplo A', telefono: '7000-0001', direccion: 'Col. Ejemplo, Colón'),
      Cliente(id: 'c2', nombre: 'Constructora Ejemplo', telefono: '2200-0002', tipo: 'Constructora', direccion: 'Lotificación Ejemplo'),
      Cliente(id: 'c3', nombre: 'Arq. Ejemplo', telefono: '7100-0003', tipo: 'Arquitecto', direccion: 'Urb. Ejemplo'),
      Cliente(id: 'c4', nombre: 'Cliente Ejemplo B', telefono: '7200-0004'),
      Cliente(id: 'c5', nombre: 'Cliente Ejemplo C', telefono: '7300-0005'),
      Cliente(id: 'c6', nombre: 'Cliente Ejemplo D', telefono: '7400-0006', direccion: 'Res. Ejemplo'),
      Cliente(id: 'c7', nombre: 'Constructora Ejemplo 2', telefono: '2300-0007', tipo: 'Constructora'),
      Cliente(id: 'c8', nombre: 'Cliente Ejemplo E', telefono: '7500-0008'),
    ]);

    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final p = {for (final x in _productos) x.id: x};

    LineaCotizacion l(String id, double cantidad, {int? cajas, String? lote}) {
      final pr = p[id]!;
      return LineaCotizacion(
          productoId: id, codigo: pr.codigo, descripcion: pr.nombre, unidad: pr.unidad,
          cantidad: cantidad, cajas: cajas, precio: pr.precio, lote: lote);
    }

    // Cajas -> m² de los productos por caja.
    LineaCotizacion lc(String id, int cajas, {String? lote}) =>
        l(id, double.parse((cajas * p[id]!.m2PorCaja!).toStringAsFixed(2)), cajas: cajas, lote: lote);

    var nColon = 100, nBypass = 40;
    void cot(int diasAtras, String cliente, String usuario, EstadoCotizacion e, List<LineaCotizacion> lineas, {int hora = 10}) {
      final cl = _clientes.firstWhere((c) => c.id == cliente);
      final us = _usuarios.firstWhere((u) => u.id == usuario);
      final esColon = us.sucursalId == 'colon';
      final n = esColon ? ++nColon : ++nBypass;
      _cotizaciones.add(Cotizacion(
        id: _nuevoId(),
        numero: '${esColon ? 'CBC' : 'CBB'}-${n.toString().padLeft(6, '0')}',
        fecha: hoy.subtract(Duration(days: diasAtras)).add(Duration(hours: hora, minutes: 15 * (n % 4))),
        clienteId: cl.id,
        clienteNombre: cl.nombre,
        clienteTelefono: cl.telefono,
        usuarioId: us.id,
        atendidoPor: us.nombreCompleto,
        sucursalId: us.sucursalId,
        lineas: lineas,
        estado: e,
      ));
    }

    cot(45, 'c2', 'u3', EstadoCotizacion.vendida, [lc('p1', 60), l('p9', 30), l('p11', 8)]);
    cot(40, 'c7', 'u4', EstadoCotizacion.vendida, [lc('p2', 48), l('p9', 25)]);
    cot(33, 'c3', 'u3', EstadoCotizacion.noCompro, [lc('p3', 20), l('p8', 40)]);
    cot(28, 'c1', 'u3', EstadoCotizacion.vendida, [lc('p1', 16, lote: 'A-112'), l('p8', 30), l('p9', 8)]);
    cot(21, 'c8', 'u4', EstadoCotizacion.vendida, [lc('p7', 25), l('p10', 12)]);
    cot(14, 'c5', 'u4', EstadoCotizacion.noCompro, [lc('p5', 10), l('p11', 2)]);
    cot(9, 'c2', 'u3', EstadoCotizacion.vendida, [lc('p2', 30), lc('p4', 18), l('p9', 22)]);
    cot(6, 'c6', 'u3', EstadoCotizacion.seguimiento, [lc('p6', 12), l('p10', 6)]);
    cot(4, 'c3', 'u4', EstadoCotizacion.vendida, [lc('p3', 34), l('p9', 12), l('p12', 4)]);
    cot(4, 'c7', 'u3', EstadoCotizacion.pendiente, [lc('p1', 40), l('p8', 60)]);
    cot(2, 'c4', 'u3', EstadoCotizacion.seguimiento, [lc('p4', 12), l('p11', 3)]);
    cot(1, 'c8', 'u4', EstadoCotizacion.pendiente, [lc('p7', 8)]);
    cot(0, 'c2', 'u4', EstadoCotizacion.vendida, [lc('p2', 60), l('p9', 40), l('p11', 10)], hora: 9);
    cot(0, 'c1', 'u3', EstadoCotizacion.pendiente, [
      lc('p1', 16, lote: 'A-112'),
      l('p8', 30),
      lc('p4', 13, lote: 'B-045'),
      lc('p6', 4, lote: 'C-11'),
      l('p9', 8),
      l('p11', 3),
      l('p12', 2),
    ], hora: 10);
    _sucursales[0].siguienteNumero = nColon + 1;
    _sucursales[1].siguienteNumero = nBypass + 1;

    DateTime h(int hh, int mm) => hoy.add(Duration(hours: hh, minutes: mm));
    _entregas.addAll([
      Entrega(id: _nuevoId(), cotizacionNumero: 'CBC-000104', clienteNombre: 'Cliente Ejemplo A', direccion: 'Col. Ejemplo, Colón', detalle: '16 cajas porcelanato · 8 pegamento', fecha: h(9, 30), estado: EstadoEntrega.entregado, camion: 'Camión 1', repartidorId: 'u6', sucursalId: 'colon'),
      Entrega(id: _nuevoId(), cotizacionNumero: 'CBB-000045', clienteNombre: 'Constructora Ejemplo', direccion: 'Lotificación Ejemplo', detalle: '60 cajas porcelanato · 40 pegamento', fecha: h(11, 0), estado: EstadoEntrega.enRuta, camion: 'Camión 1', repartidorId: 'u6', sucursalId: 'bypass'),
      Entrega(id: _nuevoId(), cotizacionNumero: 'CBB-000044', clienteNombre: 'Arq. Ejemplo', direccion: 'Urb. Ejemplo', detalle: '34 cajas porcelanato madera', fecha: h(13, 0), estado: EstadoEntrega.listo, camion: 'Camión 2', repartidorId: 'u6', sucursalId: 'bypass'),
      Entrega(id: _nuevoId(), cotizacionNumero: 'CBC-000108', clienteNombre: 'Cliente Ejemplo D', direccion: 'Res. Ejemplo', detalle: '12 cajas piso madera · 6 pegapiso', fecha: h(14, 30), camion: 'Camión 1', repartidorId: 'u6', sucursalId: 'colon'),
      Entrega(id: _nuevoId(), cotizacionNumero: 'CBC-000107', clienteNombre: 'Constructora Ejemplo', direccion: 'Lotificación Ejemplo', detalle: '30 cajas cemento · 18 cajas pared', fecha: h(16, 0), camion: 'Camión 2', repartidorId: 'u6', sucursalId: 'colon'),
    ]);

    _roturas.addAll([
      Rotura(id: _nuevoId(), fecha: hoy.subtract(const Duration(days: 0)), productoId: 'p1', productoNombre: 'Porcelanato Mármol Blanco 60x60 brillante', lote: 'A-112', cantidad: 2, unidadTexto: 'piezas', lugar: 'Bodega', motivo: 'Caída al descargar', registro: 'Bodega Colón', valor: 13.32, sucursalId: 'colon'),
      Rotura(id: _nuevoId(), fecha: hoy.subtract(const Duration(days: 1)), productoId: 'p4', productoNombre: 'Cerámica Pared Gris Satinado 30x60', lote: 'B-045', cantidad: 1, unidadTexto: 'cajas', lugar: 'Transporte', motivo: 'Golpe en el camión', registro: 'Repartidor Uno', valor: 20.90, sucursalId: 'colon'),
      Rotura(id: _nuevoId(), fecha: hoy.subtract(const Duration(days: 3)), productoId: 'p2', productoNombre: 'Porcelanato Cemento 60x120 mate', lote: 'D-305', cantidad: 1, unidadTexto: 'piezas', lugar: 'Sala de ventas', motivo: 'Muestra dañada', registro: 'Vendedor Bypass', valor: 17.93, sucursalId: 'bypass'),
    ]);
  }
}
