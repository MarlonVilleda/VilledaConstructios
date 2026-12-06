import 'package:flutter/foundation.dart';

import 'datos/repositorio.dart';
import 'modelos.dart';

/// Secciones del menú.
enum Seccion { inicio, cotizaciones, clientes, catalogo, inventario, entregas, roturas, reportes, usuarios, configuracion }

/// Estado global de la aplicación: usuario en sesión y datos cargados.
class AppEstado extends ChangeNotifier {
  AppEstado(this.repo);

  final Repositorio repo;

  bool cargando = true;
  Usuario? usuario;
  late Empresa empresa;
  List<Sucursal> sucursales = [];
  List<Usuario> usuarios = [];
  List<Producto> productos = [];
  List<Lote> lotes = [];
  List<Cliente> clientes = [];
  List<Cotizacion> cotizaciones = [];
  List<Entrega> entregas = [];
  List<Rotura> roturas = [];

  Future<void> cargar() async {
    empresa = await repo.empresa();
    sucursales = await repo.sucursales();
    usuarios = await repo.usuarios();
    productos = await repo.productos();
    lotes = await repo.lotes();
    clientes = await repo.clientes();
    cotizaciones = await repo.cotizaciones();
    entregas = await repo.entregas();
    roturas = await repo.roturas();
    cargando = false;
    notifyListeners();
  }

  // ---------------- Sesión y permisos ----------------

  Future<bool> iniciarSesion(String u, String c) async {
    usuario = await repo.iniciarSesion(u, c);
    notifyListeners();
    return usuario != null;
  }

  void cerrarSesion() {
    usuario = null;
    notifyListeners();
  }

  Rol get rol => usuario!.rol;
  bool get esAdmin => rol == Rol.administrador;
  bool get puedeEditarPrecios => rol == Rol.administrador || rol == Rol.ingeniero;
  bool get veTodasLasSucursales => rol == Rol.administrador || rol == Rol.ingeniero;

  List<Seccion> get seccionesPermitidas => switch (rol) {
        Rol.administrador => Seccion.values,
        Rol.ingeniero => [
            Seccion.inicio, Seccion.cotizaciones, Seccion.clientes, Seccion.catalogo,
            Seccion.inventario, Seccion.entregas, Seccion.roturas, Seccion.reportes
          ],
        Rol.vendedor => [Seccion.inicio, Seccion.cotizaciones, Seccion.clientes, Seccion.catalogo],
        Rol.bodega => [Seccion.inventario, Seccion.catalogo, Seccion.entregas, Seccion.roturas],
        Rol.repartidor => [Seccion.entregas, Seccion.roturas],
      };

  Sucursal sucursal(String id) => sucursales.firstWhere((s) => s.id == id, orElse: () => sucursales.first);
  Sucursal get miSucursal => sucursal(usuario!.sucursalId);
  Producto? producto(String id) => productos.where((p) => p.id == id).firstOrNull;
  Cliente? cliente(String id) => clientes.where((c) => c.id == id).firstOrNull;
  Usuario? usuarioPorId(String id) => usuarios.where((u) => u.id == id).firstOrNull;

  /// Filtra por sucursal según el rol: admin/ingeniero ven todo (o la elegida),
  /// los demás solo su sucursal.
  bool visible(String sucursalId, {String? filtro}) {
    if (!veTodasLasSucursales) return sucursalId == usuario!.sucursalId;
    return filtro == null || filtro == sucursalId;
  }

  // ---------------- Inventario ----------------

  List<Lote> lotesDe(String productoId, {String? sucursalId}) => lotes
      .where((l) => l.productoId == productoId && (sucursalId == null || l.sucursalId == sucursalId))
      .toList()
    ..sort((a, b) => b.existencia.compareTo(a.existencia));

  double existencia(String productoId, {String? sucursalId}) =>
      lotesDe(productoId, sucursalId: sucursalId).fold(0.0, (s, l) => s + l.existencia);

  bool existenciaBaja(String productoId, {String? sucursalId}) =>
      existencia(productoId, sucursalId: sucursalId) < empresa.minimoCajas;

  Future<void> ajustarLote(Lote l, double nuevaExistencia) async {
    l.existencia = nuevaExistencia < 0 ? 0 : nuevaExistencia;
    await repo.guardarLote(l);
    notifyListeners();
  }

  Future<void> agregarLote(Lote l) async {
    await repo.guardarLote(l);
    if (!lotes.contains(l)) lotes.add(l);
    notifyListeners();
  }

  // ---------------- Productos ----------------

  Future<void> guardarProducto(Producto p) async {
    await repo.guardarProducto(p);
    if (!productos.contains(p)) productos.add(p);
    notifyListeners();
  }

  // ---------------- Clientes ----------------

  Future<Cliente> guardarCliente(Cliente c) async {
    await repo.guardarCliente(c);
    if (!clientes.contains(c)) clientes.add(c);
    notifyListeners();
    return c;
  }

  // ---------------- Cotizaciones ----------------

  Future<Cotizacion> crearCotizacion({
    required Cliente cliente,
    required String atencionA,
    required String documentoSolicitado,
    required List<LineaCotizacion> lineas,
  }) async {
    final u = usuario!;
    final c = await repo.crearCotizacion(Cotizacion(
      id: '',
      numero: '',
      fecha: DateTime.now(),
      clienteId: cliente.id,
      clienteNombre: cliente.nombre,
      clienteTelefono: cliente.telefono,
      atencionA: atencionA,
      documentoSolicitado: documentoSolicitado,
      usuarioId: u.id,
      atendidoPor: u.nombreCompleto,
      sucursalId: u.sucursalId,
      lineas: lineas,
    ));
    if (!cotizaciones.contains(c)) cotizaciones.add(c);
    notifyListeners();
    return c;
  }

  Future<void> cambiarEstado(Cotizacion c, EstadoCotizacion e) async {
    c.estado = e;
    await repo.guardarCotizacion(c);
    notifyListeners();
  }

  // ---------------- Entregas ----------------

  Future<void> guardarEntrega(Entrega e) async {
    await repo.guardarEntrega(e);
    if (!entregas.contains(e)) entregas.add(e);
    notifyListeners();
  }

  // ---------------- Roturas ----------------

  Future<void> registrarRotura(Rotura r, Lote? lote, double descontar) async {
    await repo.guardarRotura(r);
    roturas.add(r);
    if (lote != null) {
      lote.existencia = (lote.existencia - descontar).clamp(0, double.infinity).toDouble();
      await repo.guardarLote(lote);
    }
    notifyListeners();
  }

  // ---------------- Usuarios y configuración ----------------

  Future<void> guardarUsuario(Usuario u) async {
    await repo.guardarUsuario(u);
    if (!usuarios.contains(u)) usuarios.add(u);
    notifyListeners();
  }

  Future<void> guardarConfiguracion() async {
    await repo.guardarEmpresa(empresa);
    for (final s in sucursales) {
      await repo.guardarSucursal(s);
    }
    notifyListeners();
  }

  String nuevoId() => DateTime.now().microsecondsSinceEpoch.toString();
}
