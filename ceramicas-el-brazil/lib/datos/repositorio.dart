import '../modelos.dart';

/// Todo lo que el sistema necesita de la base de datos.
///
/// Hoy lo implementa [RepositorioDemo] (datos de ejemplo en memoria).
/// Cuando se cree la base en Supabase se agrega un RepositorioSupabase
/// con estos mismos métodos y no hay que tocar las pantallas.
abstract class Repositorio {
  Future<Empresa> empresa();
  Future<List<Sucursal>> sucursales();
  Future<List<Usuario>> usuarios();
  Future<List<Producto>> productos();
  Future<List<Lote>> lotes();
  Future<List<Cliente>> clientes();
  Future<List<Cotizacion>> cotizaciones();
  Future<List<Entrega>> entregas();
  Future<List<Rotura>> roturas();

  /// Devuelve el usuario si las credenciales son correctas.
  Future<Usuario?> iniciarSesion(String usuario, String clave);

  Future<void> guardarEmpresa(Empresa e);
  Future<void> guardarSucursal(Sucursal s);
  Future<void> guardarUsuario(Usuario u);
  Future<void> guardarProducto(Producto p);
  Future<void> guardarLote(Lote l);
  Future<void> guardarCliente(Cliente c);

  /// Guarda la cotización y le asigna el número según la sucursal
  /// (CBC-000001, CBB-000001...). En Supabase esto se hará en el servidor
  /// junto con la fecha, para que no dependa del reloj del equipo.
  Future<Cotizacion> crearCotizacion(Cotizacion c);
  Future<void> guardarCotizacion(Cotizacion c);
  Future<void> guardarEntrega(Entrega e);
  Future<void> guardarRotura(Rotura r);
}
