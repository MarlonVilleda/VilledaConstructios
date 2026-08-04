import 'package:supabase_flutter/supabase_flutter.dart';

/// Capa de acceso a datos del ERP Constructora Villeda.
///
/// Envuelve el cliente de Supabase y expone métodos estáticos
/// usados por las páginas de la app (login, clientes, cotizaciones,
/// configuración, dashboard, etc.). Las tablas y columnas coinciden
/// con el esquema SQL del proyecto (usuarios, configuracion, clientes,
/// productos, empleados, pagos, proyectos, gastos, notas, cotizaciones,
/// detalle_cotizacion, facturas, detalle_factura).
class DatabaseService {
  static final SupabaseClient _client = Supabase.instance.client;

  //=========================================
  // HELPERS GENERICOS (usados por el dashboard)
  //=========================================

  /// Cuenta el total de filas de [tabla].
  static Future<int> contar(String tabla) async {
    final datos = await _client.from(tabla).select('id');
    return (datos as List).length;
  }

  /// Suma la columna [columna] de todas las filas de [tabla].
  static Future<double> sumar(String tabla, String columna) async {
    final datos = await _client.from(tabla).select(columna);

    double total = 0;

    for (final fila in datos) {
      total += ((fila[columna] ?? 0) as num).toDouble();
    }

    return total;
  }

  //=========================================
  // LOGIN / USUARIOS
  //=========================================

  /// Verifica usuario y contraseña llamando a la función de Postgres
  /// `verificar_login`, que compara el hash en el servidor. El hash
  /// nunca viaja hacia el cliente.
  static Future<Map<String, dynamic>?> login(
    String usuario,
    String password,
  ) async {
    final datos = await _client.rpc(
      'verificar_login',
      params: {'p_usuario': usuario, 'p_password': password},
    );

    final lista = List<Map<String, dynamic>>.from(datos as List);

    if (lista.isEmpty) return null;

    return lista.first;
  }

  /// Verifica si ya existe un usuario con ese nombre, para avisar antes
  /// de intentar crearlo (crear_usuario RPC solo falla del lado del
  /// servidor, con un mensaje menos claro para el usuario final).
  static Future<bool> existeUsuario(String usuario) async {
    final datos = await _client
        .from('usuarios')
        .select('usuario')
        .eq('usuario', usuario)
        .maybeSingle();

    return datos != null;
  }

  /// Crea un usuario nuevo llamando a `crear_usuario`, que hashea la
  /// contraseña en el servidor antes de guardarla.
  static Future<void> crearUsuario(
    String nombre,
    String usuario,
    String password,
  ) async {
    await _client.rpc(
      'crear_usuario',
      params: {
        'p_nombre': nombre,
        'p_usuario': usuario,
        'p_password': password,
      },
    );
  }

  /// Lee el rol ("admin"/"empleado") directo de la tabla `usuarios`, sin
  /// tocar la función `verificar_login`. Si la columna `rol` todavía no
  /// existe (falta correr la migración) o el usuario no tiene fila con
  /// ese rol, se asume "admin" para no dejar a nadie fuera.
  static Future<String> obtenerRolUsuario(String usuario) async {
    final datos = await _client
        .from('usuarios')
        .select('rol')
        .eq('usuario', usuario)
        .maybeSingle();

    return (datos?['rol'] as String?) ?? 'admin';
  }

  static Future<void> actualizarRolUsuario(String usuario, String rol) async {
    await _client.from('usuarios').update({'rol': rol}).eq('usuario', usuario);
  }

  //=========================================
  // CONFIGURACION
  //=========================================

  static Future<Map<String, dynamic>?> obtenerConfiguracion() async {
    final datos = await _client
        .from('configuracion')
        .select()
        .order('id')
        .limit(1);

    if (datos.isEmpty) return null;

    return datos.first;
  }

  static Future<void> guardarConfiguracion(Map<String, dynamic> datos) async {
    await _client.from('configuracion').upsert(datos);
  }

  //=========================================
  // CLIENTES
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerClientes() async {
    final datos = await _client.from('clientes').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<Map<String, dynamic>?> obtenerClientePorId(int id) async {
    final datos = await _client
        .from('clientes')
        .select()
        .eq('id', id)
        .maybeSingle();

    return datos;
  }

  static Future<void> insertarCliente(Map<String, dynamic> datos) async {
    await _client.from('clientes').insert(datos);
  }

  static Future<void> actualizarCliente(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('clientes').update(datos).eq('id', id);
  }

  static Future<void> eliminarCliente(int id) async {
    await _client.from('clientes').delete().eq('id', id);
  }

  //=========================================
  // PRODUCTOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerProductos() async {
    final datos = await _client.from('productos').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarProducto(Map<String, dynamic> datos) async {
    await _client.from('productos').insert(datos);
  }

  static Future<void> actualizarProducto(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('productos').update(datos).eq('id', id);
  }

  static Future<void> eliminarProducto(int id) async {
    await _client.from('productos').delete().eq('id', id);
  }

  //=========================================
  // CATEGORIAS DE PRODUCTO
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerCategorias() async {
    final datos = await _client.from('categorias').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarCategoria(String nombre) async {
    await _client.from('categorias').insert({"nombre": nombre});
  }

  //=========================================
  // PROVEEDORES (solo nombre)
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerProveedores() async {
    final datos = await _client.from('proveedores').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarProveedor(String nombre) async {
    await _client.from('proveedores').insert({"nombre": nombre});
  }

  //=========================================
  // EMPLEADOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerEmpleados() async {
    final datos = await _client.from('empleados').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarEmpleado(Map<String, dynamic> datos) async {
    await _client.from('empleados').insert(datos);
  }

  static Future<void> actualizarEmpleado(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('empleados').update(datos).eq('id', id);
  }

  static Future<void> eliminarEmpleado(int id) async {
    await _client.from('empleados').delete().eq('id', id);
  }

  //=========================================
  // PAGOS (planilla de empleados)
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerPagos(int empleadoId) async {
    final datos = await _client
        .from('pagos')
        .select()
        .eq('empleado_id', empleadoId)
        .order('fecha_pago', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarPago(Map<String, dynamic> datos) async {
    await _client.from('pagos').insert(datos);
  }

  static Future<void> actualizarPago(int id, Map<String, dynamic> datos) async {
    await _client.from('pagos').update(datos).eq('id', id);
  }

  static Future<void> eliminarPago(int id) async {
    await _client.from('pagos').delete().eq('id', id);
  }

  //=========================================
  // PROYECTOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerProyectos() async {
    final datos = await _client.from('proyectos').select().order('nombre');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<Map<String, dynamic>?> obtenerProyectoPorId(int id) async {
    final datos = await _client
        .from('proyectos')
        .select()
        .eq('id', id)
        .maybeSingle();

    return datos;
  }

  static Future<void> insertarProyecto(Map<String, dynamic> datos) async {
    await _client.from('proyectos').insert(datos);
  }

  static Future<void> actualizarProyecto(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('proyectos').update(datos).eq('id', id);
  }

  static Future<void> eliminarProyecto(int id) async {
    await _client.from('proyectos').delete().eq('id', id);
  }

  //=========================================
  // GASTOS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerGastos({
    int? proyectoId,
  }) async {
    final List<dynamic> datos;

    if (proyectoId != null) {
      datos = await _client
          .from('gastos')
          .select()
          .eq('proyecto_id', proyectoId)
          .order('fecha', ascending: false);
    } else {
      datos = await _client
          .from('gastos')
          .select()
          .order('fecha', ascending: false);
    }

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarGasto(Map<String, dynamic> datos) async {
    await _client.from('gastos').insert(datos);
  }

  static Future<void> actualizarGasto(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('gastos').update(datos).eq('id', id);
  }

  static Future<void> eliminarGasto(int id) async {
    await _client.from('gastos').delete().eq('id', id);
  }

  //=========================================
  // NOTAS DE PROYECTO
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerNotas(int proyectoId) async {
    final datos = await _client
        .from('notas')
        .select()
        .eq('proyecto_id', proyectoId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarNota(Map<String, dynamic> datos) async {
    await _client.from('notas').insert(datos);
  }

  static Future<void> eliminarNota(int id) async {
    await _client.from('notas').delete().eq('id', id);
  }

  //=========================================
  // COTIZACIONES
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerCotizaciones() async {
    final datos = await _client
        .from('cotizaciones')
        .select()
        .order('id', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarCotizacion(Map<String, dynamic> datos) async {
    await _client.from('cotizaciones').insert(datos);
  }

  static Future<void> actualizarCotizacion(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('cotizaciones').update(datos).eq('id', id);
  }

  static Future<void> eliminarCotizacion(int id) async {
    // El detalle se elimina en cascada según el esquema (ON DELETE CASCADE),
    // pero lo borramos explícitamente para no depender de eso.
    await _client.from('detalle_cotizacion').delete().eq('cotizacion_id', id);
    await _client.from('cotizaciones').delete().eq('id', id);
  }

  //=========================================
  // DETALLE DE COTIZACION
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerDetalleCotizacion(
    int cotizacionId,
  ) async {
    final datos = await _client
        .from('detalle_cotizacion')
        .select()
        .eq('cotizacion_id', cotizacionId);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarDetalleCotizacion(
    Map<String, dynamic> datos,
  ) async {
    await _client.from('detalle_cotizacion').insert(datos);
  }

  static Future<void> eliminarDetalleCotizacion(int cotizacionId) async {
    await _client
        .from('detalle_cotizacion')
        .delete()
        .eq('cotizacion_id', cotizacionId);
  }

  //=========================================
  // FACTURAS
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerFacturas() async {
    final datos = await _client
        .from('facturas')
        .select()
        .order('id', ascending: false);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarFactura(Map<String, dynamic> datos) async {
    await _client.from('facturas').insert(datos);
  }

  static Future<void> actualizarFactura(
    int id,
    Map<String, dynamic> datos,
  ) async {
    await _client.from('facturas').update(datos).eq('id', id);
  }

  static Future<void> eliminarFactura(int id) async {
    await _client.from('detalle_factura').delete().eq('factura_id', id);
    await _client.from('facturas').delete().eq('id', id);
  }

  //=========================================
  // DETALLE DE FACTURA
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerDetalleFactura(
    int facturaId,
  ) async {
    final datos = await _client
        .from('detalle_factura')
        .select()
        .eq('factura_id', facturaId);

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarDetalleFactura(Map<String, dynamic> datos) async {
    await _client.from('detalle_factura').insert(datos);
  }

  static Future<void> eliminarDetalleFactura(int facturaId) async {
    await _client.from('detalle_factura').delete().eq('factura_id', facturaId);
  }

  //=========================================
  // ABONOS DE FACTURA
  //=========================================

  static Future<List<Map<String, dynamic>>> obtenerAbonos() async {
    final datos = await _client.from('abonos_factura').select();

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<List<Map<String, dynamic>>> obtenerAbonosPorFactura(
    int facturaId,
  ) async {
    final datos = await _client
        .from('abonos_factura')
        .select()
        .eq('factura_id', facturaId)
        .order('fecha');

    return List<Map<String, dynamic>>.from(datos);
  }

  static Future<void> insertarAbono(Map<String, dynamic> datos) async {
    await _client.from('abonos_factura').insert(datos);
  }

  static Future<void> eliminarAbono(int id) async {
    await _client.from('abonos_factura').delete().eq('id', id);
  }

  //=========================================
  // GENERICOS PARA BACKUP / RESTAURACION
  //=========================================

  /// Lee todas las filas de [tabla] tal cual están en la base de datos.
  static Future<List<Map<String, dynamic>>> obtenerTabla(String tabla) async {
    final datos = await _client.from(tabla).select();
    return List<Map<String, dynamic>>.from(datos);
  }

  /// Inserta o actualiza (por `id`) las filas de [filas] en [tabla].
  /// Usado por la restauración de respaldos: no borra nada que ya
  /// exista, solo agrega o sobrescribe los registros del respaldo.
  static Future<void> restaurarTabla(
    String tabla,
    List<Map<String, dynamic>> filas,
  ) async {
    if (filas.isEmpty) return;
    await _client.from(tabla).upsert(filas);
  }
}
